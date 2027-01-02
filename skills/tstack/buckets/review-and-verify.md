# Review and verify

Read selected leaves at `<skills>/<name>/SKILL.md` (where `<skills>` is the folder that holds `tstack`).

| Leaf | Trigger | Not for |
| --- | --- | --- |
| **requesting-code-review** | Local pre-PR diff review for bugs and repo-rule breaks with proof per finding | Adversarial repro hunting (`interrogate`) or breakage outside the diff (`blast-radius`) |
| **interrogate** | Multi-model adversarial review that tries to break a change or design with real repros | Routine diff rule checks (`requesting-code-review`) or style cleanup (`deslop`) |
| **blast-radius** | Trace what a change can break outside its own diff and prove the key safety fact in code | Line-by-line diff bugs (`requesting-code-review`) or code history (`why`) |
| **security-review** | Audit executable code, config, secrets, or dependencies for exploitable vulnerabilities | Pure docs or prose diffs, or general code quality checks (`requesting-code-review`) |
| **verification-before-completion** | Run and inspect real verification commands before claiming any task is done or passing | Creating a reusable app driver (`create-verification-skill`) |
| **benchmark-checklist** | Vet a measured speedup, regression, latency, or throughput number before reporting or acting | Profiling to find a bottleneck (`perf-issue` playbook) |
| **create-verification-skill** | Generate a project-local `verify-<app>` skill that drives the real app with proof | Updating an existing drifted `verify-<app>` skill (`maintain-verification-skill`) |
| **maintain-verification-skill** | Bring an existing `verify-<app>` skill back in line with the current app | Creating the first verification skill (`create-verification-skill`) |
| **create-formal-verification-skill** | Generate a project-local TLA+ or Lean 4 skill for races, state machines, or invariants | Running an existing model (`statechart`) or updating drift (`maintain-formal-verification-skill`) |
| **maintain-formal-verification-skill** | Bring an existing formal model back in line with changed code and separate drift from bugs | Creating the first formal skill (`create-formal-verification-skill`) |
| **statechart** | Run TLC on a TLA+ model or check a Lean 4 proof and render Mermaid graphs | Authoring a new project-local verification skill (`create-formal-verification-skill`) |

## Close calls

- `requesting-code-review` checks the diff itself for bugs and repo rules. `interrogate` attacks the diff with multi-model repros. `blast-radius` traces callers and contracts outside the diff. `security-review` hunts exploitable vulnerabilities and secrets.
- `verification-before-completion` gates every completion claim. `create-verification-skill` and `maintain-verification-skill` build or update the repo's scripted app driver.
