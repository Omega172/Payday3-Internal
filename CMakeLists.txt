cmake_minimum_required(VERSION 3.30)

set(OMEGAWARE_DEFAULT_NAME "Payday3-Internal")
set(OMEGAWARE_DEFAULT_VERSION "3.5.0")
set(OMEGAWARE_DEFAULT_GAME "PAYDAY 3")
set(OMEGAWARE_DEFAULT_ENGINE "unreal")
set(OMEGAWARE_UNREAL_SDK_FILES Basic.cpp CoreUObject_functions.cpp Engine_functions.cpp Starbreeze_functions.cpp)

set(OMEGAWARE_FRAMEWORK_VERSION "${OMEGAWARE_DEFAULT_VERSION}" CACHE STRING "Framework version as major.minor.patch, shown in the menu and log and written to the DLL version info")
# The OmegaWare targets only build for Windows (clang-cl); CMake/ClangCl-Windows.cmake sets that up.
if(NOT CMAKE_TOOLCHAIN_FILE)
    message(FATAL_ERROR "Configure with a preset (cmake --preset windows-x64-release, or linux-x64-release to cross compile): they select the clang-cl Windows toolchain.")
endif()
# Newest standard clang-cl supports; replaces /std:c++latest, which CMake's own -std flag would override.
set(CMAKE_CXX_STANDARD 26)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
set(CMAKE_MSVC_DEBUG_INFORMATION_FORMAT "$<$<CONFIG:Debug>:ProgramDatabase>")
project(Payday3-Internal VERSION ${OMEGAWARE_FRAMEWORK_VERSION} LANGUAGES CXX RC)

set(OMEGAWARE_ENGINE "${OMEGAWARE_DEFAULT_ENGINE}" CACHE STRING "Game engine the OmegaWare target is built for (unreal needs a Dumper-7 SDK, see OMEGAWARE_UNREAL_SDK)")
set_property(CACHE OMEGAWARE_ENGINE PROPERTY STRINGS none unreal unity)
set(OMEGAWARE_FRAMEWORK_NAME "${OMEGAWARE_DEFAULT_NAME}" CACHE STRING "Framework name: DLL file name, data folder under Documents, crash dumps and DLL version info (lowercase in the menu, log and console)")
set(OMEGAWARE_GAME "${OMEGAWARE_DEFAULT_GAME}" CACHE STRING "Name of the game this build targets, shown in the menu, log and DLL version info")
set(OMEGAWARE_PROCESS "" CACHE STRING "Executable the framework may start in, for example Palworld-Win64-Shipping.exe (empty starts in any process)")
set(OMEGAWARE_UNREAL_SDK "${CMAKE_SOURCE_DIR}/Source/Third-Party/Dumper-7/CppSDK" CACHE PATH "Path to a Dumper-7 CppSDK folder (the one containing SDK.hpp) for OMEGAWARE_ENGINE=unreal")
option(OMEGAWARE_GAME_DEPTH "Track the game's depth buffer so world drawing is hidden behind geometry (off avoids hooking the game's DX11/DX12 command lists)" OFF)
set(OMEGAWARE_PROXY "version" CACHE STRING "System DLL the OmegaWareProxy target replaces (exports come from Source/OmegaWareProxy/Exports, regenerate with GenerateProxyExports)")
set_property(CACHE OMEGAWARE_PROXY PROPERTY STRINGS version winmm dinput8)

include(CMake/OmegaLibraries.cmake)
OmegaLibraryDefault(strGuiDefault OmegaWare-GUI OmegaGUI)
OmegaLibraryDefault(strRenderHookDefault OmegaWare-RenderHook OmegaRenderHook)
OmegaLibraryDefault(strLocalizationDefault OmegaWare-Localization OmegaLocalization)
set(OMEGAWARE_GUI "${strGuiDefault}" CACHE PATH "Path to OmegaWare-GUI for the OmegaWare target (empty to disable)")
set(OMEGAWARE_RENDERHOOK "${strRenderHookDefault}" CACHE PATH "Path to OmegaWare-RenderHook for the OmegaWare target (empty to disable)")
set(OMEGAWARE_LOCALIZATION "${strLocalizationDefault}" CACHE PATH "Path to OmegaWare-Localization for the OmegaWare target (empty to disable)")

option(OMEGAGUI_DX9 "Build the Direct3D 9 backend" ON)
option(OMEGAGUI_DX10 "Build the Direct3D 10 backend" ON)
option(OMEGAGUI_DX11 "Build the Direct3D 11 backend" ON)
option(OMEGAGUI_DX12 "Build the Direct3D 12 backend" ON)
option(OMEGAGUI_OPENGL "Build the OpenGL 3.3 backend" ON)
if(DEFINED ENV{VULKAN_SDK})
    option(OMEGAGUI_VULKAN "Build the Vulkan backend (needs the Vulkan SDK headers via VULKAN_SDK)" ON)
else()
    option(OMEGAGUI_VULKAN "Build the Vulkan backend (needs the Vulkan SDK headers via VULKAN_SDK)" OFF)
endif()

# Build settings shared by every target, matching the xmake clang-cl setup.
set(OMEGAWARE_ARCH_FOLDER x64)
if(CMAKE_BUILD_TYPE STREQUAL "Debug")
    set(OMEGAWARE_MODE_FOLDER Debug)
else()
    set(OMEGAWARE_MODE_FOLDER Release)
endif()
set(OMEGAWARE_OUTPUT_DIR "${CMAKE_SOURCE_DIR}/Build/${OMEGAWARE_MODE_FOLDER}/${OMEGAWARE_ARCH_FOLDER}")
set(OMEGAWARE_CONFIG_DIR "${CMAKE_SOURCE_DIR}/Build/Config/${OMEGAWARE_ARCH_FOLDER}/${OMEGAWARE_MODE_FOLDER}")

set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
set(CMAKE_CXX_SCAN_FOR_MODULES OFF)
# xmake adds no warning level of its own, so drop the /W3 CMake puts in its default flags.
foreach(strVariable IN ITEMS CMAKE_C_FLAGS CMAKE_CXX_FLAGS)
    if(${strVariable})
        string(REGEX REPLACE "[/-]W[0-4]( |$)" "" ${strVariable} "${${strVariable}}")
    endif()
endforeach()
add_compile_options(
    -Wno-c++11-narrowing -Wno-microsoft-template-shadow -Wno-pragma-once-outside-header
    -Wno-pragma-system-header-outside-header -Wno-class-conversion -Wno-invalid-offsetof
    -Wno-implicitly-unsigned-literal -Wno-undefined-bool-conversion)

include(FetchContent)
set(FETCHCONTENT_QUIET OFF)
FetchContent_Declare(nlohmann_json GIT_REPOSITORY https://github.com/nlohmann/json.git GIT_TAG v3.12.0 GIT_SHALLOW ON)
FetchContent_Declare(safetyhook GIT_REPOSITORY https://github.com/cursey/safetyhook.git GIT_TAG v0.6.9 GIT_SHALLOW ON)
set(JSON_BuildTests OFF CACHE INTERNAL "")
set(JSON_Install OFF CACHE INTERNAL "")
set(SAFETYHOOK_BUILD_TEST OFF CACHE INTERNAL "")
set(ZYDIS_BUILD_DOXYGEN OFF CACHE INTERNAL "")
set(ZYDIS_BUILD_EXAMPLES OFF CACHE INTERNAL "")
set(ZYDIS_BUILD_TOOLS OFF CACHE INTERNAL "")
# Zydis and Zycore still declare cmake_minimum_required below 3.10, which CMake now flags as deprecated.
set(CMAKE_POLICY_VERSION_MINIMUM 3.10)
# Zycore probes for Doxygen unconditionally; the docs are never built here.
set(CMAKE_DISABLE_FIND_PACKAGE_Doxygen ON)
FetchContent_MakeAvailable(nlohmann_json safetyhook)

set(bOmegaLibraries ON)
foreach(strLibrary IN ITEMS GUI RENDERHOOK LOCALIZATION)
    if(NOT OMEGAWARE_${strLibrary} OR NOT IS_DIRECTORY "${OMEGAWARE_${strLibrary}}")
        set(bOmegaLibraries OFF)
    endif()
endforeach()
if(NOT bOmegaLibraries)
    message(FATAL_ERROR "OmegaWare needs OmegaWare-GUI, OmegaWare-RenderHook and OmegaWare-Localization: run git submodule update --init, or pass their paths in OMEGAWARE_GUI, OMEGAWARE_RENDERHOOK and OMEGAWARE_LOCALIZATION")
endif()

OmegaAddGui("${OMEGAWARE_GUI}")
OmegaAddRenderHook("${OMEGAWARE_RENDERHOOK}")
OmegaAddLocalization("${OMEGAWARE_LOCALIZATION}")

# Version.hpp from Version.hpp.in (xmake's configfile variables).
string(TOLOWER "${OMEGAWARE_FRAMEWORK_NAME}" OMEGAWARE_TITLE)
set(OMEGAWARE_NAME "${OMEGAWARE_FRAMEWORK_NAME}")
set(VERSION "${PROJECT_VERSION}")
set(VERSION_MAJOR "${PROJECT_VERSION_MAJOR}")
set(VERSION_MINOR "${PROJECT_VERSION_MINOR}")
set(VERSION_ALTER "${PROJECT_VERSION_PATCH}")
configure_file(Source/OmegaWare/Core/Version.hpp.in "${OMEGAWARE_CONFIG_DIR}/Version.hpp")

if(OMEGAWARE_ENGINE STREQUAL "unreal")
    set(aMissing "")
    foreach(strFile IN ITEMS SDK.hpp Assertions.inl NameCollisions.inl)
        if(NOT EXISTS "${OMEGAWARE_UNREAL_SDK}/${strFile}")
            list(APPEND aMissing ${strFile})
        endif()
    endforeach()
    if(aMissing)
        list(JOIN aMissing ", " strMissing)
        message(FATAL_ERROR "engine=unreal needs a Dumper-7 SDK in ${OMEGAWARE_UNREAL_SDK} (missing ${strMissing}): copy the CppSDK folder Dumper-7 generated there or set OMEGAWARE_UNREAL_SDK=<path>")
    endif()

    # The audit table of SDK member offsets, rebuilt when an SDK header changes, embedded through a resource.
    find_package(Python3 REQUIRED COMPONENTS Interpreter)
    file(GLOB aSdkHeaders CONFIGURE_DEPENDS "${OMEGAWARE_UNREAL_SDK}/SDK/*_classes.hpp" "${OMEGAWARE_UNREAL_SDK}/SDK/*_structs.hpp" "${OMEGAWARE_UNREAL_SDK}/SDK/*_parameters.hpp")
    set(strAuditTable "${OMEGAWARE_CONFIG_DIR}/SdkAudit.txt")
    set(strAuditResource "${OMEGAWARE_CONFIG_DIR}/SdkAudit.rc")
    file(WRITE "${strAuditResource}.tmp" "OMEGAWARE_SDK_AUDIT RCDATA \"${strAuditTable}\"\n")
    file(COPY_FILE "${strAuditResource}.tmp" "${strAuditResource}" ONLY_IF_DIFFERENT)
    file(REMOVE "${strAuditResource}.tmp")
    add_custom_command(OUTPUT "${strAuditTable}"
        COMMAND "${Python3_EXECUTABLE}" -I "${CMAKE_SOURCE_DIR}/Scripts/GenerateSdkAudit.py" "${OMEGAWARE_UNREAL_SDK}" "${strAuditTable}"
        DEPENDS ${aSdkHeaders} "${CMAKE_SOURCE_DIR}/Scripts/GenerateSdkAudit.py"
        COMMENT "Generating the SDK audit table")
    add_custom_target(OmegaWareSdkAudit DEPENDS "${strAuditTable}")
endif()

function(OmegaConfigureTarget strTarget strFolder)
    set_target_properties(${strTarget} PROPERTIES
        RUNTIME_OUTPUT_DIRECTORY "${OMEGAWARE_OUTPUT_DIR}/${strFolder}"
        LIBRARY_OUTPUT_DIRECTORY "${OMEGAWARE_OUTPUT_DIR}/${strFolder}"
        ARCHIVE_OUTPUT_DIRECTORY "${OMEGAWARE_OUTPUT_DIR}/${strFolder}"
        PDB_OUTPUT_DIRECTORY "${OMEGAWARE_OUTPUT_DIR}/${strFolder}"
        COMPILE_PDB_OUTPUT_DIRECTORY "${OMEGAWARE_OUTPUT_DIR}/${strFolder}")
    target_compile_options(${strTarget} PRIVATE /utf-8)
    target_compile_definitions(${strTarget} PRIVATE NOMINMAX WIN32_LEAN_AND_MEAN UNICODE _UNICODE)
endfunction()

function(OmegaAddUnrealSdk strTarget)
    target_compile_definitions(${strTarget} PRIVATE OMEGAWARE_ENGINE_UNREAL=1)
    target_include_directories(${strTarget} PRIVATE "${OMEGAWARE_UNREAL_SDK}")
    foreach(strFile IN LISTS OMEGAWARE_UNREAL_SDK_FILES)
        if(EXISTS "${OMEGAWARE_UNREAL_SDK}/SDK/${strFile}")
            target_sources(${strTarget} PRIVATE "${OMEGAWARE_UNREAL_SDK}/SDK/${strFile}")
            set_source_files_properties("${OMEGAWARE_UNREAL_SDK}/SDK/${strFile}" PROPERTIES COMPILE_OPTIONS "/wd4005;/wd4369")
        endif()
    endforeach()
endfunction()

# Everything the OmegaWare DLL and the proxy DLLs share.
file(GLOB_RECURSE aOmegaWareFiles CONFIGURE_DEPENDS "${CMAKE_SOURCE_DIR}/Source/OmegaWare/*.cpp")
list(FILTER aOmegaWareFiles EXCLUDE REGEX "/Source/OmegaWare/Engines/(Unity|Unreal)/")

function(OmegaConfigureFramework strTarget strFolder)
    target_sources(${strTarget} PRIVATE ${aOmegaWareFiles} Source/OmegaWare/Version.rc)
    OmegaConfigureTarget(${strTarget} ${strFolder})
    target_link_libraries(${strTarget} PRIVATE OmegaGUI OmegaRenderHook OmegaLocalization nlohmann_json::nlohmann_json)
    target_include_directories(${strTarget} PRIVATE Source/OmegaWare Source/OmegaWarePlugin "${OMEGAWARE_CONFIG_DIR}")
    target_precompile_headers(${strTarget} PRIVATE Source/OmegaWare/Pch/Pch.hpp)
    target_compile_definitions(${strTarget} PRIVATE OMEGAWARE_PLUGIN_HOST=1 OMEGAWARE_GAME_DEPTH=$<BOOL:${OMEGAWARE_GAME_DEPTH}>)
    set_source_files_properties(Source/OmegaWare/Version.rc PROPERTIES OBJECT_DEPENDS "${OMEGAWARE_CONFIG_DIR}/Version.hpp")

    if(OMEGAWARE_ENGINE STREQUAL "unity")
        file(GLOB aEngine CONFIGURE_DEPENDS "${CMAKE_SOURCE_DIR}/Source/OmegaWare/Engines/Unity/*.cpp")
        target_sources(${strTarget} PRIVATE ${aEngine})
        target_compile_definitions(${strTarget} PRIVATE OMEGAWARE_ENGINE_UNITY=1)
    elseif(OMEGAWARE_ENGINE STREQUAL "unreal")
        file(GLOB aEngine CONFIGURE_DEPENDS "${CMAKE_SOURCE_DIR}/Source/OmegaWare/Engines/Unreal/*.cpp")
        target_sources(${strTarget} PRIVATE ${aEngine} "${strAuditResource}")
        set_source_files_properties("${strAuditResource}" PROPERTIES OBJECT_DEPENDS "${strAuditTable}")
        add_dependencies(${strTarget} OmegaWareSdkAudit)
        OmegaAddUnrealSdk(${strTarget})
    endif()
endfunction()

add_library(OmegaWare SHARED)
OmegaConfigureFramework(OmegaWare OmegaWare)
set_target_properties(OmegaWare PROPERTIES OUTPUT_NAME "${OMEGAWARE_FRAMEWORK_NAME}" PREFIX "")

function(OmegaConfigureProxy strTarget strProxy strFolder)
    add_library(${strTarget} SHARED "Source/OmegaWareProxy/Exports/${strProxy}.cpp")
    OmegaConfigureFramework(${strTarget} ${strFolder})
    set_target_properties(${strTarget} PROPERTIES OUTPUT_NAME "${strProxy}" PREFIX "")
    target_compile_definitions(${strTarget} PRIVATE OMEGAWARE_PROXY=1 "OMEGAWARE_PROXY_DLL=\"${strProxy}.dll\"")
endfunction()

OmegaConfigureProxy(OmegaWareProxy ${OMEGAWARE_PROXY} OmegaWareProxy)

# The three proxies together, built with the Proxies target (xmake -g Proxies).
set(aProxyTargets "")
foreach(strProxy IN ITEMS version winmm dinput8)
    OmegaConfigureProxy(OmegaWareProxy-${strProxy} ${strProxy} OmegaWareProxies)
    set_target_properties(OmegaWareProxy-${strProxy} PROPERTIES EXCLUDE_FROM_ALL ON FOLDER Proxies)
    list(APPEND aProxyTargets OmegaWareProxy-${strProxy})
endforeach()
add_custom_target(Proxies DEPENDS ${aProxyTargets})

add_library(ExamplePlugin SHARED EXCLUDE_FROM_ALL Source/ExamplePlugin/ExamplePlugin.cpp)
OmegaConfigureTarget(ExamplePlugin ExamplePlugin)
target_include_directories(ExamplePlugin PRIVATE Source/OmegaWarePlugin)

file(GLOB aPluginDirs CONFIGURE_DEPENDS LIST_DIRECTORIES ON "${CMAKE_SOURCE_DIR}/Source/Plugins/*")
foreach(strPluginDir IN LISTS aPluginDirs)
    if(IS_DIRECTORY "${strPluginDir}")
        cmake_path(GET strPluginDir FILENAME strPlugin)
        file(GLOB_RECURSE aPluginFiles CONFIGURE_DEPENDS "${strPluginDir}/*.cpp")
        add_library(${strPlugin} SHARED ${aPluginFiles})
        OmegaConfigureTarget(${strPlugin} Plugins)
        set_target_properties(${strPlugin} PROPERTIES FOLDER Plugins)
        target_include_directories(${strPlugin} PRIVATE Source/OmegaWarePlugin "${strPluginDir}")
        if(OMEGAWARE_ENGINE STREQUAL "unreal")
            OmegaAddUnrealSdk(${strPlugin})
        endif()
    endif()
endforeach()

file(GLOB aTestFiles CONFIGURE_DEPENDS "${CMAKE_SOURCE_DIR}/Source/OmegaWareTests/*.cpp" "${CMAKE_SOURCE_DIR}/Source/OmegaWare/Memory/*.cpp")
list(APPEND aTestFiles
    Source/OmegaWare/Core/Log.cpp Source/OmegaWare/Core/Console.cpp Source/OmegaWare/Core/CrashDump.cpp
    Source/OmegaWare/Engines/Unreal/NamePool.cpp Source/OmegaWare/Engines/Unreal/ValidateThunk.cpp)
add_executable(OmegaWareTests ${aTestFiles})
OmegaConfigureTarget(OmegaWareTests OmegaWareTests)
target_link_libraries(OmegaWareTests PRIVATE OmegaRenderHook version)
target_include_directories(OmegaWareTests PRIVATE Source/OmegaWare)
target_compile_definitions(OmegaWareTests PRIVATE "OMEGAWARE_PROXY_DLL=\"${OMEGAWARE_PROXY}.dll\"")
if(OMEGAWARE_ENGINE STREQUAL "unity")
    file(GLOB aTestEngine CONFIGURE_DEPENDS "${CMAKE_SOURCE_DIR}/Source/OmegaWare/Engines/Unity/*.cpp")
    target_sources(OmegaWareTests PRIVATE ${aTestEngine})
    target_compile_definitions(OmegaWareTests PRIVATE OMEGAWARE_ENGINE_UNITY=1)
endif()
