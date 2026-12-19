#!/usr/bin/env bash
# Cross compiles the Windows DLLs from Linux (needs the xwin Windows SDK, see README).
set -euo pipefail
cd "$(dirname "$0")"
MODE="${1:-release}"
ARCH=x64
cmake --preset "linux-${ARCH}-${MODE}"
cmake --build Build/CMake
echo "Built ${MODE} ${ARCH} into Build/${MODE^}/${ARCH}"
