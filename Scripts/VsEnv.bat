@echo off
rem Sets up the Visual Studio developer environment (Windows SDK and CRT paths for clang-cl) for the given arch.
rem Call it with "call", it changes the environment of the calling cmd.exe on purpose.
set "VSENV_ARCH=%~1"
if "%VSENV_ARCH%"=="" set "VSENV_ARCH=x64"
if exist "%ProgramFiles%\LLVM\bin" set "PATH=%ProgramFiles%\LLVM\bin;%PATH%"
if /i "%VSCMD_ARG_TGT_ARCH%"=="%VSENV_ARCH%" exit /b 0
set "VSENV_VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%VSENV_VSWHERE%" (
    echo vswhere.exe not found: install Visual Studio with the C++ build tools
    exit /b 1
)
set "VSENV_ROOT="
for /f "usebackq delims=" %%I in (`"%VSENV_VSWHERE%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VSENV_ROOT=%%I"
if not defined VSENV_ROOT (
    echo no Visual Studio with the C++ build tools found
    exit /b 1
)
call "%VSENV_ROOT%\VC\Auxiliary\Build\vcvarsall.bat" %VSENV_ARCH% >nul || exit /b 1
exit /b 0
