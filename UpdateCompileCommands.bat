@echo off
setlocal
cd /d "%~dp0"
set MODE=%~1
if "%MODE%"=="" set MODE=debug
set ARCH=x64
call "%~dp0Scripts\VsEnv.bat" %ARCH% || exit /b 1
cmake --preset windows-%ARCH%-%MODE% || exit /b 1
echo compile_commands.json written to Build\CMake, .zed\settings.json points clangd there
