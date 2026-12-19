#!/usr/bin/env bash
# Builds the test suite for Windows and runs it under wine.
set -euo pipefail
cd "$(dirname "$0")"
MODE="${1:-debug}"
ARCH=x64
PROXY="${2:-version}"
cmake --preset "linux-${ARCH}-${MODE}" "-DOMEGAWARE_PROXY=${PROXY}"
cmake --build Build/CMake --target OmegaWareProxy OmegaWareTests
exec wine "Build/${MODE^}/${ARCH}/OmegaWareTests/OmegaWareTests.exe"
