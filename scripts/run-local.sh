#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"

need go
cd "$ROOT/apps/kube-portal"
echo "Starting kube-portal on http://127.0.0.1:8080 in demo mode (no cluster required)"
LISTEN_ADDR=127.0.0.1:8080 LOG_DIR="$ROOT/apps/kube-portal/sample-logs" go run .
