---
name: tstack-models
description: The one shared file that names the model for each tstack role (arena runners, reviewers, workers). Read by path from arena, interrogate, requesting-code-review and dispatching-parallel-agents.
disable-model-invocation: true
---

# tstack models

A skill that starts subagents reads its role's row here. Use the listed model when the harness can reach it. Otherwise run the role on the parent model and say so in one line. harness-map says how each harness picks a model.

If `~/.config/tstack/models.md` exists, its rows override the rows here with the same role. It uses the same table.

In Claude Code, roles run Claude models only. Never start another vendor's command-line tool to fill a seat. A seat that names another vendor runs on the parent model.

| Role | Claude Code `model effort` | opencode |
| --- | --- | --- |
| code (feature, refactor, bug fix, perf) | `opus high` | parent |
| judgment and prose | `opus high` | parent |
| mechanical edits | `sonnet medium` | parent |
| verification (rerunning a command, checking a finding) | `sonnet medium` | parent |
| triage and ood checks (applicability gates, transcript slicing, narrow classification) | `haiku low` | parent |
| arena runners | `opus high`, `sonnet high`, `haiku medium` | parent, one seat per runner |
| arena cross-judge | the first of `sonnet high`, `opus high` whose model differs from the parent's | parent |
| interrogate reviewers | `opus high`, `sonnet high` | parent, one seat per reviewer |
| requesting-code-review reviewers | `opus high` | parent |
| requesting-code-review checker | `sonnet medium` | parent |
| parallel workers | `sonnet high` | parent |

Rules for every row:

- Keep frontier models (`opus high`) on coding, design, and workflow routing decisions. Use lower effort (`low` or `medium`) on narrow classification, triage, and check roles where extra thinking adds latency or false rejections.
- Raise a role one effort step, up to `xhigh`, for the hardest or subtlest work. Lower it for routine work. Panel seats keep their listed effort.
- `fable` runs only when the user named it for the task.
- If the harness rejects a model, don't pass it again. Fall back to the parent model and say so.
- A panel with fewer distinct models than seats still runs every seat. Each seat gets its own worktree, so the runs differ.
