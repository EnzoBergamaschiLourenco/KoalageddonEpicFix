# 🐨 Koalageddon 💥
<font size="3">**Legit DLC Unlocker for Steam, Epic, Origin, EA Desktop & Uplay (R1)**</font> 

Welcome to the Koalageddon repository.
For user-friendly introduction or support, please check out the [official forum thread]. This document is meant for software developers.

# 🆕 Version 2

Check out the next major version of Koalageddon, currently in development, at [this repository](https://github.com/acidicoala/Koalageddon2#readme).

The informaion below is for version 1.

## 🗜 Solution Projects
#### 🧰 Common
This project is a static library that houses common functions of all other projects. For example, all projects need to access config file and logging utilites, so they are defined in this module.

#### 💉 Injector
This project is a simple DLL injector executable. The injector can be used as a command line utility that accepts 2 arguments: ID of the process which should be injected and DLL to inject.

#### 🔗 Integration
This project is a dynamic library that pretends to be `version.dll`. Nothing much going on here except for loading of the unlocker module.

#### 🧙🏼‍ Integration Wizard
This project is a trivial GUI utility that automatically installs the integration files and copies the original ones. The GUI is using [Task Dialog] available in Windows API.

#### 🔓 Unlocker
This project is a dynamic library which performs the main function of Koalageddon - DLC unlocking. It monitors DRM DLLs using undocumented WinAPI functions and suspends new processes before injection using undocumented functions as well. Once target DLLs have been identified, appropriate functions are hooked using the great PolyHook 2 library. A total of 4 hooking techniques are used in this project.

## 🛠 Dependencies
The solution uses a number of third party dependencies, which are available via [vcpkg].
Projects in the solution are configured to use static libraries instead of dynamic. If you wish to build the solution yourself, you would need to install the following libraries:

* [Boost preprocessor]
* [C++ Requests]
* [nlohmann JSON]
* [PolyHook 2.0]
* [spdlog]
* [TinyXML-2]
* [WinReg]

The solution includes the [install_vcpkg_dependencies.bat] script, which installs all of the above-mentioned dependencies with a single command.

You can verify installations via `vcpkg list`
## 🔢 Versioning

This project is following semantic versioning schema.

The version information is stored in the following files:
- [inno_setup.iss] - Used by the setup installer.
- [Integration.rc] - Used by Integration DLL.
- [constants.h] -  Used by Koalageddon binaries.

## 📄 License
This software is licensed under [Zero Clause BSD] license, terms of which are available in [LICENSE.txt]


[official forum thread]: https://cs.rin.ru/forum/viewtopic.php?f=10&t=112021
[Task Dialog]: https://docs.microsoft.com/en-us/windows/win32/controls/task-dialogs-overview#:~:text=A%20task%20dialog%20is%20a,features%20than%20a%20message%20box.
[vcpkg]: https://github.com/Microsoft/vcpkg#quick-start-windows
[spdlog]: https://github.com/gabime/spdlog
[nlohmann JSON]: https://github.com/nlohmann/json/
[PolyHook 2.0]: https://github.com/stevemk14ebr/PolyHook_2_0
[WinReg]: https://github.com/GiovanniDicanio/WinReg
[C++ Requests]: https://github.com/whoshuu/cpr
[TinyXML-2]: https://github.com/leethomason/tinyxml2
[Boost Preprocessor]: https://github.com/boostorg/preprocessor
[install_vcpkg_dependencies.bat]: ./install_vcpkg_dependencies.bat

[Zero Clause BSD]: https://choosealicense.com/licenses/0bsd/
[LICENSE.txt]: ./LICENSE.txt

[inno_setup.iss]: ./inno_setup.iss
[Integration.rc]: ./Integration/Integration.rc
[constants.h]: ./Common/src/constants.h

## Building from Source and Generating the Installer

Follow the steps below on a **Windows 10/11 (x64)** environment to set up the required tools, install dependencies, and generate the `_Build\KoalageddonInstaller.exe` installer.

---

### 1. Prerequisites and System Preparation

1. **Run Windows Update:**
   - Make sure Windows and its root certificates are up to date before installing Visual Studio and downloading packages via `vcpkg`.
2. **Install Git for Windows:**
   - Download and install from [git-scm.com](https://git-scm.com/download/win) (required to clone the repository and `vcpkg`).
3. **Install Visual Studio (2022 or 2026) / C++ Build Tools:**
   - Download the [Visual Studio Installer](https://visualstudio.microsoft.com/downloads/).
   - Under **Workloads**, select **Desktop development with C++**.
   - Under **Individual components**, make sure the following are selected:
     - **MSVC v143** or **v145** (x64/x86 C++ build tools)
     - **Windows 10 SDK** or **Windows 11 SDK** (e.g., `10.0.22621.0` or `10.0.26100.0`)
4. **Install Inno Setup (6 or 7):**
   - Download and install the latest version from [jrsoftware.org/isdl.php](https://jrsoftware.org/isdl.php) (required to compile `inno_setup.iss`).
   - *(Optional)* Add the installation folder (e.g., `C:\Program Files (x86)\Inno Setup 6` or `C:\Program Files\Inno Setup 7`) to your system `PATH`—`build_installer.bat` also automatically detects `ISCC.exe` in default installation paths.

---

### 2. Setting Up `vcpkg`

1. Open **Command Prompt (`cmd`)** or **PowerShell** as Administrator and clone `vcpkg` to the root of drive `C:\`:
   ```bat
   cd C:\
   git clone https://github.com/microsoft/vcpkg.git
   cd C:\vcpkg
   .\bootstrap-vcpkg.bat
   ```
2. Integrate `vcpkg` globally with MSBuild/Visual Studio so static headers and libraries are picked up automatically:
   ```bat
   C:\vcpkg\vcpkg.exe integrate install
   ```
3. *(Optional)* Add `C:\vcpkg` to your Windows `PATH` environment variable so you can run `vcpkg` from any directory.

---

### 3. Cloning the Project and Installing Dependencies

1. Clone this repository:
   ```bat
   git clone https://github.com/YOUR_USERNAME/koalageddonEpicFix.git
   cd koalageddonEpicFix
   ```
2. Run your dependencies script (or run the command below directly) to build and install all static libraries (`x86-windows-static` and `x64-windows-static`) via `vcpkg`:
   ```bat
   vcpkg install ^
       boost-preprocessor:x86-windows-static ^
       boost-preprocessor:x64-windows-static ^
       cpr:x86-windows-static ^
       cpr:x64-windows-static ^
       nlohmann-json:x86-windows-static ^
       nlohmann-json:x64-windows-static ^
       polyhook2[zydis]:x86-windows-static ^
       polyhook2[zydis]:x64-windows-static ^
       spdlog:x86-windows-static ^
       spdlog:x64-windows-static ^
       tinyxml2:x86-windows-static ^
       tinyxml2:x64-windows-static ^
       winreg:x86-windows-static ^
       winreg:x64-windows-static
   ```
   > **Note:** The first run of `vcpkg install` compiles all dependencies from source and may take 10 to 25 minutes depending on your CPU and connection speed.

---

### 4. Building the Project and Generating the Installer

1. In the root directory of the project, run the automated build script (by double-clicking it or running it from a terminal):
   ```bat
   build_installer.bat
   ```
2. The script will automatically handle:
   - Detecting `MSBuild.exe`, the installed `PlatformToolset` (`v145`/`v143`/`v142`), and Inno Setup's `ISCC.exe` compiler;
   - Building the full solution in **`Release | x86`** (`IntegrationWizard32.exe`, `Injector32.exe`, `Integration32.dll`, `Unlocker32.dll`);
   - Building the full solution in **`Release | x64`** (`Injector64.exe`, `Integration64.dll`, `Unlocker64.dll`);
   - Verifying all required binaries in `_Build\Release\`;
   - Packaging the final installer via `inno_setup.iss`.
3. Once completed, the installer will be available at:
   ```text
   _Build\KoalageddonInstaller.exe
   ```