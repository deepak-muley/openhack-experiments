# How to run

This is the full path: install tools, choose a model, scan kube-portal source, bring up kind, and optionally pentest the local app.

OpenHack pentests are started from the dashboard. The CLI covers install, source scans, findings, and settings.

## 1. Install OpenHack

```bash
make install-openhack
openhack version
openhack providers
```

The installer puts `openhack` in `~/.local/bin`. If the shell cannot find it:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

This lab stores OpenHack data in `.openhack-local/` through `OPENHACK_HOME`, so it does not overwrite a personal `~/.openhack` workspace.

## 2. Choose a free model

OpenHack needs a model that supports tool calling.

### Local Ollama, no API bill

Ollama is already installed on this machine. The client here is 0.5.12. Upgrade if a newer model fails to pull:

```bash
ollama --version
brew upgrade ollama   # or reinstall from https://ollama.com/download
```

On a 16 GB Intel Mac, pull the 8B model:

```bash
make ollama
make configure-ollama
```

That starts Ollama on `0.0.0.0:11434` if it is not already running, pulls `qwen3:8b`, and writes `.openhack-local/settings.json` with a custom OpenAI-compatible endpoint:

- Base URL: `http://127.0.0.1:11434/v1`
- API: Chat Completions
- Auth: none
- Model: `qwen3:8b`
- Workers: `1` because a local CPU model should not run many agents at once

Check the endpoint:

```bash
curl -s http://127.0.0.1:11434/v1/models
curl -s http://127.0.0.1:11434/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"qwen3:8b","messages":[{"role":"user","content":"Reply with pong"}]}'
```

You can also set the same endpoint in the dashboard: **Settings → Provider → custom endpoint**.

A source scan on CPU is slow. Leave `workers` at 1 and `steps` at 8 for the first run.

The recorded run on this 16 GB Intel Mac is in [scan-output.md](scan-output.md). OpenHack 2.1.1 times out each model request after 300 seconds. Local Qwen3 reached recon and then failed that timeout, including `qwen3:4b`. Use a hosted tool-calling API if you need findings from this machine.

### Free public APIs

If local inference is too slow, use a free OpenAI-compatible API. Source excerpts then leave this machine.

| Provider | Base URL | Example model | Notes |
| --- | --- | --- | --- |
| Google Gemini | `https://generativelanguage.googleapis.com/v1beta/openai/` | `gemini-3.8-flash` | Free AI Studio key, tool calling |
| Groq | `https://api.groq.com/openai/v1` | `openai/gpt-oss-120b` | Free tier, tight daily request cap |
| OpenRouter | `https://openrouter.ai/api/v1` | a `:free` model that lists tool use | 50 requests/day until the account has bought credits |

In the dashboard, add a custom endpoint with that base URL, Chat Completions, and a bearer key. Then select the model ID.

Keep the OpenRouter key in a gitignored `.env` file. Copy `.env.example` and set `OPENROUTER_API_KEY`. Then check the free router:

```bash
make test-openrouter
```

That runs `scripts/test-openrouter.sh`, which posts the same Chat Completions request as:

```bash
curl https://openrouter.ai/api/v1/chat/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $OPENROUTER_API_KEY" \
  -d '{
  "model": "openrouter/free",
  "messages": [
    {
      "role": "user",
      "content": "What is the meaning of life?"
    }
  ]
}'
```

Point this lab's OpenHack workspace at OpenRouter, or switch back to local Ollama. Both endpoints stay saved:

```bash
make configure-openrouter
make scan-source

make configure-ollama
make scan-source
```

Paid keys also work: `OPENAI_API_KEY`, `ANTHROPIC_API_KEY`, or `openhack scan --openai`.

Details and hardware notes: [models.md](models.md).

## 3. Scan the example app source

```bash
make scan-source
```

Equivalent command:

```bash
export OPENHACK_HOME="$PWD/.openhack-local"
export PATH="$HOME/.local/bin:$PATH"

openhack scan ./apps/kube-portal \
  --workers 1 \
  --steps 8 \
  --json
```

Review findings:

```bash
openhack findings ./apps/kube-portal
openhack scans ./apps/kube-portal
```

Recorded output from the local Ollama run and the OpenRouter run is in [scan-output.md](scan-output.md).

Or open the dashboard:

```bash
make dashboard
# http://127.0.0.1:6969
```

A source finding is an AI review. OpenHack does not execute the proof of concept it writes. Treat confirmed items as review notes for this lab app.

`.openhackignore` keeps the scan on `apps/kube-portal` by excluding docs, scripts, and the Makefile when you scan the repository root. Scanning `./apps/kube-portal` is the intended path.

## 4. Run kube-portal without Kubernetes

```bash
make test
make run-local
curl -s http://127.0.0.1:8080/healthz
curl -s http://127.0.0.1:8080/api/tenants
```

In this mode the app returns demo tenants `team-alpha` and `team-beta`. Use this when Docker is not running.

## 5. Run kube-portal on kind

Start Docker first. Then:

```bash
make kind-up
```

That script:

1. Creates kind cluster `openhack-lab` with host port `30080`
2. Creates namespaces `kube-portal`, `team-alpha`, and `team-beta`
3. Deploys sample tenant Deployments
4. Builds `kube-portal:lab`, loads it into kind, and waits for `/healthz`

Check it:

```bash
kubectl --context kind-openhack-lab get ns
kubectl --context kind-openhack-lab -n kube-portal get deploy,svc,sa
curl -s http://127.0.0.1:30080/healthz
curl -s http://127.0.0.1:30080/api/cluster
open http://127.0.0.1:30080
```

`/api/cluster` should report `"mode":"in-cluster"` and the tenant Deployments.

The portal ServiceAccount can list namespaces, nodes, and Deployments. That is enough for the dashboard and is also visible to a cluster posture scan.

## 6. Optional: OpenHack pentest of the local app

Only do this against the lab you just started.

Requirements:

- Docker running
- kube-portal reachable at `http://127.0.0.1:30080` or `http://127.0.0.1:8080`
- A pentest-capable provider. Local Ollama works as a custom endpoint. Codex and Claude Code subscriptions do not run pentests.

Start the dashboard:

```bash
export OPENHACK_HOME="$PWD/.openhack-local"
openhack --no-open --port 6969
```

In **Pentests**:

1. Target URL: `http://127.0.0.1:30080`
2. Scope: `127.0.0.1:30080` or `127.0.0.1`
3. Confirm that you authorize testing of this local lab
4. Keep destructive tests off
5. Use a short time limit for the first run, for example 15 to 30 minutes
6. If the model is Ollama, keep the custom endpoint selected. The pentest container reaches the host as `host.docker.internal`, which is why Ollama is bound on `0.0.0.0:11434`

OpenHack maps the app, tests it from a Docker sandbox, and writes findings in the dashboard. Every request carries `X-OpenHack-Engagement`. Stop a run from the dashboard if needed.

When finished:

```bash
make kind-down
openhack dashboard stop
```

## 7. Optional: cluster posture on the same kind cluster

This lab does not replace a cluster scanner. After `make kind-up`:

```bash
cd ~/go/src/github.com/deepak-muley/k8s-cluster-posture
go run ./cmd/posture scan --context kind-openhack-lab --skip-tools
```

That report covers RBAC, service accounts, and related cluster controls. It will not review kube-portal's Go handlers. Run OpenHack for the app and `posture` for the cluster.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| `openhack: command not found` | `export PATH="$HOME/.local/bin:$PATH"` |
| Provider not ready | `openhack providers`, then `make configure-openrouter` or `make configure-ollama` |
| Ollama connection refused | `ollama serve` or `make ollama` |
| Model does not support tools | Use `qwen3:8b` or another tool-calling model, not a DeepSeek-R1 distill |
| Scan is extremely slow | 16 GB Intel CPU; keep workers at 1, or switch to a free public API |
| `make kind-up` fails on Docker | Start Docker Desktop, OrbStack, or Colima |
| Port 30080 in use | Stop the other process, or change the kind mapping and Service nodePort together |
| Pentest cannot reach Ollama | Bind Ollama to `0.0.0.0:11434` and confirm Docker can reach `host.docker.internal` |
| Pentest target unreachable | `curl http://127.0.0.1:30080/healthz` must succeed on the host |
