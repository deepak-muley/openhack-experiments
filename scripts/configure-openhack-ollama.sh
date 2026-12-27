#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"

mkdir -p "$OPENHACK_HOME"
ENDPOINT_ID="a1b2c3d4-e5f6-4789-a012-3456789abcde"
PROVIDER="custom:${ENDPOINT_ID}"

cat > "$OPENHACK_HOME/settings.json" <<EOF
{
  "provider": "${PROVIDER}",
  "model": "${OLLAMA_MODEL}",
  "models": {
    "${PROVIDER}": "${OLLAMA_MODEL}"
  },
  "customEndpoints": [
    {
      "id": "${ENDPOINT_ID}",
      "name": "Local Ollama",
      "baseUrl": "http://127.0.0.1:11434/v1",
      "api": "chat_completions",
      "auth": "none",
      "header": ""
    }
  ],
  "workers": 1,
  "maxScanUsd": 50,
  "steps": 8,
  "context": "Local Kubernetes platform lab. kube-portal is a tenant dashboard for a kind cluster. Review tenant isolation, log file handling, debug routes, redirects, and browser rendering.",
  "port": 6969,
  "telemetry": false,
  "updateCheck": false
}
EOF

echo "Wrote $OPENHACK_HOME/settings.json"
echo "Provider $PROVIDER model $OLLAMA_MODEL"
