---
name: verify-skills
description: Verify tstack skills in tribou/skills the way a user meets them, by installing this checkout into a throwaway HOME and driving Claude Code (`claude -p`, Haiku) against it. Use to prove a skill change works before its PR. Read by path from tstack workflows; the user can also type /verify-skills.
disable-model-invocation: true
metadata:
  internal: true
---

# Verify skills

The "app" here is the skill set. A user meets it by installing it and typing a skill into Claude Code or opencode. This skill installs the current checkout into a throwaway `HOME`, drives Claude Code there with one prompt per step, and keeps each transcript as proof. Your real `~/.claude/skills` and `~/.agents/skills` are never touched.

The scripts are in `scripts/` beside this file. Run them from anywhere inside the checkout you want to verify. They need `git`, `python3` and `claude` on `PATH`, and a Claude Code login in `~/.claude/.credentials.json`.

## Launch

```bash
S=$(.claude/skills/verify-skills/scripts/launch <run-name>)
```

It makes a sandbox with `mktemp`, runs `install.sh` with `HOME` set to it, links your Claude Code login into it, turns off every plugin synced from your claude.ai account, and creates an empty git repo at `$S/project` to run in. It prints the sandbox path. Ready means the next step, doctor, passes. Every launch is its own sandbox, so two runs can go side by side.

## Doctor

```bash
.claude/skills/verify-skills/scripts/doctor "$S"
```

Read-only. It checks that the sandbox came from launch, `claude` is on `PATH`, the login link resolves, the sandbox's only setting turns synced plugins off, and every folder in this checkout's `skills/` is linked into both `$S/.claude/skills` and `$S/.agents/skills`. Run it first whenever a drive looks wrong.

## Drive

```bash
.claude/skills/verify-skills/scripts/drive "$S" <step-name> "<prompt>"
```

It runs `claude -p` in `$S/project` with `HOME=$S`, Haiku as the model (`VERIFY_MODEL` overrides it), and only the read-only tools Read, Glob and Grep allowed (`VERIFY_TOOLS` overrides them). It prints every tool call, the reply and the cost. A step costs about $0.01 on Haiku.

Write prompts that make the model show its work: ask it to follow the skill, change nothing, and reply with the path of each file it read. "Do no work" alone makes Haiku skip the read. The feature files in `features/` hold tested prompts and pass conditions.

## Evidence

Each drive saves `prompt.txt`, `transcript.jsonl` (the full stream: every tool call and result, which serves as the recording), `tool-calls.txt` and `result.txt` (the reply, which serves as the screenshot). They go to `~/.local/share/tstack/evidence/verify-skills/<run-name>-<time>/<step-name>/`, outside the repo (`VERIFY_EVIDENCE_DIR` overrides the root). Launch also saves `install.log` there.

Proof standards:

- Judge a step by `tool-calls.txt`, not by the reply. A reply can name a file the model never opened.
- Paths in the proof must sit under `$S`. A path under your real home means the step read the real install, so it proves nothing about this checkout.
- tribou/skills is public. Quote reply text and tool calls in a PR only after checking them for private details; transcripts can hold local paths, so link to them as "kept local".

## Cleanup

```bash
.claude/skills/verify-skills/scripts/cleanup "$S"
```

It removes the sandbox, including the login link (never the file it points to). It refuses any folder launch didn't make. The evidence folder stays.

## Other surfaces

- **opencode:** install the same way and drive with `HOME=$S opencode run "<prompt>"`, which needs an opencode login inside the sandbox. Not covered on this machine yet; issue #1 has manual steps.
- **`npx skills add tribou/skills`:** covered by `tests/npx_skills.bats`.
- **The bats suite** (`npx --yes bats tests/`) covers file layout, the frontmatter half of the loading rule (not the leaf line) and script behavior. This skill covers what only a model run shows.

## Features

`features/README.md` indexes the user-facing behaviors, one file each, with the prompt to drive and what proves it.
