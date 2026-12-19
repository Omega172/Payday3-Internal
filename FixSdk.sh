#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
if command -v pwsh >/dev/null 2>&1; then
    exec pwsh -NoProfile -File Scripts/FixSdk.ps1 "$@"
fi
exec python3 -I Scripts/FixSdk.py "$@"
