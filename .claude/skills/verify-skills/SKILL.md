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

It runs `claude -p` in `$S/project` with `HOME=$S`, Haiku as the model (`VERIFY_MODEL` overrides it), and only the read-only tools Read, Glob and Grep (`VERIFY_TOOLS` overrides them). It prints every tool call, the reply, the tokens and the cost. A step costs about $0.01 on Haiku.

A step loads only what it may use, because each call pays for everything loaded. Your account's connected services stay out (`VERIFY_MCP=1` keeps them). The Skill tool loads only for a prompt that doesn't start with `/`, where the step may need to show which skill the model starts by itself.

Exit code 3 means the usage limit cut the step off. Exit code 1 means `claude` failed. Either way the reply proves nothing. Run the step again, after the reset time if it was the limit.

Write prompts that make the model show its work: ask it to follow the skill, change nothing, and reply with the path of each file it read. "Do no work" alone makes Haiku skip the read. The feature files in `features/` hold tested prompts and pass conditions.

## Batch

```bash
VERIFY_MODEL=opus VERIFY_CHECK=./check .claude/skills/verify-skills/scripts/batch "$S" <reps> <step>=<prompt-file>...
```

It drives each prompt `<reps>` times, 8 at once (`VERIFY_JOBS`), and prints the passes, failures, tokens and cost. `VERIFY_CHECK` is a program that gets the step name and the path of `result.txt`, exits 0 for a pass and prints the reason for a failure. One probe run goes first, and if `claude` fails on it nothing else starts. At the first usage limit it starts nothing more. Run what is missing in a new sandbox, because a batch never writes over an earlier run.

It refuses to go past 60 runs for one branch. Then stop and ask the user, with what the runs showed so far. Raise `VERIFY_BUDGET` only with their yes.

## Testing a small skill change

For a change of a few lines. The edit must not happen while a batch runs, because the sandbox links to this checkout.

1. **Write the check first.** List what must appear in a good reply, what must not, and what the skill already gets right that could break. Put it in the `VERIFY_CHECK` program, and read every failure yourself.
2. **Baseline:** 5 runs of the one request that fails, on the current text, with the model that fails. If they pass, stop: there is nothing to fix.
3. **Each wording:** 5 runs of that request only. Two failures rule a wording out. Never run the other requests to compare wordings. After three failed wordings, stop and ask.
4. **Review the wording that passed,** before the full set. One reviewer does both jobs in `skills/requesting-code-review/reviewer-prompts.md` in this repo. If its finding changes the wording, go back to step 3 and have only that finding checked again.
5. **Full set, once, on the final text:** 10 runs of the failing request, and 3 to 5 of each other request the change could affect, on every model that matters. Five runs can miss a failure that shows up once in 20.

## Evidence

Each drive saves `prompt.txt`, `transcript.jsonl` (the full stream: every tool call and result, which serves as the recording), `tool-calls.txt`, `usage.json` (tokens and cost) and `result.txt` (the reply, which serves as the screenshot). They go to `~/.local/share/tstack/evidence/verify-skills/<run-name>-<time>/<step-name>/`, outside the repo (`VERIFY_EVIDENCE_DIR` overrides the root). Launch also saves `install.log` there.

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
- **The bats suite** (`npx --yes bats tests/`) covers file layout, the loading rule and script behavior. This skill covers what only a model run shows.

## Features

`features/README.md` indexes the user-facing behaviors, one file each, with the prompt to drive and what proves it.
