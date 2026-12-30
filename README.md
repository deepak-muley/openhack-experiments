# openhack-experiments

Local lab for [OpenHack](https://github.com/openhackai/OpenHack), the open-source AI security scanner. The example app is **kube-portal**, a small Kubernetes platform dashboard. It runs on a [kind](https://kind.sigs.k8s.io/) cluster, lists tenant workloads from the API, and is the target for an OpenHack source scan and an authorized local pentest.

This repository does not vendor OpenHack. OpenHack is AGPL-3.0 and is installed separately.

## What this lab is for

OpenHack answers a different question from cluster scanners:

| Question | Tool |
| --- | --- |
| Does this Go app have tenant, path, auth, or rendering bugs? | OpenHack source scan |
| Can a running web app be abused from HTTP? | OpenHack pentest, only against a target you own |
| Is this cluster's RBAC, Pod Security, network policy, and image set in a safe posture? | [k8s-cluster-posture](https://github.com/deepak-muley/k8s-cluster-posture), Trivy, Kubescape, kube-linter, Grype |

Keep those jobs separate. The comparison is in [docs/comparison.md](docs/comparison.md). The recommendation is **not** to add OpenHack as a collector inside `k8s-cluster-posture`.

## Requirements

- macOS or Linux
- Go 1.22+
- Docker, `kind`, and `kubectl` for the cluster path
- An LLM with tool calling: local [Ollama](https://ollama.com/) or a free public API
- OpenHack CLI

This machine is a 16 GB Intel Mac. Use `qwen3:8b` locally. Larger security models such as `gemma4:26b` need more memory. See [docs/models.md](docs/models.md).

## Quick start

```bash
git clone https://github.com/deepak-muley/openhack-experiments.git
cd openhack-experiments

make test
make install-openhack
make ollama
make configure-ollama
make scan-source
```

To scan with OpenRouter instead, copy `.env.example` to `.env`, set `OPENROUTER_API_KEY`, then:

```bash
make configure-openrouter
make scan-source
```

`make configure-ollama` switches the same workspace back to local Ollama. Both endpoints stay saved.

The 27 December 2026 local Ollama run and the 28 December 2026 OpenRouter run are recorded in [docs/scan-output.md](docs/scan-output.md). Local Qwen3 reached OpenHack recon and then failed OpenHack's 300 second request timeout. The OpenRouter run published 25 findings and finished partial after one project-risk pass timed out.

Cluster path, after Docker is running:

```bash
make kind-up
open http://127.0.0.1:30080
```

Then open the OpenHack dashboard and start a pentest against `http://127.0.0.1:30080`. Confirm authorization only for this local lab. Full steps are in [docs/how-to-run.md](docs/how-to-run.md).

Without Kubernetes, `make run-local` serves the same app on `http://127.0.0.1:8080` with demo tenant data.

## Layout

```text
apps/kube-portal/     Example platform app and Dockerfile
deploy/kind/          kind cluster with host port 30080
deploy/k8s/           Namespaces, tenant workloads, portal RBAC and Service
scripts/              Install, Ollama, kind, source-scan, and OpenRouter helpers
docs/                 How to run, models, comparison, lab notes, scan output
```

## Safety

kube-portal is a disposable lab app with intentional review issues. Run it only on your machine or the `openhack-lab` kind cluster. Do not deploy it to a shared cluster. Pentest only systems you are authorized to test. Tear the cluster down with `make kind-down`.

OpenHack source scans send source excerpts to the configured model. A local Ollama model keeps that traffic on this machine. A public API does not.

## License

This lab is MIT. OpenHack itself is AGPL-3.0; see the upstream repository.
