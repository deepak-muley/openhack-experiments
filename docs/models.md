# Models for OpenHack

OpenHack source scans and pentests need a chat model that can call tools. The model ID is passed through to the provider. Local servers such as Ollama, vLLM, and LM Studio work as custom OpenAI-compatible endpoints.

## This machine

Detected while writing this lab:

- CPU: Intel Core i7-8569U
- Memory: 16 GB
- GPU: none dedicated
- Ollama client: 0.5.12, not running until started

On this hardware, run a model that fits in RAM with the OS, Docker, and kind:

| Model | Pull | Why |
| --- | --- | --- |
| **qwen3:8b** | `ollama pull qwen3:8b` | Default for this lab. About 5.2 GB download, native Ollama tool calling, fits 16 GB. |
| qwen3:4b | `ollama pull qwen3:4b` | Smaller fallback if 8B swaps. Weaker review quality. |
| qwen2.5-coder:7b | `ollama pull qwen2.5-coder:7b` | Code-oriented fallback if Qwen3 is unavailable. |

Do not start with `gemma4:26b`, `qwen3.6:27b`, or `qwen3:30b` on 16 GB. Those weights plus context will swap and a scan can stall.

Keep OpenHack `workers` at 1 for local CPU inference.

On 27 December 2026 this Mac could chat with `qwen3:8b` and `qwen3:4b`, but it could not finish an OpenHack recon request inside the scanner's 300 second timeout. See [scan-output.md](scan-output.md). Qwen3 also needed Ollama 0.40.26; the older 0.5.12 desktop app refused the pull.

## Larger local machines

If the machine has 32 GB or more, or a GPU with enough memory:

| Model | Role |
| --- | --- |
| `gemma4:26b` | Stronger local security review and pentest candidate when it fits. Needs a current Ollama. |
| `qwen3.6:27b` | Strong coding and tool-calling model. Some security benchmarks report refusals on payload tasks. |
| `qwen3:14b` | Middle ground on 24 GB. |

Pin the exact Ollama tag you tested. A later tag can change tool-calling behavior.

Upgrade Ollama before pulling Gemma 4 or other new families. Client 0.5.12 is old.

## Free public models

These are free within each provider's rate limits. They are not local. OpenHack will send source excerpts or pentest traffic summaries to that provider.

| Provider | How to connect in OpenHack | Free-tier notes |
| --- | --- | --- |
| Google Gemini | Custom endpoint, Gemini OpenAI-compatible URL, AI Studio key | Best free quality for tool calling if the quota is enough for a scan |
| Groq | Custom endpoint or a Groq key in Settings | Fast, low daily request cap |
| OpenRouter | `make configure-openrouter` after putting the key in `.env` | Default scan model `nvidia/nemotron-3.5-super-vl:free`. Switch back with `make configure-ollama` |
| Cerebras | Settings | Evaluation tier; check whether a card is required |

A full OpenHack scan makes many tool rounds. Free daily caps can stop a scan partway. Resume after the quota resets, or use local Ollama.

## What "free" means here

- **Ollama locally:** no per-token bill. You pay in time, RAM, and electricity. Source stays on the machine.
- **Public free tiers:** no per-token bill until the quota ends. Prompts leave the machine and follow that provider's retention terms.
- **Paid APIs:** OpenAI, Anthropic, and the other OpenHack providers. Scans stop at the spend limit, $50 by default.

OpenHack does not include a hosted free model of its own. You connect a provider.

## Dashboard and CLI setup for Ollama

Dashboard:

1. Settings → Provider → add custom endpoint
2. Name: `Local Ollama`
3. Base URL: `http://127.0.0.1:11434/v1`
4. API: Chat Completions
5. Auth: none
6. Model: `qwen3:8b`

CLI workspace used by this lab:

```bash
make ollama
make configure-ollama
```

To use OpenRouter, then switch back:

```bash
make configure-openrouter
make configure-ollama
```

Pentest containers cannot use `127.0.0.1` for the model. OpenHack rewrites a localhost model URL to `host.docker.internal`. Start Ollama with:

```bash
OLLAMA_HOST=0.0.0.0:11434 ollama serve
```

Use that bind only on a trusted local machine.
