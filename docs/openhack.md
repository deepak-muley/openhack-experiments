# What OpenHack is

[OpenHack](https://github.com/openhackai/OpenHack) is a local AI security scanner. Version 2 installs a single `openhack` binary. The dashboard listens on loopback, default `http://127.0.0.1:6969`. Data stays in `~/.openhack` unless `OPENHACK_HOME` is set.

## Two harnesses

**Source scan.** OpenHack maps a project, reviews it in focused passes, challenges candidate findings, and judges the evidence. It reads code. It does not execute the proof of concept it writes.

**Pentest.** OpenHack tests a running web app from a Docker sandbox, asks a separate agent to reproduce each finding, and can write and run a proof of concept. Docker is required. The sandbox may only reach hosts in the engagement scope. You must confirm authorization.

## Providers

OpenHack can use OpenAI, Anthropic, Morph, and other hosted APIs, Codex or Claude Code subscriptions for source scans, and any custom OpenAI-compatible endpoint. Custom endpoints cover Ollama, vLLM, LM Studio, Groq, Gemini's OpenAI-compatible URL, and OpenRouter.

The model must support tool calling.

## CLI used in this lab

```bash
openhack scan ./apps/kube-portal --workers 1 --steps 8
openhack findings ./apps/kube-portal
openhack providers
openhack dashboard status
```

Pentests are started from the dashboard.

## License

OpenHack v2 is AGPL-3.0. This experiments repository is MIT and only documents and drives the installed CLI.
