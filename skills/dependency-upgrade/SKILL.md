---
name: dependency-upgrade
description: Use when moving a library, framework, runtime or toolchain to a newer version, bumping outdated dependencies, or taking a major-version upgrade.
disable-model-invocation: true
---

# Dependency upgrade

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it, and "the **x** principle skill" is `principle-x`. harness-map maps every other action to your harness.

Adapted from paulrberg/agent-skills `node-deps-bumper` (MIT; `LICENSE` in this folder), keeping its rules and none of its tooling. Which bumps to apply follows softaworks/agent-toolkit `dependency-updater` (MIT). "One major version at a time" is from wshobson/agents `dependency-upgrade` (MIT).

Run the same checks before and after the bump. Every new failure is the bump's until shown otherwise, and gets fixed at its cause. Nothing gets weakened to reach green.

Read **repo-conventions** first. Its unattended rule decides whether anyone is there to answer.

## Pick the bumps

List every available update in one table: package, current (from the lockfile), target, patch, minor or major, and what in the repo uses it.

| Update | Action |
| --- | --- |
| Exact pin, or a non-semver source (git, file, workspace) | Skip. Someone pinned it on purpose. Bump it only when the user names it. |
| Patch or minor, from 1.0 up; patch in 0.x | Apply. |
| Major, or a minor in 0.x, which may break like a major | Decide all of them as one batch: one question, with the upgrade guide linked for each. A major the user named by package and version is already approved; "update everything" or "latest" approves none. Unattended default: apply none, and write the batch as one ask item. |

An exact pin allows one version only, and each ecosystem writes it differently: `1.2.3` in `package.json`, `=1.2.3` in `Cargo.toml`, `==1.2.3` in Python, `'1.2.3'` or `'= 1.2.3'` in a `Gemfile`. A plain `1.2.3` in `Cargo.toml` is a caret range, and a `require` in `go.mod` is a minimum, so neither is a pin. In Go, a `replace` to a fixed version is one.

Keep a package's published peer ranges as they are unless the user agrees to change that contract. Don't trust semver alone when release notes say a minor breaks something.

For a dry run, return the table and stop. Write nothing to a manifest or lockfile.

## Branch and PR

Unless the skill or playbook that sent you here opens the PR itself: start in a worktree on its own branch (**using-git-worktrees**), and finish with `<skills>/tstack/playbooks/opening-a-pr.md`, which runs the local review before the PR opens. Never commit to or push the default branch.

## Steps

1. **Baseline.** Before the first write to a manifest or lockfile, run the checks that would catch a regression from these bumps: the repo's required checks, then install or resolve, build, typecheck, tests and lint as the bumped packages' users need. Use frozen, non-writing installs. Record each exact command and its result.
   - A check that already fails, or can't run, is a failure already there. Confirm it reproduces, record it, keep it out of the bump, and report it in one line. Go on while the other checks still resolve the dependencies and exercise the code that uses the bumped packages.
   - Stop and report what is missing only when they don't: the install can't resolve, or no check that runs touches that code.
2. **Use the ecosystem's own tool.** When the ecosystem ships an upgrade tool or skill, use it: `npx expo install --fix` and `npx expo-doctor`, the React Native Upgrade Helper, `ng update`, official codemods. Add an upstream upgrade skill to the repo unchanged (`npx skills add <source> --skill <name>`; in tribou/skills, `scripts/npx-skills`), never as a copy inside tstack.
3. **Patch and minor bumps** go in one commit. Let the package manager regenerate the lockfile; never edit it by hand. Rerun the baseline.
4. **Each major, one version at a time.** Take 3 to 4, then 4 to 5, never 3 to 5. For each step:
   1. Read that version's upgrade guide and changelog with **research**.
   2. Run the official codemods first, then read their diff (the **build-the-lever** principle skill).
   3. Bump it and let the package manager regenerate the lockfile.
   4. Fix the breakage at its cause and keep the intended behavior. Treat every new error, type error, test failure, peer conflict and actionable warning as caused by the bump until evidence shows otherwise. Never suppress a diagnostic, add an ignore, skip a test, loosen a type or lint rule, or edit an expected value just to get green.
   5. Rerun the exact baseline commands. Pass means no failure the baseline didn't have.
   6. Commit this step alone, then push.
5. **No safe fix?** Revert that bump, regenerate the lockfile, and report the failure with its evidence and the choice between fixing and holding. Unattended default: revert and write the choice as an ask item.

## Reply

The bump table with each decision, the baseline commands with their results before and after, failures that were already there, codemods run, majors held and why, the commit for each step, and the PR.
