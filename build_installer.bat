@echo off
setlocal enabledelayedexpansion
cd /D "%~dp0"

echo ========================================================
echo 1. Localizando MSBuild e Inno Setup (ISCC)
echo ========================================================

set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%VSWHERE%" set "VSWHERE=%ProgramFiles%\Microsoft Visual Studio\Installer\vswhere.exe"

set "MSBUILD="
if exist "%VSWHERE%" (
    for /f "usebackq tokens=*" %%i in (`"%VSWHERE%" -latest -requires Microsoft.Component.MSBuild -find MSBuild\**\Bin\MSBuild.exe`) do (
        set "MSBUILD=%%i"
    )
)

if not defined MSBUILD (
    echo [ERRO] MSBuild.exe nao encontrado.
    pause
    exit /b 1
)

set "ISCC="
for %%I in (iscc.exe) do set "ISCC=%%~$PATH:I"
if not defined ISCC if exist "%ProgramFiles%\Inno Setup 7\ISCC.exe" set "ISCC=%ProgramFiles%\Inno Setup 7\ISCC.exe"
if not defined ISCC if exist "%ProgramFiles(x86)%\Inno Setup 7\ISCC.exe" set "ISCC=%ProgramFiles(x86)%\Inno Setup 7\ISCC.exe"
if not defined ISCC if exist "%ProgramFiles%\Inno Setup 6\ISCC.exe" set "ISCC=%ProgramFiles%\Inno Setup 6\ISCC.exe"
if not defined ISCC if exist "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe" set "ISCC=%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"

if not defined ISCC (
    echo [ERRO] ISCC.exe nao encontrado.
    pause
    exit /b 1
)

set "SLN_FILE="
for %%F in (*.sln) do set "SLN_FILE=%%F"
if not defined SLN_FILE (
    echo [ERRO] Nenhum arquivo .sln encontrado.
    pause
    exit /b 1
)

echo MSBuild : "%MSBUILD%"
echo ISCC    : "%ISCC%"
echo Solution: "%SLN_FILE%"
echo.

echo ========================================================
echo 2. Compilando Release x86 e x64
echo ========================================================

"%MSBUILD%" "%SLN_FILE%" /t:Build /m /p:Configuration=Release /p:Platform=x86 /p:PlatformToolset=v145
if errorlevel 1 (
    echo [ERRO] Falha no MSBuild Release^|x86.
    pause
    exit /b 1
)

"%MSBUILD%" "%SLN_FILE%" /t:Build /m /p:Configuration=Release /p:Platform=x64 /p:PlatformToolset=v145
if errorlevel 1 (
    echo [ERRO] Falha no MSBuild Release^|x64.
    pause
    exit /b 1
)

echo.
echo ========================================================
echo 3. Copiando e verificando binarios em _Build\Release
echo ========================================================

if not exist "_Build\Release" mkdir "_Build\Release"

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
    Unlocker32.dll
    Unlocker64.dll
) do (
    if not exist "_Build\Release\%%F" (
        echo [FALTANDO] _Build\Release\%%F
        set "MISSING=1"
    )
)

if "%MISSING%"=="1" (
    echo [ERRO] Faltam binarios em _Build\Release.
    pause
    exit /b 1
)

echo.
echo ========================================================
echo 4. Gerando instalador com Inno Setup
echo ========================================================

"%ISCC%" "inno_setup.iss"
if errorlevel 1 (
    echo [ERRO] Falha no ISCC.
    pause
    exit /b 1
)

echo.
echo Concluido! Instalador em: _Build\KoalageddonInstaller.exe
pause