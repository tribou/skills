# Opening a PR

The last step of every playbook that changes code. Adapted from pstack's Opening a PR playbook.

1. Work from a git worktree off trunk (**using-git-worktrees**), with unrelated work kept out.
2. Run **deslop** over the diff, then **no-comments**.
3. Run **requesting-code-review** locally on the diff and fix what it confirms. Re-verify after the fixes.
4. Write the title and body through **technical-writing**: title `type(scope): subject`, body under 40 lines with `## Why`, `## What changed`, `## Scope`, `## Tradeoffs`, `## Blast Radius`, `## Verification`, empty ones dropped. The repo's PR template comes first.
5. Open the PR the way the **repo-conventions** profile says (ready or draft), with the proof (screenshots or recordings) attached. Ask items go where the profile's `ask_items` says.
6. Hand the PR to **pr-steward**. Never merge it.
