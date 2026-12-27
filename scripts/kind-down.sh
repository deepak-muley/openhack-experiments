#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"

need kind
kind delete cluster --name "$KIND_CLUSTER"
