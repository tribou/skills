# Replay evals

`evals/replay` rebuilds a past change with tstack under each chosen model and harness, has a separate agent grade every build blind, and writes a report of grade, time, tokens and cost per model and harness. The results inform `skills/tstack-models/SKILL.md`.

```bash
evals/replay run evals/cases/dotfiles-226
```

It needs `git`, `python3`, `claude` with a Claude Code login, `opencode` for opencode runs, and `gh` with a login for a case on GitHub.

## Budget

A replay can spend a lot. On the first case, a 600-line change, each build used 1 to 5 million tokens, most of them cache reads, and grading with Opus cost about $1 to write the criteria and probes, then about $0.50 per build. Before it builds, the runner prints the most the builds can use: the number of builds times the case's `max_tokens`. It waits for a yes, or `--yes`, when there is no cap or the total passes `--confirm-over` (20 million by default). Try a new case on one cheap model first, then set `max_tokens` from what that build used.

## A case

A case is a folder with `case.json` and the ticket text:

```json
{
  "repo": "tribou/dotfiles",
  "issue": 226,
  "base": "<the commit just before the change was built>",
  "ticket": "ticket.md",
  "shipped": {"pr": 228, "commit": "<the commit that holds the shipped change>"},
  "check": "just test-unit",
  "runs": ["claude:opus", "claude:sonnet", "opencode:opencode/big-pickle"]
}
```

- `repo` is a GitHub `owner/name`, public or private, or an absolute path to a local repo.
- `ticket` is a file in the case folder. The builder gets its text, never the live issue.
- `shipped.commit` is diffed against `base` to give the grader what shipped. `issue` and `shipped.pr` are only for people.
- `check` runs in the repo after each build, and once on `base` so the grader can tell old failures from new ones.
- `runs` lists `HARNESS:MODEL` pairs, with `claude` or `opencode` as the harness. `--run` on the command line replaces the list.
- `max_tokens` is optional: the most tokens one build may use, counting input, cache and output. The runner counts them from the build's live output and stops a build that passes the cap; the report says so. `--max-tokens` on the command line replaces it. Grading is not capped.
- `ports` is optional: TCP ports the repo's own tests connect to, such as a test server on a fixed port. Confinement allows only ports 80 and 443, and Landlock goes by port, not address, so each other port is opened for the build, the check and the probes by name.
- `criteria` is optional: criteria the case adds to the written ones, each with its own probe (see Grading).
- `grader` is optional: a `HARNESS:MODEL` pair for the criteria writer and the grader, such as a model from another family than the builders. It defaults to `claude:opus`, and `--grader` on the command line replaces it.

A case from a private repo stays out of this repo. Keep it under `~/.config/tstack/evals/cases/` and pass its path.

## What a build gets

Each run gets its own throwaway `HOME` from verify-skills' `launch`, with this checkout's skills installed, and a fresh copy of the repo at `base`:

- The copy holds no commit after `base` and has no remote.
- The harness starts with a short list of host variables (`PATH`, `TERM`, `LANG`, `USER`), so no GitHub token, SSH agent or herdr session reaches it. `--pass-env NAME` adds one, such as a provider key for opencode.
- A build and the case's `check` can use the host's Docker. Confinement blocks the Docker socket, so the runner puts a gate on a local port in front of it and points `DOCKER_HOST` there. The gate serves only your own user. It labels every container, volume and network the build creates, removes them when the build or check ends, and hands any root-owned files a container left in the sandbox back to your user so the sandbox can be deleted; `run.json` lists what it removed. Images the build pulled or built with BuildKit carry no label and parallel builds can share them, so they are removed once every build and check has finished, and only while the name still points at an image made during the replay; `docker.json` lists them. Each build gets its own `COMPOSE_PROJECT_NAME`, so parallel builds don't share Compose containers. Your own containers and images are never removed. Two limits: BuildKit's layer cache stays, and Docker runs as root, so a build that uses it can reach the rest of the machine through a container, past confinement. The transcript scan below still checks for that. Docker is off when the host has no Docker socket.
- Claude Code runs `claude -p` with permission prompts off and WebFetch and WebSearch turned off. It uses your Claude Code login. `--strict-mcp-config` with no `--mcp-config` loads no MCP server from any config file, the case repo's `.mcp.json` included. In a throwaway `HOME` it also drops the skills your Claude account syncs, which cut about 3,400 tokens from the first call.
- opencode runs `opencode run --standalone` with webfetch and websearch denied. Without `--pass-env`, only models that need no key are reachable, such as `opencode/big-pickle`. opencode loads no MCP server from your setup, since it reads its config from the throwaway `HOME`, which has none, and the runner passes no `OPENCODE_CONFIG` variable. A case repo's own `opencode.json` or `.opencode/` folder can still add one.
- `--opencode-login NAME` lends your own opencode sign-in, such as `openai` for a ChatGPT login, to every opencode run whose model starts with `NAME/`, the builder and an opencode grader alike. Quit opencode and stop its background server with `opencode service stop` before the replay, and keep opencode closed until it ends. OpenAI replaces the refresh token on every refresh, so when two copies of one login both refresh, the second finds its token used up and is signed out. For that reason the runner refuses to lend while any opencode runs with your own `HOME`, and runs that share a login take turns, across replays too. Before each run, it reads the login from a copy of opencode's database, never by starting opencode, and copies it into the run's throwaway `HOME`. After the run, even on a timeout, Ctrl-C, `kill` or a closed terminal, it saves a token the run refreshed back to your opencode, unless your login changed meanwhile. It then deletes the login from the run's session database, replaces the tokens with `[redacted]` in every file the replay keeps, and drops any database that still holds one. SIGTERM and SIGHUP stop a replay the same way Ctrl-C does: each running build gets SIGTERM and 10 seconds to finish a refresh before it is killed, then the login is taken back and the replay exits. A timed-out run is stopped the same way. A replay started with `nohup` still ignores the hangup. The runner refuses a login opencode has marked expired or revoked, and says to sign in again. One risk remains: if you start opencode during a run, or a run is killed in the middle of a refresh, the login can still be spent, and you sign in again. A build can read its own lent login, so lend only an account you would let it use.
- The prompt is `/tstack` followed by the ticket and a note that the run is offline, must not push or open a pull request, and must not look for the repo or the change anywhere else.

Every harness run, the builder, the criteria writer and the grader alike, goes through `evals/confine`, which uses Linux Landlock (no root needed). So does each case's `check`, since it runs the build's code. It can read, write and run files only in its sandbox, in `/dev`, and in paths given with `--allow`. It can read and run, but not change, this checkout, the toolchain (`~/.local/share/mise`, `~/.local/share/claude` and every folder on `PATH`) and the system folders (`/usr`, `/etc`, `/proc` and the like). The rest of your home folder, the repo cache, earlier results and other runs' sandboxes are out of reach. It also cannot open a Unix socket, and it can connect over TCP only to ports 80 and 443, so it cannot ask an unconfined service to read for it, such as the systemd user manager or a local agent server. The Docker gate above is the one way out it is given. opencode needs its own server, so each opencode build starts `opencode serve` on a free port with a one-time password, and only that port is added. This matters: before confinement, one free model searched `/home` for a file from the ticket, found a checkout of the shipped change, and copied it. Confinement needs x86_64 Linux with Landlock 4 (Linux 6.7 or later). Elsewhere, runs go unconfined and `run.json` says `"confined": false`.

As a second check, the runner scans each build's transcript and session files for paths under your home folder outside those allowed, and for other runs' sandboxes. A hit voids the run's grade, and the report lists the paths. Neither check stops a build from fetching the live issue over the network.

All runs of a case build side by side. Each build has a two-hour limit (`--timeout`). A sandbox the runner can't remove is named in its output and left for you to delete.

## Grading

A build's grade compares it with the change that shipped, on whether it works and on engineering quality.

1. **Criteria and probes.** A criteria writer gets the ticket, the repo at `base` and the repo with the shipped change. It writes `criteria.json`, one criterion per thing the ticket asks for, each weighed `required` or `nice`. For each criterion about behavior, it writes a probe in `probes/`: a bash script that runs the behavior the way the ticket names it and exits 0 when it works, 1 when it doesn't, or 77 when it can't tell. Only a criterion about files nothing runs, such as CI config or docs, goes without one. A probe checks exit status and the effects the ticket states, never output wording or the arguments a build passes to other programs, so a build that meets the ticket another valid way still passes. It tests its probes with `evals/replay probe TREE SCRIPT` until each passes on the shipped change and, for something the ticket adds or fixes, fails on `base`. `--criteria FILE` reuses a `criteria.json` and the `probes/` folder beside it instead.
2. **Runs.** Each probe runs on `base`, on the shipped change and on each build, in a fresh copy of the tree with an empty `HOME`, confined like a build but without Docker. A probe that does not pass on the shipped change is dropped, and the report says so. On a build, a pass meets the criterion, a failure or a 5-minute timeout misses it, and 77 leaves it unverified.
3. **Tests.** The runner lists the tests in `base`, in the build and in the shipped change. A test the build removed, that the shipped change kept and that no new test resembles in body, is flagged in the report. The built-in criterion `T` is missed when the check fails where `base` passed, partial when a test was removed or weakened, and met otherwise.
4. **Judging.** Each build gets its own grader session, which never sees the model or harness, nor the other builds. Its folder holds the ticket, the criteria, `shipped.patch`, the build's `diff.patch` and `check.txt`, the check on `base`, `facts.json` with the probe results, removed tests and change sizes, and the repo at `base` to compare patterns. It gives each criterion without a probe a verdict: met, partial, missed or unverified. It names any existing test the build weakened. It compares the build with the shipped change on edge cases, test quality, size and simplicity, readability, scope, and fit with the repo's patterns, rating each better, same, worse or unverified, with evidence from both patches.
5. **Score.** A criterion is worth 3 points when required and 1 when nice, met counts whole and partial half. Quality is the share of dimensions rated better or same. The grade is 70% criteria and 30% quality. A missed required criterion holds the grade at 69% or below, so a build that meets every requirement outranks one that misses any. Unverified items count neither way and are listed. A build with no required criterion confirmed gets no grade.

`evals/replay grade <results> --new-criteria` writes new criteria and probes for a finished replay before grading it. A case can add its own criteria in `case.json` as `"criteria": [{"id": "K1", "criterion": "...", "weight": "required", "probe": "k1.sh"}]`, with the probe beside `case.json`.

Grading the five builds of the first case twice with the same criteria and probes gave grades within 5 points of each other. The probe verdicts matched every time; the gaps came from the grader rating one quality dimension differently, and each such change moves a grade 5 points. A new criteria writer run can weigh and probe differently, so write the criteria once per case and reuse them with `--criteria`, or by copying `criteria.json` and `probes/` into a results folder before `grade`.

The diff is the builder's change wherever it left it: the largest difference from `base` in any worktree, committed or not, or on any branch. The check runs on `base` plus that diff in a fresh copy.

Both agents use the case's `grader` (Claude Code Opus unless the case or `--grader` names another). The criteria writer can run shell commands inside its sandbox; the grader cannot. Neither can reach the web. If the grader reads a path outside its throwaway `HOME`, the report names it.

## Results

Results go to `~/.local/share/tstack/evals/<case>/<time>/` (`TSTACK_EVALS_DIR` moves them): `report.md`, then per run `run.json`, `prompt.txt`, `transcript.jsonl`, the harness's session files, `diff.patch` and `check.txt`, and `grading/` with the grades and, per build, the grader's transcript, `facts.json` and `grade.json`. They stay local, because this repo is public.

The report's `calls` column counts a build's model calls, and `peak context` is the largest single call: its input, cache read and cache write tokens. It shows how close a build came to the model's context window, which the token total hides. Claude Code reports each call in its transcript, and opencode in its session database. Where a harness reports no single call, the report shows `n/a`. `run.json` holds both as `model_calls` and `peak_context`, and the report's opening lines give the grader's.

- `evals/replay grade <results>` grades a finished replay again.
- `evals/replay report <results>...` prints one table across replays.

To compare a ticket with a rewrite of it, make a second case folder with the rewritten ticket, run it with `--criteria` set to the first replay's `criteria.json`, then pass both results folders to `report`.
