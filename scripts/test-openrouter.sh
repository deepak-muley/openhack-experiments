#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"

need curl
need python3

if [[ -f "$ROOT/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "$ROOT/.env"
  set +a
fi

if [[ -z "${OPENROUTER_API_KEY:-}" ]]; then
  echo "OPENROUTER_API_KEY is not set. Copy .env.example to .env and add the key." >&2
  exit 1
fi

#
# curl https://openrouter.ai/api/v1/chat/completions \
#   -H "Content-Type: application/json" \
#   -H "Authorization: Bearer <OPENROUTER_API_KEY>" \
#   -d '{
#   "model": "openrouter/free",
#   "messages": [
#     {
#       "role": "user",
#       "content": "What is the meaning of life?"
#     }
#   ]
# }'
#

MODEL="${OPENROUTER_PROBE_MODEL:-openrouter/free}"
PROMPT="${OPENROUTER_PROMPT:-What is the meaning of life?}"

payload="$(MODEL="$MODEL" PROMPT="$PROMPT" python3 - <<'PY'
import json, os
print(json.dumps({
    "model": os.environ["MODEL"],
    "messages": [{"role": "user", "content": os.environ["PROMPT"]}],
}))
PY
)"

curl -sS https://openrouter.ai/api/v1/chat/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${OPENROUTER_API_KEY}" \
  -d "$payload"
echo
