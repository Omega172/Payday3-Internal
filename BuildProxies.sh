#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
MODE="${1:-release}"
ARCH=x64
cmake --preset "linux-${ARCH}-${MODE}"
cmake --build Build/CMake --target Proxies
echo "Built version.dll, winmm.dll and dinput8.dll into Build/${MODE^}/${ARCH}/OmegaWareProxies"
