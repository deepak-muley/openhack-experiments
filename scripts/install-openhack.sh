#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"

if command -v openhack >/dev/null 2>&1; then
  openhack version
  exit 0
fi

echo "Installing OpenHack into \$HOME/.local/bin"
curl -fsSL https://install.openhack.com | sh
export PATH="$HOME/.local/bin:$PATH"
need openhack
openhack version
