---
name: create-verification-skill
description: "Generate a verify-<app> skill that drives your app the way a user does and captures screenshots and recordings, for any language, framework, or platform. Runs only from repo-conventions onboarding or when the user types /create-verification-skill."
disable-model-invocation: true
---

# Create a verification skill

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it, and "the **x** principle skill" is `principle-x`. harness-map maps every other action to your harness.

Every serious project needs a scripted way to drive the real app and prove behavior: launch it, exercise a feature the way a user would, and capture evidence. This skill generates that as a `verify-<app>` skill tailored to the repo. You write the generator's output for the next agent, not for a human: it will be read cold, mid-task, by an agent that has never seen the app.

## When this runs

Verification is central to quality, so it changes only with the user in the loop. This skill runs only when the user types it, or as its own step right after **repo-conventions** onboarding when the user chose "now". No other skill starts it, and a product PR never edits `verify-<app>`.

## Where the skill goes

Read the profile from **repo-conventions** and write to its `verify_location`:

- `committed`: `.claude/skills/verify-<app>/`, committed on its own branch and PR. Both harnesses read `.claude/skills`.
- `untracked`: `.claude/skills/verify-<app>/`, with the path added to `.git/info/exclude`, which every worktree of the repo shares.
- `per-user` (the team default): `~/.local/share/tstack/verify/<key>/verify-<app>/`, with `<key>` the profile key with `/` turned into `_`. Link it into the checkout as `.claude/skills/verify-<app>` and add that path to `.git/info/exclude`. A new worktree gets the same link when it is created.

## 1. Interview the repo, not the user

Answer these from the codebase and only ask the user what you cannot observe:

- **Surface:** what does a user actually touch? A web UI, a CLI/TUI, a desktop app, an API, a mobile app, a library? A repo can have several; pick the primary one and note the rest.
- **Run:** how does the app start locally? Prefer the repo's own documented dev command (package scripts, Makefile, README quickstart). Note ports, env vars, seed data, auth.
- **Drive:** how can an agent interact with it programmatically? Existing drivers first: Playwright or Cypress specs, expect scripts, PTY helpers, curl-able endpoints, a debug port. Only then pick a generic driver. Every driver is a command-line tool, so the skill works the same in Claude Code and opencode:
  - Web and Electron: Playwright, run as a script with `npx playwright` or `node`.
  - Mobile: a Maestro-style flow runner (`maestro test <flow>.yaml`), with `xcrun simctl` or `adb` for device control.
  - CLI and TUI: tmux, one session per drive, driven with `send-keys` and read with `capture-pane`.
  - API and services: curl.
- **Observe:** what evidence can be captured? Screenshots and recordings first, then terminal transcripts, response bodies, logs, exit codes, DB state.
- **Isolate:** can two instances run side by side (ports, data dirs, profiles)? If not, say so in the generated skill: refusing to double-drive a shared instance beats corrupting the user's session.

If the checkout doesn't build or start as-is, fix that first (or report it precisely) before generating; a skill written against a broken base teaches wrong steps. When an irrelevant missing asset blocks startup (a static dir the API never serves, a sample config), the generated skill may create it, clearly marked as verification scaffolding, and remove it in cleanup.

## 2. Generate the skill

Write `verify-<app>/SKILL.md` at the location above with YAML frontmatter (`name: verify-<app>`, a `description` that names the app, the surface, and when to reach for it, and `disable-model-invocation: true`, because workflow skills read it by path) and these sections, each grounded in what the interview actually found (no placeholders left):

- **Launch:** the exact command that starts the app for verification, and how to tell it's ready (a log line, a prompt). Launch must reach a usable state from an empty data dir, including any migrations and seed data. Ready means usable, not just that a process answers. A database health check can pass while its init scripts are still running. Include teardown. For a short-lived CLI or TUI there is no server to keep alive: launch means build the binary (or install deps) once, then start each drive in its own isolated PTY or tmux session.
- **Doctor:** one read-only check that answers "is this instance worth driving?": process up, right version or build, port owned by us, auth valid. An agent runs this first whenever anything looks off.
- **Drive:** the driver recipe with real selectors and commands from this repo, not examples. Prefer stable handles (ARIA labels, data attributes, prompt strings, route paths) over coordinates and tab order.
- **Evidence:** what to capture for a proof and where it goes. Every proof has a screenshot and a recording of the drive:
  - Web: a Playwright screenshot, plus a video from a context created with `recordVideo: { dir }` (or a trace with `tracing.start({ screenshots: true, snapshots: true })`).
  - Mobile: `xcrun simctl io booted screenshot` and `xcrun simctl io booted recordVideo`, or `adb exec-out screencap -p` and `adb shell screenrecord`, or Maestro's `takeScreenshot` and `maestro record`.
  - CLI and TUI: `tmux capture-pane -p -e` as the screenshot, and a recording of the whole session with `asciinema rec` or `tmux pipe-pane -o 'cat >> <file>'`.
  - API: the full `curl -sS -D - -o <body>` transcript of each request and response stands in for both.

  State the proof standards: exercise the real user path, not internal setters or test-only endpoints; capture the action and the resulting state, not just the final screen; verify side effects (files written, rows inserted, messages sent) alongside what's visible; mocks only where a production boundary already isolates the external system. When the safe path is a dry-run or test mode, verify what it actually skips by observing (files, network, git refs) rather than trusting its name: some dry-runs still touch the network or open a browser.
- **Cleanup:** how to tear down instances the run created. Never kill by process name; kill what you started. Cleanup removes instances and scratch state, never the evidence: proof artifacts survive the teardown, in a location the skill names.
- **Helpers:** any script the skill ships is executable and its invocation is shown in the skill body. A helper the reader has to reverse-engineer is not a helper.

## 3. Seed the feature map

Create `verify-<app>/features/README.md` plus one file per user-facing feature you can identify (aim for the top 3-5 to start, from routes, commands, menus, or docs). Follow the shape in [`references/feature-map-example/`](references/feature-map-example/), with a README index and one file per feature. Each file answers, from the user's point of view: what the feature is, how to reach it, how to drive it with the driver, and what observable end state proves it works. The four H2s are `Sub-features`, `How to get to it (user POV)`, `Driving it with <driver>`, and `Gotchas`. If the seed data lacks a precondition that a journey needs, the journey reports a failure and the reason goes in that feature's `Gotchas`. Never weaken the journey to make it pass. The map is the repo's maintained verification source; a proof that drives one convenient entry point is incomplete when the map lists others.

## 4. Prove the generated skill before handing it over

Run its own instructions end to end once: launch, doctor, drive ONE mapped feature (one is enough; the map exists so later runs can cover the rest), capture a screenshot and a recording, clean up. After cleanup, confirm both still exist at the named location. A cleanup that eats the proof fails this step. Fix what fails, and run the generated cleanup after every failed iteration too, so broken attempts don't strand processes and ports. A generated skill that was never executed is a draft, not a deliverable. If you proved it in a stand-in for the real target (a container in place of a fresh VM, a local stack in place of a remote one), list every setup step the stand-in did that the target will not. Those steps stay unverified until a run on the real target covers them.

## 5. Offer the maintenance loop

Point the user at the **maintain-verification-skill** skill, which they type as `/maintain-verification-skill`, for keeping the map honest as the app changes. Suggest a cadence only if they ask.
