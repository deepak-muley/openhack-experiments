#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"

need python3

TARGET="${1:-}"
if [[ "$TARGET" != "ollama" && "$TARGET" != "openrouter" ]]; then
  echo "usage: $0 ollama|openrouter" >&2
  exit 1
fi

if [[ -f "$ROOT/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "$ROOT/.env"
  set +a
fi

mkdir -p "$OPENHACK_HOME"
chmod 700 "$OPENHACK_HOME"

OLLAMA_ENDPOINT_ID="a1b2c3d4-e5f6-4789-a012-3456789abcde"
OPENROUTER_ENDPOINT_ID="c3d4e5f6-a7b8-4901-8234-56789abcdef0"
OPENROUTER_MODEL="${OPENROUTER_MODEL:-nvidia/nemotron-3.5-super-vl:free}"

TARGET="$TARGET" \
OLLAMA_ENDPOINT_ID="$OLLAMA_ENDPOINT_ID" \
OPENROUTER_ENDPOINT_ID="$OPENROUTER_ENDPOINT_ID" \
OLLAMA_MODEL="$OLLAMA_MODEL" \
OPENROUTER_MODEL="$OPENROUTER_MODEL" \
OPENHACK_HOME="$OPENHACK_HOME" \
OPENROUTER_API_KEY="${OPENROUTER_API_KEY:-}" \
python3 - <<'PY'
import json, os, stat
from pathlib import Path

home = Path(os.environ["OPENHACK_HOME"])
settings_path = home / "settings.json"
creds_path = home / "credentials.json"
target = os.environ["TARGET"]
ollama_id = os.environ["OLLAMA_ENDPOINT_ID"]
openrouter_id = os.environ["OPENROUTER_ENDPOINT_ID"]
ollama_ref = f"custom:{ollama_id}"
openrouter_ref = f"custom:{openrouter_id}"

existing = {}
if settings_path.exists():
    existing = json.loads(settings_path.read_text())

models = dict(existing.get("models") or {})
models.setdefault(ollama_ref, os.environ["OLLAMA_MODEL"])
if target == "ollama":
    provider = ollama_ref
    model = models[ollama_ref]
else:
    models[openrouter_ref] = os.environ["OPENROUTER_MODEL"]
    provider = openrouter_ref
    model = models[openrouter_ref]
    key = os.environ.get("OPENROUTER_API_KEY", "").strip()
    if not key:
        raise SystemExit("OPENROUTER_API_KEY is not set. Copy .env.example to .env and add the key.")
    creds = {}
    if creds_path.exists():
        creds = json.loads(creds_path.read_text())
    creds[openrouter_ref] = key
    creds_path.write_text(json.dumps(creds, indent=2) + "\n")
    creds_path.chmod(stat.S_IRUSR | stat.S_IWUSR)

settings = {
    "provider": provider,
    "model": model,
    "models": models,
    "customEndpoints": [
        {
            "id": ollama_id,
            "name": "Local Ollama",
            "baseUrl": "http://127.0.0.1:11434/v1",
            "api": "chat_completions",
            "auth": "none",
            "header": "",
        },
        {
            "id": openrouter_id,
            "name": "OpenRouter",
            "baseUrl": "https://openrouter.ai/api/v1",
            "api": "chat_completions",
            "auth": "bearer",
            "header": "",
        },
    ],
    "workers": existing.get("workers", 1),
    "maxScanUsd": existing.get("maxScanUsd", 50),
    "steps": existing.get("steps", 8),
    "context": existing.get("context") or "Local Kubernetes platform lab. kube-portal is a tenant dashboard for a kind cluster. Review tenant isolation, log file handling, debug routes, redirects, and browser rendering.",
    "port": existing.get("port", 6969),
    "telemetry": False,
    "updateCheck": False,
}
settings_path.write_text(json.dumps(settings, indent=2) + "\n")
print(f"Wrote {settings_path}")
print(f"Active provider {provider} model {model}")
print("Saved endpoints: Local Ollama, OpenRouter")
print("Switch with: make configure-ollama   or   make configure-openrouter")
PY
