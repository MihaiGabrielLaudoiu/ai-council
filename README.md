# ai-council

English | [Español](README.es.md)

![Bash](https://img.shields.io/badge/Bash-5.x-4EAA25)
![Status](https://img.shields.io/badge/status-personal%20tool-lightgrey)
![License](https://img.shields.io/badge/license-AGPL--3.0-blue)

**ai-council** sends the same question to several models and bots at once and saves every answer side by side, so you can compare them. It is one Bash script and no framework.

## Why

No single model is right for every question, and reading five answers to the same prompt is the fastest way to see where they agree, where they disagree, and which one is hallucinating. ai-council makes that a single command, and it keeps each run on disk (`out/<timestamp>/<engine>.md`) so comparisons can be revisited later.

## Architecture

```mermaid
flowchart LR
    U[ask.sh 'question'] --> P{engine selection}
    P -->|local| L1[copilot CLI]
    P -->|local| L2[amp CLI]
    P -->|local| L3[opencode CLI]
    P -->|local| L4[Ollama HTTP API]
    P -->|remote| R[ssh + AI_HELPER on your server]
    R --> R1[cloud APIs]
    R --> R2[self-hosted bots]
    L1 & L2 & L3 & L4 --> O[out/timestamp/engine.md]
    R1 & R2 --> O
    O --> S[summary printed to terminal]
```

- Each engine runs in the background (`&`) with a 600 s timeout, so the slowest model sets the total time, not the sum.
- Remote engines are called with the question base64-encoded over SSH, so quotes and newlines survive the shell.
- A missing local tool or model is a `SKIP:` line in its output file, not a failure of the whole run.

## Usage

```sh
./ask.sh -l                                          # list engines
./ask.sh "What is the best approach for X?"          # all engines
./ask.sh -e engine-a,engine-b "question"             # selected engines only
```

Remote engines need two environment variables (no defaults for secrets, and nothing is stored in the repo):

```sh
export AI_SERVER=user@your-server        # SSH target
export AI_HELPER=ai_panel_ask.sh         # dispatcher script on that server
```

The dispatcher on the server receives `<engine> <base64-prompt>` and returns the answer on stdout. Writing that helper is up to you: it is where your API keys live.

## Example output

Real output of `./ask.sh -l` in this repo:

```text
LOCAL (solo si estan aqui)
copilot
amp
opencode
ollama-qwen
REMOTO (server)
deepseek-flash
deepseek-pro
gemini-flash
groq-oss120b
openrouter-nemotron
openrouter-ling
hermes-sysadmin
hermes-secretary
hermes-finance
openhands
```

## Engines

| Engine | Where | Model / role |
|---|---|---|
| `copilot` | local CLI | GitHub Copilot CLI |
| `amp` | local CLI | Amp |
| `opencode` | local CLI | a free model served by opencode |
| `ollama-qwen` | local Ollama | Qwen2.5-32B-Instruct (abliterated, GGUF Q4_K_M) |
| `deepseek-flash`, `deepseek-pro` | remote | DeepSeek API models |
| `gemini-flash` | remote | Gemini Flash |
| `groq-oss120b` | remote | gpt-oss-120b on Groq |
| `openrouter-nemotron`, `openrouter-ling` | remote | free OpenRouter models |
| `hermes-*` | remote | persona bots on the server (sysadmin, secretary, finance) |
| `openhands` | remote | OpenHands agent (needs its container running) |

Engines whose tool is not installed are reported as `SKIP` and do not block the others.

## Configuration decisions

- **No secrets in the repo.** API keys stay on the server, behind the remote dispatcher.
- **One file per engine per run** keeps the raw answer intact; the terminal summary strips ANSI codes only.
- **Plain Bash.** No package manager, no runtime, runs on any box with `ssh`, `curl`, `base64` and `timeout`.
- **Bounded time.** Every engine has a 600 s cap so a stuck model cannot hold the run.

## What is not included

- Research briefs, planning docs, inventories and quota notes from my own workspace.
- The output folder (`out/`): it contains answers to my real questions.
- The server-side dispatcher and its API keys.

## License

[AGPL-3.0](LICENSE).
