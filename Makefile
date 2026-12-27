ROOT := $(abspath .)
export OPENHACK_HOME ?= $(ROOT)/.openhack-local
export OPENHACK_TELEMETRY ?= 0
export PATH := $(HOME)/.local/bin:$(PATH)

.PHONY: help test build run-local install-openhack ollama configure-ollama kind-up kind-down scan-source dashboard

help:
	@echo "Targets:"
	@echo "  test              Run kube-portal unit tests"
	@echo "  build             Build the kube-portal binary"
	@echo "  run-local         Run kube-portal on :8080 without Kubernetes"
	@echo "  install-openhack  Install the OpenHack CLI"
	@echo "  ollama            Start Ollama if needed and pull the lab model"
	@echo "  configure-ollama  Point a local OpenHack workspace at Ollama"
	@echo "  kind-up           Create the kind cluster and deploy kube-portal"
	@echo "  kind-down         Delete the kind cluster"
	@echo "  scan-source       Run an OpenHack source scan of kube-portal"
	@echo "  dashboard         Open the OpenHack dashboard on port 6969"

test:
	cd apps/kube-portal && go test ./...

build:
	cd apps/kube-portal && go build -o kube-portal .

run-local:
	./scripts/run-local.sh

install-openhack:
	./scripts/install-openhack.sh

ollama:
	./scripts/setup-ollama.sh

configure-ollama:
	./scripts/configure-openhack-ollama.sh

kind-up:
	./scripts/kind-up.sh

kind-down:
	./scripts/kind-down.sh

scan-source:
	./scripts/scan-source.sh

dashboard:
	OPENHACK_HOME=$(OPENHACK_HOME) openhack --no-open --port 6969
