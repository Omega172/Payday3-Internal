#!/usr/bin/env bash
# Builds the engine-less proxy and runs the overlay host matrix. The matrix drives real Windows
# windows and graphics backends, so the powershell part only works on a Windows machine.
set -euo pipefail
cd "$(dirname "$0")"
MODE="${1:-release}"
ARCH=x64
BACKENDS="${2:-dx9,dx10,dx11,dx12,opengl,vulkan}"
CACHE=Build/CMake/CMakeCache.txt
OLD_ENGINE=""
OLD_PROXY=""
if [[ -f "$CACHE" ]]; then
    OLD_ENGINE="$(sed -n 's/^OMEGAWARE_ENGINE:[A-Z]*=//p' "$CACHE")"
    OLD_PROXY="$(sed -n 's/^OMEGAWARE_PROXY:[A-Z]*=//p' "$CACHE")"
fi
# The GUI demo still builds with the OmegaWare-GUI submodule's own xmake script, which is Windows only.
cmake --preset "linux-${ARCH}-${MODE}" -DOMEGAWARE_PROXY=version -DOMEGAWARE_ENGINE=none
cmake --build Build/CMake --target OmegaWareProxy
RESULT=0
pwsh -NoProfile -File Scripts/OverlayTest/HostMatrix.ps1 -Configs "${ARCH} ${MODE^}" -Backends "$BACKENDS" "${@:3}" || RESULT=$?
if [[ -n "$OLD_ENGINE" && -n "$OLD_PROXY" ]]; then
    echo "Restoring the previous build options: engine=${OLD_ENGINE} proxy=${OLD_PROXY}"
    cmake --preset "linux-${ARCH}-${MODE}" "-DOMEGAWARE_PROXY=${OLD_PROXY}" "-DOMEGAWARE_ENGINE=${OLD_ENGINE}"
    cmake --build Build/CMake --target OmegaWareProxy
fi
exit "$RESULT"
