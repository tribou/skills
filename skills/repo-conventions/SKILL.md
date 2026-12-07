---
name: repo-conventions
description: Returns the repo profile (personal or team mode, where specs live, PR and merge rules, where ask items go) that tstack workflow skills follow. Read by path first from brainstorm-to-spec, spec-to-build, pr-steward, autopilot-full, agent-usage-audit, show-me-your-work, no-comments and deslop.
disable-model-invocation: true
---

# Repo conventions

Workflow skills run this first and follow the profile it returns. Quality skills (principles, how, why, verification, grilling) work the same in any repo and don't need it.

The repo's own `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING` and PR templates override personal skills. When a repo rule and a profile field disagree, follow the repo rule and say so.

## The unattended rule

Every tstack skill uses this rule to know whether a person is there to answer. A run is unattended when any of these holds:

- It started non-interactively: `claude -p`, `opencode run`, or a launcher prompt.
- Its kickoff's first line is `Read <path>/worker.md before anything else`. Every started agent is unattended.
- spec-to-build or autopilot-full started it.
- The user said to keep going without them: "keep going", "don't stop", "going to bed", "run until done", "unattended".
- The harness offers no question tool.

An unattended run never asks. It takes the default the skill names, writes the open question as an ask item where the profile says, and keeps going. An attended run may ask, as multiple choice, only the questions a skill lists.

## Steps

1. Run `<skills>/repo-conventions/scripts/profile` from the repo root, adding `--unattended` when the unattended rule holds (harness-map explains `<skills>`). It prints the profile as JSON. It needs `git` and `jq`.
2. If the output has `"onboarding": true`, onboard (below), then run the script again.
3. Read every file in `repo_rules`. Apply what they say about PR format, merge strategy, draft PRs, comments, issue claiming and review. Note each override in your reply.
4. If `pending` is not empty, the stored profile is the team-safe default from an unattended run. Keep following it, and in an attended run ask the pending questions now.
5. Hand the profile back to the calling skill.

## Onboarding (attended, once per repo)

Ask at most these, in one multiple-choice round:

1. **Mode.** Personal (your own repo and workflow) or team (other people's norms come first).
2. **Where specs live.** For a personal repo: GitHub Issues here (default), or a private local file. For a team repo, in this order: a private local file; the team repo's GitHub Issues with their template; Linear or Jira, offered only if a connection exists; a private issue in one of your own repos that links to the team repo.
3. **verify-\<app\>.** Create it now, later, or never. For a team repo also ask where it lives: per-user store (default), committed to the repo, or kept out of git.
4. **Formal verification**, asked once and only when the code has concurrency, retries, state machines or parsers: create a formal verification skill now, later, or never.

Save the answers with `scripts/profile save key=value ...`, for example `scripts/profile save mode=team spec=private-file verify=now verify_location=per-user formal_verification=never`. The answers go in `~/.config/tstack/repos.json`, keyed by the remote URL (`scripts/profile key` prints it). Nothing is written into the repo.

If the user chose "now" for verify-\<app\>, run create-verification-skill as its own step right after saving, before handing the profile back. The calling skill doesn't run it. Do the same for create-formal-verification-skill.

## Profile fields

| Field | Personal default | Team default |
| --- | --- | --- |
| `mode` | `personal` | `team` |
| `spec`: where specs live | `github-issues` | `private-file` |
| `pr_template`: path, or null | from the repo | from the repo |
| `merge_commits_on_pr_branches`: may pr-steward merge the base in | `true` | `false` |
| `pr_open_as` | `ready` | `draft`, marked ready once pr-steward's ready check passes, so CODEOWNERS aren't pinged before then |
| `agents_may_merge` (read only by autopilot-full) | `true` | `false` |
| `claim_issue`: assign yourself and comment when starting | `true` | `false` |
| `ask_items`: where ask items go | `pr-blocked-section`: the PR body's `## Blocked — needs human decision` section | `private`: `~/.local/state/tstack/asks/<key>.md` and the conversation |
| `comments`: comment norms | explain why only | follow the repo |
| `audit`: agent-usage-audit on | `true` | `false` |
| `verify`: `now`, `later` or `never` | `later` | `later` |
| `verify_location`: `committed`, `untracked` or `per-user` | `committed` | `per-user` |

The merge strategy itself comes from the repo: read `gh api repos/<owner>/<repo> --jq '{allow_merge_commit, allow_squash_merge, allow_rebase_merge}'` and branch protection when a skill needs it. A branch rule that requires linear history means no merge commits on PR branches, whatever the profile says.

## Team mode

- Never post personal-workflow artifacts in a team repo: no `[DRAFT]` titles, no tstack labels, no audit comments, no Blocked sections.
- Spec drafts stay private until handover, in `~/.local/share/tstack/specs/<key>/<slug>.md`, where `<key>` is the profile key with `/` turned into `_`. The draft's `Status:` line reads `draft` or `final`. At handover the spec goes to the team destination in the team's template.
- A per-user verify-\<app\> lives in `~/.local/share/tstack/verify/<key>/verify-<app>/`. Workflow skills read it from there in every worktree.
