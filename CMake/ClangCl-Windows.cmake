# Windows toolchain: clang-cl with lld-link and llvm-lib (the MSVC style archiver mode of llvm-ar, which CMake needs for clang-cl).
# Windows host: runs from a Visual Studio developer environment (Scripts/VsEnv.bat sets it up).
# Linux host: cross compiles against an xwin splat, pointed to by the XWIN_ROOT environment variable (default ~/.xwin).
set(CMAKE_SYSTEM_NAME Windows)

# PAYDAY 3 is x64 only.
set(CMAKE_SYSTEM_PROCESSOR AMD64)
set(OMEGAWARE_TRIPLE x86_64-pc-windows-msvc)
set(OMEGAWARE_XWIN_ARCH x86_64)

function(OmegaFindLlvmTool strVariable strName)
    find_program(${strVariable} NAMES ${strName}
        HINTS "$ENV{ProgramFiles}/LLVM/bin" "$ENV{LLVM_PATH}/bin"
        DOC "LLVM tool ${strName}")
    if(NOT ${strVariable})
        message(FATAL_ERROR "${strName} not found: install LLVM and put it on PATH")
    endif()
    set(${strVariable} "${${strVariable}}" PARENT_SCOPE)
endfunction()

OmegaFindLlvmTool(OMEGAWARE_CLANG_CL clang-cl)
OmegaFindLlvmTool(OMEGAWARE_LLD_LINK lld-link)
OmegaFindLlvmTool(OMEGAWARE_LLVM_AR llvm-lib)
OmegaFindLlvmTool(OMEGAWARE_LLVM_RC llvm-rc)

set(CMAKE_C_COMPILER "${OMEGAWARE_CLANG_CL}")
set(CMAKE_CXX_COMPILER "${OMEGAWARE_CLANG_CL}")
set(CMAKE_LINKER "${OMEGAWARE_LLD_LINK}")
set(CMAKE_AR "${OMEGAWARE_LLVM_AR}")
set(CMAKE_RC_COMPILER "${OMEGAWARE_LLVM_RC}")
set(CMAKE_C_COMPILER_TARGET ${OMEGAWARE_TRIPLE})
set(CMAKE_CXX_COMPILER_TARGET ${OMEGAWARE_TRIPLE})

if(CMAKE_HOST_WIN32)
    # The target triple makes clang-cl build for x86 or x64 whatever environment variables say.
    set(CMAKE_C_FLAGS_INIT "--target=${OMEGAWARE_TRIPLE}")
    set(CMAKE_CXX_FLAGS_INIT "--target=${OMEGAWARE_TRIPLE}")
else()
    if(DEFINED ENV{XWIN_ROOT})
        set(strXwin "$ENV{XWIN_ROOT}")
    elseif(IS_DIRECTORY "$ENV{HOME}/.xwin")
        set(strXwin "$ENV{HOME}/.xwin")
    else()
        message(FATAL_ERROR "Cross compiling needs the Windows SDK and CRT: run `xwin --accept-license splat --output ~/.xwin` or export XWIN_ROOT=<splat folder>")
    endif()
    set(aIncludes "${strXwin}/crt/include" "${strXwin}/sdk/include/ucrt" "${strXwin}/sdk/include/um" "${strXwin}/sdk/include/shared" "${strXwin}/sdk/include/winrt")
    set(aLibraries "${strXwin}/crt/lib/${OMEGAWARE_XWIN_ARCH}" "${strXwin}/sdk/lib/ucrt/${OMEGAWARE_XWIN_ARCH}" "${strXwin}/sdk/lib/um/${OMEGAWARE_XWIN_ARCH}")
    set(strFlags "--target=${OMEGAWARE_TRIPLE} -fuse-ld=lld")
    foreach(strInclude IN LISTS aIncludes)
        string(APPEND strFlags " /imsvc \"${strInclude}\"")
    endforeach()
    set(strLinkFlags "")
    foreach(strLibrary IN LISTS aLibraries)
        string(APPEND strLinkFlags " /libpath:\"${strLibrary}\"")
    endforeach()
    set(CMAKE_C_FLAGS_INIT "${strFlags}")
    set(CMAKE_CXX_FLAGS_INIT "${strFlags}")
    set(CMAKE_EXE_LINKER_FLAGS_INIT "${strLinkFlags}")
    set(CMAKE_SHARED_LINKER_FLAGS_INIT "${strLinkFlags}")
    set(CMAKE_MODULE_LINKER_FLAGS_INIT "${strLinkFlags}")
    set(CMAKE_STATIC_LINKER_FLAGS_INIT "")
    set(CMAKE_RC_FLAGS_INIT "/I \"${strXwin}/sdk/include/um\" /I \"${strXwin}/sdk/include/shared\" /I \"${strXwin}/sdk/include/winrt\" /I \"${strXwin}/crt/include\"")
    set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
endif()
