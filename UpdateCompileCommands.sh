#!/usr/bin/env bash
# compile_commands.json is written to Build/CMake, where .zed/settings.json points clangd.
set -euo pipefail
cd "$(dirname "$0")"
MODE="${1:-debug}"
ARCH=x64
cmake --preset "linux-${ARCH}-${MODE}"
echo "compile_commands.json written to Build/CMake"
