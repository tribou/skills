---
name: requesting-code-review
description: "Use when reviewing a local branch diff or open PR for bugs and repo-rule breaks before shipping. Not for adversarial repro hunting (use interrogate) or impact outside the diff (use blast-radius)."
disable-model-invocation: true
---

# Requesting code review

Modeled on Anthropic's code-review plugin (anthropics/claude-plugins-official `plugins/code-review`, Apache-2.0; `LICENSE` in this folder). This file is a rewrite, not the plugin's text; its "Not findings" list is adapted from the plugin's false-positive list. It runs the same way in Claude Code and opencode, and never calls a harness's built-in review command.

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it. harness-map maps every other action to your harness. Models come from **tstack-models** (requesting-code-review reviewers and requesting-code-review checker rows).

## Applicability check

Exit with `OUT_OF_DOMAIN: <reason>` before writing scratch files or starting reviewers if there is no branch diff or open PR to review, or if the user asked only about breakage outside the diff (use **blast-radius**).

## Input

- **The spec:** the issue or spec the change builds (`gh issue view N --json title,body`, or a file path).
- **The diff:** `git diff <base>...HEAD` in the worktree, written to a file. For an open PR, `gh pr diff <N>`.
- **The repo rules:** the paths of `CLAUDE.md` and `AGENTS.md` at the root and in every folder the diff touches.

Reviewers get these three and nothing else. They never see the session history, so they judge the change the way a stranger would.

## Steps

1. Write the spec, the diff and the rule file paths to files in a scratch folder.
2. Start two reviewers in parallel as fresh subagents, each with the matching prompt in `reviewer-prompts.md` in this folder:
   - **Bugs reviewer:** code that won't compile or parse, and logic that gives a wrong result. Security holes in the changed code count.
   - **Repo-rules reviewer:** clear breaks of a rule in a `CLAUDE.md` or `AGENTS.md` whose folder contains the changed file. It quotes the rule.
3. Drop any finding without a concrete failure scenario and its proof. A failure scenario is an input or state, then the wrong output or crash. Proof is one of: a failing test, a repro command and its output, a compile or type error, or the exact rule quoted with its file.
4. Start one checker per remaining finding, as a separate fresh subagent with the checker prompt in `reviewer-prompts.md`. The checker gets the spec, the diff and that one finding, and runs the proof itself. Its verdict is `CONFIRMED`, `PLAUSIBLE` or `REJECTED`.
5. Sort by verdict:
   - **Confirmed:** the caller fixes it, then re-runs the proof to show it now passes.
   - **Plausible:** an ask item, written where the **repo-conventions** profile says.
   - **Rejected:** dropped.
6. Report each finding with its verdict, failure scenario, proof, and file and line. With nothing left, say "No issues found. Checked for bugs and repo rules."

## Not findings

From the plugin's false-positive list. Reviewers and checkers drop these:

- Issues that already existed before this diff.
- Something that looks like a bug but is correct.
- Nitpicks a senior engineer wouldn't raise.
- Anything a linter or type checker catches (don't run them to check).
- General quality concerns, such as test coverage or general security hardening, unless a repo rule requires them.
- A rule break the code silences on purpose, such as a lint ignore comment.
- Style and subjective suggestions.

## Without subagents

Run each reviewer prompt yourself, one at a time, then check each finding yourself before trusting it. Say in the report that the review was not independent.
