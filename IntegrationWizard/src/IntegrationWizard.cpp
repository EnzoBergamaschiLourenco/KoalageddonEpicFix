#include "pch.h"
#include "IntegrationWizard.h"
#include "Logger.h"
#include <cstdlib>

using namespace IntegrationWizard;

vector<wstring> IntegrationWizard::alteredPlatforms;

static std::filesystem::path resolveEpicLauncherPath(const std::filesystem::path &registryPath)
{
	std::vector<std::filesystem::path> candidates;

	// 1. Diretório do launcher no perfil do usuário atual (%LOCALAPPDATA%\Epic Games\Launcher)
	char *localAppData = nullptr;
	size_t len = 0;
	if (_dupenv_s(&localAppData, &len, "LOCALAPPDATA") == 0 && localAppData != nullptr)
	{
		candidates.emplace_back(std::filesystem::path(localAppData) / "Epic Games" / "Launcher");
		free(localAppData);
	}

	// 2. Caminho vindo do registro (ajustando se já apontar para o .exe)
	if (!registryPath.empty())
	{
		auto regDir = std::filesystem::is_regular_file(registryPath)
						  ? registryPath.parent_path()
						  : registryPath;
		candidates.push_back(regDir);
	}

	for (const auto &dir : candidates)
	{
		if (!dir.empty() && std::filesystem::exists(dir / "EpicGamesLauncher.exe"))
		{
			return dir;
		}
	}

	return registryPath;
}

void showPostActionReport(const Action action)
{
	const auto actionedString = action == Action::INSTALL_INTEGRATIONS ? "installed" : "removed";

	if (alteredPlatforms.size() == 0)
	{
		const auto message = fmt::format("No platforms integrations were {}", actionedString);
		showInfo(message, "No result", true);
	}
	else
	{
		string targets;
		for (const auto &target : alteredPlatforms)
		{
			auto symbol = action == Action::INSTALL_INTEGRATIONS ? "+" : "-";
			targets += fmt::format("[{}] {}\n", symbol, wtos(target));
		}

		auto actionStr = action == Action::INSTALL_INTEGRATIONS ? "installed" : "removed";
		const auto message = fmt::format(
			"The following platform integrations were successfully {}:\n\n{}",
			actionStr, targets);
		showInfo(message, "Success");
	}
}

void installIntegration(const PlatformInstallation &platform)
{
	const auto integrationDLL = platform.architecture == Architecture::x32 ? INTEGRATION_32 : INTEGRATION_64;
	const auto integrationDllPath = getInstallDirPath() / integrationDLL;
	const auto versionDLLPath = platform.path / "version.dll";
	logger->debug(
		"Integration DLL path: '{}', Destination: '{}'",
		integrationDllPath.string(), versionDLLPath.string());

	// Terminate the process to release a possible lock on the files
	killProcess(platform.process);

	copy_file(integrationDllPath, versionDLLPath, copy_options::overwrite_existing);

	// TODO: This code is temporary.
	// It is meant to clean-up integration artifacts from previous versions.
	// It needs to be remove after several releases.
	const auto originalDLLPath = platform.path / "version_o.dll";
	DeleteFile(originalDLLPath.c_str());
}

void removeIntegration(const PlatformInstallation &platform)
{
	const auto versionDLLPath = platform.path / "version.dll";
	logger->debug("Version DLL path: '{}'", versionDLLPath.string());

	// Terminate the process to release potential locks on files
	killProcess(platform.process);

	DeleteFile(versionDLLPath.c_str());
}

void safelyAlterPlatform(Action action, const PlatformInstallation &platform)
{
	const auto actionString = action == Action::INSTALL_INTEGRATIONS ? "install" : "remove";
	const auto actioningString = action == Action::INSTALL_INTEGRATIONS ? "Installing" : "Removing";
	const auto actionedString = action == Action::INSTALL_INTEGRATIONS ? "installed" : "removed";

	const auto callback = action == Action::INSTALL_INTEGRATIONS ? installIntegration : removeIntegration;

	try
	{
		logger->info("{} '{}' platform integration", actioningString, wtos(platform.name));
		callback(platform);

		alteredPlatforms.push_back(platform.name);
		logger->info("Platform integration was successfully {}", actionedString);
	}
	catch (std::exception &ex)
	{
		showFatalError(fmt::format(
						   "Failed to {} {} integrations: {}",
						   actionString, wtos(platform.name), ex.what()),
					   false);
	}
}

void IntegrationWizard::alterPlatform(Action action, int platformID, map<int, PlatformInstallation> platforms)
{
	auto actioningString = action == Action::INSTALL_INTEGRATIONS ? "Installing" : "Removing";

	logger->info("{} integrations", actioningString);

	if (platformID == IntegrationWizard::ALL_PLATFORMS)
	{
		for (const auto &[key, platform] : platforms)
		{
			safelyAlterPlatform(action, platform);
		}
	}
	else
	{
		safelyAlterPlatform(action, platforms[platformID]);
	}

	showPostActionReport(action);
}

map<string, PlatformRegistry> platformRegMap = {
	// TODO: Use config process instead of hardcoded
	{EA_DESKTOP_NAME, PlatformRegistry{Architecture::x64, EA_DESKTOP_PROCESS, EA_DESKTOP_KEY, EA_DESKTOP_VALUE}},
	{EPIC_GAMES_32_NAME, PlatformRegistry{Architecture::x32, EPIC_GAMES_PROCESS, EPIC_GAMES_KEY, EPIC_GAMES_VALUE}},
	{EPIC_GAMES_64_NAME, PlatformRegistry{Architecture::x64, EPIC_GAMES_PROCESS, EPIC_GAMES_KEY, EPIC_GAMES_VALUE}},
	{ORIGIN_NAME, PlatformRegistry{Architecture::x32, ORIGIN_PROCESS, ORIGIN_KEY, ORIGIN_VALUE}},
	{STEAM_NAME, PlatformRegistry{Architecture::x32, STEAM_PROCESS, STEAM_KEY, STEAM_VALUE}},
	{UBISOFT_NAME, PlatformRegistry{Architecture::x32, UBISOFT_PROCESS, UBISOFT_KEY, UBISOFT_VALUE}},
};

map<int, PlatformInstallation> IntegrationWizard::getInstalledPlatforms()
{
	map<int, PlatformInstallation> installedPlatforms;

	int platformID = 1000;
	for (const auto &[name, platformRegistry] : platformRegMap)
	{
		const auto &[architecture, process, key, value] = platformRegistry;

		try
		{
			auto platformPath = absolute(getReg(key, value));

			if (std::filesystem::is_regular_file(platformPath))
			{
				platformPath = platformPath.parent_path();
			}
			else if (name == ORIGIN_NAME || name == EA_DESKTOP_NAME)
			{
				// Origin & EA Desktop store path to exe
				platformPath = platformPath.parent_path();
			}
			if (name == EPIC_GAMES_64_NAME || name == EPIC_GAMES_32_NAME)
			{
				platformPath = resolveEpicLauncherPath(platformPath);
			}

			if (std::filesystem::exists(platformPath))
				installedPlatforms[platformID++] = PlatformInstallation{platformPath, architecture, process, stow(name)};
		}
		catch (winreg::RegException &e)
		{ // This is normal if platform is not installed
			logger->warn(
				"Failed to obtain platform path from registry. Key: {}, Value: {}, Message: {}, Code: {}",
				key, value, e.what(), e.code().value());
		}
	}

	return installedPlatforms;
}
