# Prompts worth copying

Swap in the real paths, skills, and done checks. Informal wording works.

## Understand

- `tstack: read <thread>. restate the underlying issue in your own words, in plain english.`
- `/in-your-own-words <long or messy ask>`
- `/sharpen <the prompt you're about to send>`
- `tstack: investigate why <symptom>. give me what we know, what data you used, and your best hypotheses. don't change any code yet.`
- `use /how to understand <subsystem>. then use /why to find out why it broke recently.`
- `/recall my work on <topic> from last week, then read <issue>.`
- `/teach me why you implemented it this way and not <other way>. what did you trade off?`
- `/session-pickup <branch or note>. find what's done and continue. don't redo finished work.`

## Build

- Bug: `tstack: <symptom>. repro first, then fix and verify.`
- Bug in an app: `tstack: repro this with /verify-<app>. if it repros on main, fix it and show me a video as proof.`
- Bug with a cheap test: `tstack: repro <bug> first. if there's a cheap test path, /tdd it. then fix and rerun.`
- Feature: `tstack: add <behavior>. <current output> stays byte-identical. verify both.`
- Refactor: `tstack: move <code> into one module, zero behavior change. record the current output first and prove it's unchanged after.`
- Perf: `tstack: <operation> takes <time> on <fixture>. trace it, fix the measured cause, show me before and after.`

## Design and spec

- `tstack: prototype a few options for <feature>. take screenshots or videos for me to compare.`
- `tstack: we need <feature>. /architect it first, and answer open questions with prototypes. let me review before proceeding.`
- `tstack: write a tutorial for how i would use <new package> first. then /teach me why it beats the current one.`
- `ask /arena for a second opinion on this thread and our approach.`
- `/grilling <the plan or idea>` asks you the decisions where a wrong guess would be costly, and lists the calls it made for the rest. Add `grill me on everything` to be asked all of them.
- `/brainstorm-to-spec <idea>` writes the spec as a GitHub issue, saved after every answer.

## Build from a spec, review and ship

- `/spec-to-build #<issue> #<issue>` builds each spec with no plan and opens a PR per unit after local review.
- `/interrogate the whole branch, but skeptically. don't change anything yet. no nitpicks unless it's a real bug or regression.`
- `/requesting-code-review` reviews the current diff before the PR opens, with proof for each finding.
- `/create-formal-verification-skill prove <property> holds in <module>, even when <steps> interleave or retry.` After merges or refactors in that code: `/maintain-formal-verification-skill`.
- `/babysit <pr>` drives the PR to its ready check. For status only: `/pr-steward check <pr>`.
- `/autopilot-full #<issue> #<issue>` builds and merges, landing stacks bottom-up.

## Away and back

- `tstack: keep going. <goal> in a fresh worktree off <base>. done means <checks>. keep a decision log. don't ask me before committing. if you're truly stuck after a few hours, stop and write up why.`
- `/show-me-your-work catch me up on what you did last night.` Read its Attention section first.
- `/ketchup` catches you up on this chat since your last message and lists every call that waits on you.
- `/pause-safely` before you stop a run, so `/session-pickup` can resume it.
- `/reflect capture what we learned so the next run doesn't repeat it.` Approve only edits that change a future decision.
- `/bro` restates the last reply in plain words.
