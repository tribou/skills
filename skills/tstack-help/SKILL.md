---
name: tstack-help
description: Answers questions about tstack, such as setup, which skill or playbook fits a task, and why a run went wrong, then hands back a prompt to send. Never starts the work. Type /tstack-help with a question.
disable-model-invocation: true
---

# tstack help

Adapted from pstack's poteto-help (MIT; `LICENSE` in this folder).

Answer the user's question about tstack, hand them a prompt they can send, and link the file the answer came from. For a help question, don't start the work. The user asked how, and a tstack run spends real tokens, so let them send the prompt.

A message that asks for work, such as "use tstack to fix this bug", is not a help question. Say so in one line and give them the prompt that starts it.

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it. Build the path as text, never with `..`. harness-map maps every other action to your harness.

This file maps questions to the files that hold the answers. Those files own the details. Read the file you route to before you quote it, and trust it when it disagrees with this map. Link the public copy: `https://github.com/tribou/skills/blob/main/skills/` followed by the skill's folder and file.

## Find out what they need

Infer the need from the message and the conversation. A named situation, such as "which skill follows a PR?", goes straight to its section. If the need is still unclear, ask one multiple-choice question with these options, then answer only the section they pick:

- Get set up
- Start a task
- Pick a skill
- Fix a run that went wrong
- Change tstack itself

Check the state that changes the answer, and mention it only when it does:

- This skill's own base directory shows how tstack was installed: a home folder (`~/.claude/skills` or `~/.agents/skills`) means `install.sh`, and a project's `.claude/skills` or `.agents/skills` means `npx skills add`, which covers that project only. Mention it when the question is about installing, updating, or using tstack in another repo.
- In a repo, `<skills>/repo-conventions/scripts/profile` printing `"onboarding": true` means the first workflow skill will ask the onboarding questions. Say so when the user is about to start one.
- No verify-\<app\> skill in the repo (look in `.claude/skills/` and the profile's `verify_location`) means agents have no scripted way to drive the app. Mention `/create-verification-skill` when the question is about proving a change works.
- opencode has no loop command. Anything that repeats on a timer needs herdr there.

## Get set up

1. Clone tribou/skills and run `./install.sh`. It links every skill into `~/.agents/skills` (opencode) and `~/.claude/skills` (Claude Code and opencode), never changes a path it didn't create, and lists what it skipped. To use the skills in one project only, run `npx skills add tribou/skills` there. To update, `git pull` in the clone (the links follow it) and rerun `./install.sh` to link any new skills; a project install updates with `npx skills update`.
2. The first workflow skill you run in a repo (spec-to-build, pr-steward, brainstorm-to-spec, autopilot-full) reads **repo-conventions**, which asks once: personal or team repo, where specs live, and whether to create a verify-\<app\> skill now, later or never. The answers go in `~/.config/tstack/repos.json`, never in the repo.
3. Start a real task with a goal and a check that can pass or fail (Start a task).

Installing changes nothing until the user types a skill. Every skill except tstack loads only when typed. The [README](https://github.com/tribou/skills/blob/main/README.md) lists the ones a user starts.

If cost is the worry, say where the tokens go: subagent reviewers, checkers and parallel owners. **tstack-models** names the model for each role; a cheaper model there cuts cost. spec-to-build splits work into owners with small contexts, which costs far less than one long session.

## Start a task

There are two ways in. Pick by whether a spec exists.

- **A task with no spec:** start the prompt with `tstack:`. The router matches it to one playbook in `tstack/playbooks/` and names the skills each step uses. Give the goal and the done check, not the steps. [`references/prompting.md`](references/prompting.md) says what to put in and leave out.
- **Work worth a spec:** `/brainstorm-to-spec` turns an idea into a GitHub issue (or a private file in a team repo) with a done check per part. Then `/spec-to-build #<issue>` builds it in a fresh session with no plan: one owner per unit, each in its own worktree, verified, cleaned and reviewed locally before its PR opens. pr-steward then follows each PR to its ready check.

Only `/autopilot-full` merges, and only you start it. spec-to-build and pr-steward stop at ready.

Mid-chat, "new task" makes tstack match a fresh playbook instead of treating the message as the next step.

For a run with no one watching, start it non-interactively (`claude -p "tstack: ..."` or `opencode run`) or say "keep going". Either makes the run unattended: it never asks and writes open questions as ask items.

## Pick a skill

The default is `tstack:` with the task, or `/spec-to-build` when a spec exists. Name a skill directly when the user wants more or less of something than the playbook gives. Read the skill before you recommend it, and give one example prompt.

| The user wants to | Skill |
|---|---|
| Do a task with no spec, with rigor | `tstack:` (the [router](https://github.com/tribou/skills/blob/main/skills/tstack/SKILL.md)) |
| Turn an idea into a spec, resumable across sittings | `/brainstorm-to-spec` |
| Write or tighten a ticket, bug, investigation or project brief that people will read | `/ticket` |
| Record why a costly-to-reverse decision was made | `/adr` |
| Build one or more specs, with no plan | `/spec-to-build` |
| Follow an open PR through conflicts, review threads and CI to ready | `/pr-steward` or `/babysit` |
| Build and merge, landing stacks bottom-up | `/autopilot-full` |
| Stop cleanly, then resume later without redoing work | `/pause-safely`, then `/session-pickup` |
| Reclaim disk from old worktrees | `/worktree-cleanup` |
| Build a feature or fix test first | `/tdd` |
| Find the root cause of a bug before fixing it | `/systematic-debugging` |
| Check the docs for the pinned version before writing framework code, or research a library question with citations | `/research` |
| Move a library, framework or toolchain to a new version | `/dependency-upgrade` |
| Restructure code and prove nothing a caller sees changed | `/safe-refactor` |
| Change a schema, stored data or a public API while old and new versions run together | `/data-migration` |
| Know how code works now, or where new code should live | `/how` |
| Know why code is shaped this way, or where a number came from | `/why` |
| Understand a change or subsystem, explained plainly | `/teach` |
| Catch up on their own recent work on a topic | `/recall` |
| Catch up on what changed in this chat since their last message | `/ketchup` |
| Check that the agent understood the goal before it starts | `/in-your-own-words` |
| Get a prompt rewritten deeper before sending it | `/sharpen` |
| Stress-test a plan or idea by being questioned | `/grilling` |
| Settle types and module shape before code that crosses a function boundary | `/architect` |
| Get several attempts at one brief, merged into the best one | `/arena` |
| Have different models review a diff and try to break it | `/interrogate` |
| Know what a small diff could break outside itself | `/blast-radius` |
| Review a diff locally before its PR, with proof for each finding | `/requesting-code-review` |
| Scan code for security holes | `/security-review` |
| Clean a diff before commit, or strip needless comments | `/deslop`, `/no-comments` |
| Clean AI tells out of prose | `/unslop` |
| Write docs, a PR description or a commit message to a standard | `/technical-writing` |
| Hear the last reply again in plain words | `/bro` |
| Give agents a scripted way to drive the app and prove behavior | `/create-verification-skill` |
| Bring a verify-\<app\> skill back in line with the app | `/maintain-verification-skill` |
| Formally verify a race, invariant or other property tests rarely reach | `/create-formal-verification-skill`, then `/maintain-formal-verification-skill` |
| Vet a performance number before reporting or acting on it | `/benchmark-checklist` |
| Run a large or cross-cutting change no playbook fits | `/figure-it-out` |
| Keep a decision log during a long run, and review it afterward | `/show-me-your-work` |
| Throw away a quick prototype to answer a design question | `/prototype` |
| See which agents, skills and models a session used | `/session-outline` |
| Control herdr tabs, panes and agents | `/herdr` |
| Find their way around tstack | `/tstack-help` |

Skills such as harness-map, repo-conventions, subagent-rules, tstack-models, principles-index, builder-check, spikes, receiving-code-review and agent-usage-audit are read by workflow skills, not typed. If a skill folder next to this one is missing from the table, read its frontmatter and route by its description.

Close calls:

- `/how` explains what the code does. `/why` explains the reasons. `/teach` runs one or both and explains the result plainly.
- `/requesting-code-review` checks the diff for bugs and repo-rule breaks before the PR. `/interrogate` has several models attack it. `/blast-radius` looks outside the diff.
- `tstack:` with a refactor runs the Refactor playbook, which decides what to reshape and uses `/safe-refactor` for the moving. Type `/safe-refactor` alone when the target shape is already settled.
- `/recall` rebuilds context across recent chats. `/ketchup` covers only this chat. `/session-pickup` resumes one specific note, chat or branch.
- `/ticket` writes one ticket from what's already in hand. `/brainstorm-to-spec` questions the user first and saves a spec that spec-to-build can build.
- `tstack:` drives one task. `/figure-it-out` designs a run when no playbook fits. `/spec-to-build` builds from a written spec.
- Claude Code's own `/code-review` and `/security-review` are built-ins, not tstack. tstack's review leaf is `/requesting-code-review`. tstack's `/security-review` shares the built-in's name, so typing it may start either one.

## Playbooks and principles

Playbooks are step lists in `tstack/playbooks/`, not skills, so they have no slash command. Describing the task after `tstack:` picks one playbook as the backbone, and adds cross-cutting leaves from `tstack/buckets/` when the task reaches outside the playbook. Playbooks are: feature, bug fix, PR follow-up, investigation, refactor, prototype, unattended run, perf issue, hillclimb and visual parity. The [router](https://github.com/tribou/skills/blob/main/skills/tstack/SKILL.md) has both tables.

tstack has no planning skill and writes no plan documents. The spec, with a done check per part, is the handoff. For a design question, the Prototype playbook or `/architect` settles it in code first.

Principles are one-rule skills (`principle-*`) that the router and workflow skills read and cite in their replies. The user rarely types one. They steer with the names instead, as in "apply prove it works. show me the real output." **principles-index** says when each applies.

## Fix a run that went wrong

| Symptom | Fix |
|---|---|
| A skill didn't load on its own | Only tstack loads from the user's words. The others load when typed, or when a workflow skill reads them by path. |
| A question got treated as the next step of the last task | Say "new task". |
| An unattended run stopped to ask a question | It shouldn't. Check that it started with `claude -p`, `opencode run`, "keep going", or a worker.md kickoff, so the unattended rule in repo-conventions applies. |
| A worker skipped cleanup or local review | spec-to-build requires both on every unit, with each cleanup pass showing the diff it checked. Point to the step in its owner kickoff, and send the unit back to its owner. |
| Parallel agents overwrote each other | Give each its own worktree. spec-to-build does this for every owner. |
| Runs cost more than expected | One long session re-reading a large context is the usual cause. Split the work into spec-to-build owners, and pick cheaper models in tstack-models. |
| A PR or comment leaked a private detail into a public repo | worker.md's public-repo rule checks visibility before publishing. Edit the text, then delete the old revision in GitHub's edit history: an edit alone keeps it. |
| Tests in a scratch run filled the disk | A repo's own Docker test suite can write gigabytes. Block Docker in sandboxes, and watch free space. |
| The reply claims success from a green build | Ask for the real command, flow or stored value. That's the prove-it-works principle. |

For a run that drifts, [`references/prompting.md`](references/prompting.md) has one-line steers.

## Change tstack itself

- `/writing-skills` writes or changes a skill. The repo's [CLAUDE.md](https://github.com/tribou/skills/blob/main/CLAUDE.md) holds the rules: verbatim import first, the loading rule, portability, provenance.
- In the tribou/skills checkout, `/verify-skills` proves a change by installing it into a throwaway home and driving Claude Code against it.
- `/reflect` after a session turns its lessons into skill edits you approve. `/automate-me` drafts a personal mode skill from your own history.
- Fix a misbehaving skill in its own PR, not inside the feature work where it went wrong.

## Reply

Lead with the answer. Give at most one example prompt in a code block, adapted from [`references/recipes.md`](references/recipes.md) when one fits, then the link to the file the answer came from. Keep it short unless the user asked for the whole map. Write it through **unslop**.
