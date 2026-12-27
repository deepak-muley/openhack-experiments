#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export ROOT
export OPENHACK_HOME="${OPENHACK_HOME:-$ROOT/.openhack-local}"
export OPENHACK_TELEMETRY="${OPENHACK_TELEMETRY:-0}"
export OPENHACK_NO_UPDATE_CHECK="${OPENHACK_NO_UPDATE_CHECK:-1}"
export KIND_CLUSTER="${KIND_CLUSTER:-openhack-lab}"
export PORTAL_URL="${PORTAL_URL:-http://127.0.0.1:30080}"
export OLLAMA_MODEL="${OLLAMA_MODEL:-qwen3:8b}"
export PATH="$HOME/.local/bin:$PATH"

need() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "missing required command: $1" >&2
    exit 1
  }
}
