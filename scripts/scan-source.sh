#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"

need openhack
if [[ ! -f "$OPENHACK_HOME/settings.json" ]]; then
  echo "No OpenHack settings in $OPENHACK_HOME. Run make configure-ollama first, or configure a provider in the dashboard." >&2
  exit 1
fi
mkdir -p "$ROOT/reports"

echo "Scanning $ROOT/apps/kube-portal with OpenHack"
echo "Workspace: $OPENHACK_HOME"
openhack scan "$ROOT/apps/kube-portal" \
  --provider "custom:a1b2c3d4-e5f6-4789-a012-3456789abcde" \
  --model "$OLLAMA_MODEL" \
  --workers 1 \
  --steps 8 \
  --context "Local Kubernetes platform lab. Review kube-portal for tenant isolation, log file handling, debug routes, redirects, and browser rendering." \
  --json > "$ROOT/reports/openhack-source-scan.json"

echo "Wrote $ROOT/reports/openhack-source-scan.json"
openhack findings "$ROOT/apps/kube-portal"
