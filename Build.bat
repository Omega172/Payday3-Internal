@echo off
setlocal
cd /d "%~dp0"
set MODE=%~1
if "%MODE%"=="" set MODE=release
set ARCH=x64
call "%~dp0Scripts\VsEnv.bat" %ARCH% || exit /b 1
cmake --preset windows-%ARCH%-%MODE% || exit /b 1
cmake --build Build/CMake || exit /b 1
echo Built %MODE% %ARCH% into Build\%MODE%\%ARCH%
