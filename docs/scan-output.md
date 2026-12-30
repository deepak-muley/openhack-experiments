# OpenHack scan output

This records `openhack scan` runs against `apps/kube-portal`.

## 28 December 2026: OpenRouter

The OpenRouter scan used a custom endpoint at `https://openrouter.ai/api/v1` with model `nvidia/nemotron-3.5-super-vl:free`. Local Ollama stayed saved so `make configure-ollama` can switch back.

Earlier OpenRouter attempts on the same day:

| Scan ID | Model | Result | Notes |
| --- | --- | --- | --- |
| `1798481526295-aaee6263` | `openrouter/free` | failed | Recon returned invalid structured output after 16 s |
| `1798481572217-c36fb6fd` | `z-ai/glm-5.3:free` | failed | HTTP 429, upstream free pool rate-limited |

The Nemotron scan `1798481875506-f3953412` finished as **partial**.

| Item | Value |
| --- | --- |
| Started | 2026-12-28T18:17:55.506Z |
| Finished | 2026-12-28T20:50:57.396Z |
| Elapsed | 9118 s, including two interrupt/resume cycles |
| State | `partial` |
| Phase | Review finished · some agents failed |
| Usage | 14 requests, 107111 input tokens, 102459 output tokens |
| Findings | 25 published |

Read them with:

```bash
export OPENHACK_HOME="$PWD/.openhack-local"
openhack show 1798481875506-f3953412
openhack findings ./apps/kube-portal
```

One finding was validated: stored XSS through notes rendered with `innerHTML` at `server.go:204`. OpenHack wrote a proof of concept for that finding and did not run it. The other 24 findings stayed `uncertain`. Several titles repeat the same kube-portal issues: path traversal in `/api/logs`, client-controlled tenant, stored XSS in notes, unauthenticated `/debug/config`, hardcoded operator token, open redirect on `/login?next`, plaintext HTTP, and unpinned Dockerfile base images.

Project risk 3 failed after three OpenRouter timeouts. Resume can retry that unfinished task:

```bash
openhack resume 1798481875506-f3953412 --steps 8
```

## 27 December 2026: local Ollama

This is the recorded result of running `openhack scan` against `apps/kube-portal` on 27 December 2026.

## Environment

| Item | Value |
| --- | --- |
| Machine | Intel Core i7-8569U, 16 GB RAM, CPU only |
| OpenHack | 2.1.1, installed from the `darwin-x64` release archive |
| Workspace | `.openhack-local/` |
| Endpoint | Local Ollama `http://127.0.0.1:11434/v1`, Chat Completions, no auth |
| Ollama server | 0.40.26. The desktop app on this machine was 0.5.12 and could not pull Qwen3 |
| Scan flags | `--workers 1 --steps 8 --json` |
| Target | `apps/kube-portal` |

OpenHack 2.1.1 aborts each model request after **300 seconds** and retries twice. A local CPU model has to finish every recon or review request inside that limit.

## Command

```bash
export PATH="$HOME/.local/bin:$PATH"
export OPENHACK_HOME="$PWD/.openhack-local"
export OPENHACK_TELEMETRY=0

openhack providers
openhack scan ./apps/kube-portal \
  --provider custom:a1b2c3d4-e5f6-4789-a012-3456789abcde \
  --model qwen3:8b \
  --workers 1 \
  --steps 8 \
  --json
```

`openhack providers` reported the custom endpoint ready:

```text
custom:a1b2c3d4-e5f6-4789-a012-3456789abcde ready
  Local Ollama at http://127.0.0.1:11434/v1
```

## What OpenHack inventoried

Every attempt saw the same source snapshot:

```json
{
  "files": 5,
  "bytes": 12758,
  "skipped": 5,
  "limited": false
}
```

Files read: `server.go`, `cluster.go`, `Dockerfile`, `main.go`, `server_test.go`.

Coordinator events before the first model call:

```text
coordinator: Snapshot: 5 source files · 5 excluded · 1 worker slots.
coordinator: Queued Recon.
coordinator: Built source navigation graph: 0 import edges, 0 route handlers. Preparing complete worklist.
planner-01: Started Recon.
planner-01: Recon · step 1
```

The scan never left recon. No hunter, validator, or judge pass ran. `openhack findings ./apps/kube-portal --json` returned `[]`.

## Attempts

| Scan ID | Model | Result | Elapsed | Findings |
| --- | --- | --- | --- | --- |
| `1798401385630-56f98d8a` | `qwen3:8b` | failed | 903 s | 0 |
| `1798402834012-b9c6c089` | `qwen3-nothink` | cancelled after first timeout | 343 s | 0 |
| `1798403505795-69ecc589` | `qwen3:4b` | cancelled after first timeout | 588 s | 0 |
| `1798404167521-c4c9d75c` | `qwen3-4b-nothink` | failed | 903 s | 0 |

`qwen3-nothink` and `qwen3-4b-nothink` are local Ollama models created from the pulled Qwen3 weights with thinking turned off. Short chat and tool-call probes against those models finished in tens of seconds. The OpenHack recon request still exceeded 300 seconds.

### First completed failure: `qwen3:8b`

```text
state: failed
phase: Scan needs attention
error: Local Ollama request failed after 3 attempts (timeout or connection failure). The task can be resumed. Partial findings are saved; resume retries unfinished tasks.
usage: input 0, output 0, requests 0
```

Event timeline:

```text
2026-12-27T19:56:25.984Z coordinator: Snapshot: 5 source files · 5 excluded · 1 worker slots.
2026-12-27T19:56:25.984Z coordinator: Queued Recon.
2026-12-27T19:56:25.988Z coordinator: Built source navigation graph: 0 import edges, 0 route handlers. Preparing complete worklist.
2026-12-27T19:56:26.007Z planner-01: Started Recon.
2026-12-27T19:56:26.015Z planner-01: Recon · step 1
2026-12-27T20:01:26.037Z planner-01: Provider request interrupted; retry 2/3 after 1s.
2026-12-27T20:06:27.051Z planner-01: Provider request interrupted; retry 3/3 after 2s.
2026-12-27T20:11:29.074Z planner-01: Local Ollama request failed after 3 attempts (timeout or connection failure). The task can be resumed.
2026-12-27T20:11:29.201Z coordinator: Local Ollama request failed after 3 attempts (timeout or connection failure). The task can be resumed. Partial findings are saved; resume retries unfinished tasks.
```

Ollama logged each aborted request as `POST /v1/chat/completions` with HTTP 500 after about 4m50s to 5m0s. Generation on this CPU was about 1.1 to 1.4 tokens/s for `qwen3:8b`.

### Last completed failure: `qwen3-4b-nothink`

```text
scan id: 1798404167521-c4c9d75c
started: 2026-12-27T20:42:47.526Z
finished: 2026-12-27T20:57:50.777Z
state: failed
phase: Scan needs attention
exit code: 1
```

```text
2026-12-27T20:42:47.666Z coordinator: Snapshot: 5 source files · 5 excluded · 1 worker slots.
2026-12-27T20:42:47.666Z coordinator: Queued Recon.
2026-12-27T20:42:47.672Z coordinator: Built source navigation graph: 0 import edges, 0 route handlers. Preparing complete worklist.
2026-12-27T20:42:47.686Z planner-01: Started Recon.
2026-12-27T20:42:47.724Z planner-01: Recon · step 1
2026-12-27T20:47:47.737Z planner-01: Provider request interrupted; retry 2/3 after 1s.
2026-12-27T20:52:48.745Z planner-01: Provider request interrupted; retry 3/3 after 2s.
2026-12-27T20:57:50.753Z planner-01: Local Ollama request failed after 3 attempts (timeout or connection failure). The task can be resumed.
2026-12-27T20:57:50.777Z coordinator: Local Ollama request failed after 3 attempts (timeout or connection failure). The task can be resumed. Partial findings are saved; resume retries unfinished tasks.
```

`qwen3:4b` generated about 2.7 to 3.3 tokens/s. That is faster than 8B, and still not fast enough for the recon prompt plus OpenHack's tool and JSON schema payload.

CLI after the last run:

```bash
openhack scans ./apps/kube-portal --json
openhack findings ./apps/kube-portal --json
```

Findings:

```json
[]
```

The scan process exit code was `1`, which OpenHack uses for a failed or partial scan.

## Why the scan produced no findings

This is a hardware and timeout result.

1. OpenHack recon sends a large prompt: system instructions, tool schemas, and the kube-portal source snapshot. Ollama counted about 2050 prompt tokens.
2. The model then has to emit tool calls or a JSON recon object. OpenHack allows up to 10000 completion tokens.
3. On this Intel CPU, even the smaller Qwen3 models did not finish that request in 300 seconds.
4. After three timeouts, OpenHack marked the scan failed and saved no findings.

A short local probe is not enough to prove a scan will finish. `qwen3:8b` answered a one-line chat and a one-tool call. The OpenHack recon request is much larger.

## What would produce findings on this lab

Use a provider that can finish a tool-calling request in under 300 seconds:

- A free hosted API with tool calling, such as Gemini, Groq, or OpenRouter
- A paid OpenAI or Anthropic key
- A faster local machine or GPU

Then rerun:

```bash
make configure-ollama   # only if staying on local Ollama
make scan-source
openhack findings ./apps/kube-portal
```

Resume is available for a failed scan if the source is unchanged:

```bash
openhack resume 1798404167521-c4c9d75c --steps 8
```

Resume will hit the same 300 second limit on this machine unless the model or provider changes.

## Raw files

These stay on disk and are gitignored:

- `.openhack-local/projects/*/scans/*.json`
- `reports/openhack-source-scan.json`
- `reports/openhack-source-scan.stdout`
- `reports/openhack-source-scan.stderr`

`reports/openhack-source-scan.json` was empty because the CLI writes the JSON report to stdout only after a completed scan, and `--json` was redirected there. The durable record is the scan file under `.openhack-local/` and this document.
