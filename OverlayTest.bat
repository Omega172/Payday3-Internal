@echo off
setlocal
cd /d "%~dp0"
set MODE=%~1
set BACKENDS=%~2
if "%MODE%"=="" set MODE=release
set ARCH=x64
if "%BACKENDS%"=="" set BACKENDS=dx9,dx10,dx11,dx12,opengl,vulkan
set FOLDER=Debug
if /i "%MODE%"=="release" set FOLDER=Release
set CACHE=Build\CMake\CMakeCache.txt
set OLDENGINE=
set OLDPROXY=
if exist "%CACHE%" (
    for /f "tokens=2 delims==" %%V in ('findstr /b "OMEGAWARE_ENGINE:" "%CACHE%"') do set OLDENGINE=%%V
    for /f "tokens=2 delims==" %%V in ('findstr /b "OMEGAWARE_PROXY:" "%CACHE%"') do set OLDPROXY=%%V
)
call "%~dp0Scripts\VsEnv.bat" %ARCH% || exit /b 1
rem The GUI demo still builds with the OmegaWare-GUI submodule's own xmake script.
call "%~dp0Source\Third-Party\OmegaWareProjects\OmegaWare-GUI\Build.bat" %MODE% %ARCH% || exit /b 1
cmake --preset windows-%ARCH%-%MODE% -DOMEGAWARE_PROXY=version -DOMEGAWARE_ENGINE=none || exit /b 1
cmake --build Build/CMake --target OmegaWareProxy || exit /b 1
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Scripts\OverlayTest\HostMatrix.ps1" -Configs "%ARCH% %FOLDER%" -Backends "%BACKENDS%" %3
set RESULT=%ERRORLEVEL%
if defined OLDENGINE if defined OLDPROXY (
    echo Restoring the previous build options: engine=%OLDENGINE% proxy=%OLDPROXY%
    cmake --preset windows-%ARCH%-%MODE% -DOMEGAWARE_PROXY=%OLDPROXY% -DOMEGAWARE_ENGINE=%OLDENGINE%
    cmake --build Build/CMake --target OmegaWareProxy
)
exit /b %RESULT%
