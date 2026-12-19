@echo off
setlocal
cd /d "%~dp0"
set MODE=%~1
set PROXY=%~2
if "%MODE%"=="" set MODE=debug
set ARCH=x64
if "%PROXY%"=="" set PROXY=version
set FOLDER=Debug
if /i "%MODE%"=="release" set FOLDER=Release
call "%~dp0Scripts\VsEnv.bat" %ARCH% || exit /b 1
cmake --preset windows-%ARCH%-%MODE% -DOMEGAWARE_PROXY=%PROXY% || exit /b 1
cmake --build Build/CMake --target OmegaWareProxy OmegaWareTests || exit /b 1
"Build\%FOLDER%\%ARCH%\OmegaWareTests\OmegaWareTests.exe"
