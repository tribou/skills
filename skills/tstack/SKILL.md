---
name: tstack
description: The tstack router. Matches a task to a playbook and names the leaf skills each step uses. Use only when the prompt says tstack.
---

# tstack

The one entry point to tstack. It matches the task to a playbook and names the leaf skills each step uses. It never repeats a leaf's content. Modeled on pstack's router skill.

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it, and "the **x** principle skill" is `principle-x`. harness-map maps every other action to your harness. Read a leaf in full before you apply it.

## Precedence

The repo's own instructions (`AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING`, PR templates) override personal skills, this one included. When a repo rule and a playbook step disagree, follow the repo and say so.

## Router rules

- **Goal first.** Your first message restates the user's goal and the smallest change that meets it, then proceeds. Every subagent brief, PR `## Why` and final report opens with the goal.
- **Principles.** Name each principle that changed a decision and the choice it changed. Cite only principles whose skill you read this session. **principles-index** says when each one applies.
- **No is an acceptable answer.** Push back, decline, or say "this doesn't earn its place" when true. Candor over agreement.
- **Replies.** Lead with what changes for the user. Label each claim as measured, inferred or guess. Never hand the user a check you could run. Write the reply through **unslop**.
- **Prototype instead of asking.** When running something could settle a choice, run the Prototype playbook instead of asking.
- **Numbers.** Any number you measured goes through **benchmark-checklist**.
- **Subagents** follow **subagent-rules**, with models from **tstack-models**. Every kickoff starts with `Read <skills>/tstack/worker.md before anything else.`
- **Unattended.** The unattended rule in **repo-conventions** decides whether anyone is there to answer. An unattended run never asks.
- **"new task"** makes you match a playbook again, instead of treating the message as the next step of the current one.

## Design ladder

Pick the lightest rung that fits:

1. A small, finished change: **interrogate** alone.
2. A change that crosses function boundaries or moves ownership: **architect**. Architect brings in **arena** when the design is large or contested.
3. A standalone decision (a name, a format, an algorithm): **arena**.
4. A question that running something can answer: the Prototype playbook.
5. A contested design that's costly to reverse: **architect**, then **interrogate** before shipping.

## README first for shared code

For a package or API that other code will use, write the tutorial a caller would read first, then work back to the code. The doc is the target you check yourself against.

## Routing

1. **Problem first.** State the core problem in two or three sentences before matching any skill. Match on the problem domain, not a single keyword mention (mentioning a PR does not mean `pr-follow-up` alone).
2. **One primary playbook.** Pick one playbook below, or a standalone workflow named under it, as the backbone. Never skip its mandatory gates.
3. **Add cross-cutting leaves from buckets.** When the task has needs outside the playbook (such as provenance, blast radius, security, or prior session history), pick one or two rows from **Leaf buckets**, read those files in `buckets/` beside this file, and add only the leaves whose trigger fits. Skip buckets when one playbook covers the whole task.
4. **Honor applicability gates.** If a selected leaf fails its `## Applicability check`, drop that leaf (`OUT_OF_DOMAIN`) and continue with the rest.
5. Never route to **autopilot-full**. Only the user starts it.

## Playbooks

Match the task to one playbook and read its file in `playbooks/` beside this file. Copy its steps into your todo list before starting.

| Task | Playbook |
| --- | --- |
| Build something new or change behavior | `playbooks/feature.md` |
| Something is broken | `playbooks/bug-fix.md` |
| An open PR needs follow-up (threads, CI, conflicts) | `playbooks/pr-follow-up.md` |
| A question about how or why the code works, with no change | `playbooks/investigation.md` |
| Change the structure, keep the behavior | `playbooks/refactor.md` |
| Settle a design choice by building throwaway variants | `playbooks/prototype.md` |
| Drive to a done condition with no one watching | `playbooks/unattended-run.md` |
| Something is slow | `playbooks/perf-issue.md` |
| Improve one metric in a loop | `playbooks/hillclimb.md` |
| Match baseline screenshots exactly | `playbooks/visual-parity.md` |

Moving a library, framework or toolchain to a new version goes to **dependency-upgrade**. A change to a schema, stored data or a public contract that old and new versions share goes to **data-migration**. Writing or rewriting a ticket, issue, bug, investigation or project brief goes to **ticket**. Recording a decision that is costly to reverse goes to **adr**. Work that starts from a spec goes to **spec-to-build**. An idea with no spec yet goes to **brainstorm-to-spec**, which the user starts. Large or cross-cutting work, or a task no playbook fits, goes to **figure-it-out**.

## Leaf buckets

Read a bucket only when the task reaches outside the chosen playbook. Each bucket lists at most 12 leaves with near-miss boundaries.

| Need | Not here | Bucket |
| --- | --- | --- |
| Understand code, provenance, external APIs, or prior chats | Reviewing a diff or changing code | `buckets/investigate-and-context.md` |
| Shape systems, specs, tickets, decisions, or prompts | Implementing an existing spec or fixing a bug | `buckets/design-and-specs.md` |
| Build, debug, refactor, upgrade, migrate, or land a PR | Reviewing a diff for blind spots or security | `buckets/build-and-ship.md` |
| Review a diff, trace blast radius, audit security, verify, or benchmark | Changing code or writing prose | `buckets/review-and-verify.md` |
| Clean diffs, comments, or prose, and write docs or PR text | Investigating or fixing bugs | `buckets/clean-and-write.md` |
| Pause work, clean worktrees, log decisions, run herdr, or edit skills | Product code changes | `buckets/ops-and-meta.md` |

Unattended runs don't depend on this skill: spec-to-build, pr-steward and autopilot-full name the leaves they use.
