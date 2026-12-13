@echo off
setlocal enabledelayedexpansion
cd /D "%~dp0"

echo ========================================================
echo  1. Localizando Visual Studio, Toolset e Inno Setup (ISCC)
echo ========================================================

set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%VSWHERE%" set "VSWHERE=%ProgramFiles%\Microsoft Visual Studio\Installer\vswhere.exe"

set "VSINSTALL="
set "MSBUILD="
if exist "%VSWHERE%" (
    for /f "usebackq tokens=*" %%i in (`"%VSWHERE%" -latest -requires Microsoft.Component.MSBuild -property installationPath`) do (
        set "VSINSTALL=%%i"
    )
    for /f "usebackq tokens=*" %%i in (`"%VSWHERE%" -latest -requires Microsoft.Component.MSBuild -find MSBuild\**\Bin\MSBuild.exe`) do (
        set "MSBUILD=%%i"
    )
)

if not defined MSBUILD (
    echo [ERRO] MSBuild.exe nao encontrado. Instale o Visual Studio ou Build Tools C++ com Windows SDK.
    pause
    exit /b 1
)

rem Detecta automaticamente o PlatformToolset mais recente instalado (ex.: v145, v143, v142)
set "TOOLSET="
if defined VSINSTALL (
    for %%T in (v145 v143 v142) do (
        if not defined TOOLSET if exist "%VSINSTALL%\MSBuild\Microsoft\VC\v170\Platforms\x64\PlatformToolsets\%%T" set "TOOLSET=%%T"
        if not defined TOOLSET if exist "%VSINSTALL%\MSBuild\Microsoft\VC\v180\Platforms\x64\PlatformToolsets\%%T" set "TOOLSET=%%T"
        if not defined TOOLSET if exist "%VSINSTALL%\MSBuild\Microsoft\VC\v160\Platforms\x64\PlatformToolsets\%%T" set "TOOLSET=%%T"
    )
)
set "TOOLSET_ARG="
if defined TOOLSET set "TOOLSET_ARG=/p:PlatformToolset=%TOOLSET%"

set "ISCC="
for %%I in (iscc.exe) do set "ISCC=%%~$PATH:I"
if not defined ISCC if exist "%ProgramFiles%\Inno Setup 7\ISCC.exe" set "ISCC=%ProgramFiles%\Inno Setup 7\ISCC.exe"
if not defined ISCC if exist "%ProgramFiles(x86)%\Inno Setup 7\ISCC.exe" set "ISCC=%ProgramFiles(x86)%\Inno Setup 7\ISCC.exe"
if not defined ISCC if exist "%ProgramFiles%\Inno Setup 6\ISCC.exe" set "ISCC=%ProgramFiles%\Inno Setup 6\ISCC.exe"
if not defined ISCC if exist "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe" set "ISCC=%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"

if not defined ISCC (
    echo [ERRO] ISCC.exe (Inno Setup) nao encontrado. Instale o Inno Setup 6 ou 7.
    pause
    exit /b 1
)

rem Detecta automaticamente o arquivo .sln na raiz
set "SLN_FILE="
for %%F in (*.sln) do set "SLN_FILE=%%F"
if not defined SLN_FILE (
    echo [ERRO] Nenhum arquivo .sln encontrado na pasta atual.
    pause
    exit /b 1
)

echo MSBuild : "%MSBUILD%"
if defined TOOLSET (echo Toolset : %TOOLSET%) else (echo Toolset : padrao do projeto)
echo ISCC    : "%ISCC%"
echo Solution: "%SLN_FILE%"
echo.

echo ========================================================
echo  2. Compilando Solution em Release x86 (Win32) e x64
echo ========================================================

"%MSBUILD%" "%SLN_FILE%" /t:Build /m /p:Configuration=Release /p:Platform=x86 %TOOLSET_ARG%
if errorlevel 1 (
    echo [ERRO] Falha ao compilar Release^|x86.
    pause
    exit /b 1
)

"%MSBUILD%" "%SLN_FILE%" /t:Build /m /p:Configuration=Release /p:Platform=x64 %TOOLSET_ARG%
if errorlevel 1 (
    echo [ERRO] Falha ao compilar Release^|x64.
    pause
    exit /b 1
)

echo.
echo ========================================================
echo  3. Verificando binarios em _Build\Release
echo ========================================================

if not exist "_Build\Release" mkdir "_Build\Release"

rem Garante que todos os binarios compilados estejam em _Build\Release
for %%D in ("Release" "Win32\Release" "x64\Release" "_Build\Win32\Release" "_Build\x64\Release") do (
    if exist "%%~D\*.exe" copy /Y "%%~D\*.exe" "_Build\Release\" >nul
    if exist "%%~D\*.dll" copy /Y "%%~D\*.dll" "_Build\Release\" >nul
)

set "MISSING=0"
for %%F in (
    IntegrationWizard32.exe
    Injector32.exe
    Injector64.exe
    Integration32.dll
    Integration64.dll
    Unlocker3