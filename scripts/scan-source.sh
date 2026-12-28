#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"

need openhack
need python3
if [[ ! -f "$OPENHACK_HOME/settings.json" ]]; then
  echo "No OpenHack settings in $OPENHACK_HOME. Run make configure-openrouter or make configure-ollama first." >&2
  exit 1
fi
mkdir -p "$ROOT/reports"

PROVIDER="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["provider"])' "$OPENHACK_HOME/settings.json")"
MODEL="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["model"])' "$OPENHACK_HOME/settings.json")"

echo "Scanning $ROOT/apps/kube-portal with OpenHack"
echo "Workspace: $OPENHACK_HOME"
echo "Provider: $PROVIDER"
echo "Model: $MODEL"
set +e
openhack scan "$ROOT/apps/kube-portal" \
  --provider "$PROVIDER" \
  --model "$MODEL" \
  --workers 1 \
  --steps 8 \
  --context "Local Kubernetes platform lab. Review kube-portal for tenant isolation, log file handling, debug routes, redirects, and browser rendering." \
  --json > "$ROOT/reports/openhack-source-scan.json"
scan_status=$?
set -e

echo "Wrote $ROOT/reports/openhack-source-scan.json"
openhack findings "$ROOT/apps/kube-portal"
exit "$scan_status"
