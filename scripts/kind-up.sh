#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"

need docker
need kind
need kubectl

if ! docker info >/dev/null 2>&1; then
  echo "Docker is not running. Start Docker Desktop, OrbStack, or Colima, then retry." >&2
  exit 1
fi

if ! kind get clusters | grep -qx "$KIND_CLUSTER"; then
  kind create cluster --config "$ROOT/deploy/kind/kind-config.yaml"
fi

kubectl config use-context "kind-${KIND_CLUSTER}" >/dev/null
kubectl apply -f "$ROOT/deploy/k8s/namespaces.yaml"
kubectl apply -f "$ROOT/deploy/k8s/tenants.yaml"

echo "Building kube-portal:lab"
docker build -t kube-portal:lab "$ROOT/apps/kube-portal"
kind load docker-image kube-portal:lab --name "$KIND_CLUSTER"

kubectl apply -f "$ROOT/deploy/k8s/portal.yaml"
kubectl -n kube-portal rollout status deploy/kube-portal --timeout=180s

echo "Waiting for $PORTAL_URL/healthz"
for _ in $(seq 1 30); do
  if curl -fsS "$PORTAL_URL/healthz" >/dev/null 2>&1; then
    echo "kube-portal is up at $PORTAL_URL"
    exit 0
  fi
  sleep 2
done

echo "kube-portal did not become reachable at $PORTAL_URL" >&2
kubectl -n kube-portal get pods,svc
exit 1
