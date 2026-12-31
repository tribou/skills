---
name: worktree-cleanup
description: Reclaim disk from git worktrees. Audits every worktree from git worktree list, prunes the clean, merged ones nothing is using, and holds back uncommitted work and worktrees in use. Linux and macOS. Type /worktree-cleanup.
disable-model-invocation: true
---

# Worktree cleanup

Adapted from pstack's worktree cleanup playbook and its `worktree-audit.sh` (MIT; `LICENSE` in this folder). This is the one skill that deletes local state with no code review to catch a slip, so the gates below are the review.

## Steps

1. **Snapshot.** Record free space with `df -h /` (or the repo's disk).
2. **Audit.** Run `scripts/worktree-audit.sh [-b <pr-base-ref>] [repo-path]` from this folder. It reads paths from `git worktree list`, never typed by hand, and prints one row per worktree: size, age, merged into the base, uncommitted work, remote state, PR state, whether a process runs in it, the last Claude Code or opencode v2 session that worked in it, and a suggested bucket. Pass `-b origin/<branch>` when PRs target a branch other than the remote's default.
3. **Treat the bucket as advice.** Check every candidate:
   - `hold-wip`: tracked, uncommitted edits (`wip:N`). Show the diff and wait for the user. In an unattended run, keep it and list it.
   - `hold-in-use`: a process has its working directory inside. Keep it.
   - `hold-open-pr`: the branch has an open PR. Keep it.
   - `verify-recent-chat`: a session touched it in the last 4 days. Read that session's last messages (the **recall** skill can find it) and keep the worktree if the work is ongoing. When `LAST_CHAT` is `unknown`, the audit could not read opencode's sessions and printed the error. Fix that and run it again, or keep the worktree.
   - `safe`: clean or only untracked scratch, merged or with a closed PR, and not in use. Name any untracked files before removing it.
   - `review`: not merged, no PR. Keep it and list it.
4. **Prune** the confirmed set, one path at a time: `git worktree remove <path>`, adding `--force` only when the only leftovers are untracked scratch you named. If the folder survives on ignored build output, delete that folder, then run `git worktree prune`. Branch refs survive, so no commits are lost.
5. **Confirm.** Run `df -h /` again and re-run the audit.
6. **Simulators (optional, macOS).** Only when the user asks: `xcrun simctl delete unavailable`, `xcrun simctl --set testing delete all`, and old runtimes from `xcrun simctl runtime list`. Clear only caches the user hasn't said to keep.

Read **using-git-worktrees** at `<skills>/using-git-worktrees/SKILL.md` for where worktrees live, where `<skills>` is the folder that holds this skill's folder as the harness showed it.

## Reply

Free space before and after, the worktrees pruned, and one line for each held back (uncommitted work, in use by which process or session, or an open PR).
