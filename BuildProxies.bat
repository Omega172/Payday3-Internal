@echo off
setlocal
cd /d "%~dp0"
set MODE=%~1
if "%MODE%"=="" set MODE=release
set ARCH=x64
set FOLDER=Debug
if /i "%MODE%"=="release" set FOLDER=Release
call "%~dp0Scripts\VsEnv.bat" %ARCH% || exit /b 1
cmake --preset windows-%ARCH%-%MODE% || exit /b 1
cmake --build Build/CMake --target Proxies || exit /b 1
echo Built version.dll, winmm.dll and dinput8.dll into Build\%FOLDER%\%ARCH%\OmegaWareProxies
