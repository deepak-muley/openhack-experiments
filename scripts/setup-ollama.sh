#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"

need ollama

if ! curl -fsS http://127.0.0.1:11434/api/tags >/dev/null 2>&1; then
  echo "Starting Ollama on 0.0.0.0:11434 so a Docker pentest sandbox can reach the host."
  # Binding on all interfaces is only for this local lab. Stop Ollama when finished.
  OLLAMA_HOST=0.0.0.0:11434 ollama serve >/tmp/openhack-ollama.log 2>&1 &
  for _ in $(seq 1 30); do
    if curl -fsS http://127.0.0.1:11434/api/tags >/dev/null 2>&1; then
      break
    fi
    sleep 1
  done
fi

if ! curl -fsS http://127.0.0.1:11434/api/tags >/dev/null 2>&1; then
  echo "Ollama did not start. Run: ollama serve" >&2
  exit 1
fi

echo "Pulling $OLLAMA_MODEL"
ollama pull "$OLLAMA_MODEL"

echo "Checking the OpenAI-compatible endpoint"
curl -fsS http://127.0.0.1:11434/v1/models | head -c 400
echo
echo "Ollama is ready with model $OLLAMA_MODEL"
