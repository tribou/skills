# tstack

Personal skills that work the same in Claude Code and opencode, with no plugin dependencies.

## Layout

- `skills/<name>/SKILL.md`: skills tstack owns or has adapted. The install links every folder here. Principles keep the `principle-` prefix.
- `vendor/<source>/<name>/`: upstream skills imported verbatim and not yet adapted. Nothing here is installed, and `npx skills` does not look here. A skill moves to `skills/` (with `git mv`) in the commit that adapts it.
- `vendor/reference/`: upstream material kept only to read, such as pstack playbooks. It is never installed.
- `.claude/skills/verify-skills/`: this repo's own verify skill, which proves a skill change in a throwaway `HOME` (see its SKILL.md). It is not installed, and `metadata.internal: true` keeps `npx skills` from exporting it. It changes only in its own PR, reviewed by the user.
- `evals/`: `evals/replay` rebuilds a past change with tstack under several models and harnesses and grades each build blind (see its README). Cases from private repos and every result stay local.
- `.agents/skills/<name>/`: third-party skills used unchanged, managed by `npx skills`. Add or update one with `scripts/npx-skills add <source> --skill <name> -y`, never with bare `npx skills`, so the lock stays in `third-party-skills.lock.json` and `npx skills add tribou/skills` keeps re-exporting the copy. A skill moves to `vendor/` and then `skills/` only once tstack needs to edit it.

## Provenance and licenses

- Every imported skill has a row in `PROVENANCE.md`: source repo, path, commit, license, and where it lives now. Update the row when a skill moves, is renamed or is merged.
- The root `LICENSE` (MIT) covers anything without its own `LICENSE`, such as skills written here.
- Every imported skill folder keeps the upstream `LICENSE` file. Apache-2.0 sources also keep any `NOTICE` file.
- `.agents/skills/` copies keep their license in `THIRD_PARTY_NOTICES.md`, since `npx skills` copies only the skill folder.
- Import verbatim in its own commit first, then adapt in later commits, so `git diff -M` shows each change.

## Writing skills

- Plain `SKILL.md` with `name`, `description`, and optionally `disable-model-invocation`. The one exception is verify-skills, which also carries `metadata.internal: true` (see Layout). No harness-only frontmatter, agent files, plugin manifests or per-harness copies. The skill ID is the folder name.
- Leaf skills stay separate and are cited by name. Never fold one skill's content into another.
- Use the writing-skills skill (`skills/writing-skills/SKILL.md`) to write or change a skill.
- Run the unslop lint on every prose change: `skills/unslop/scripts/lint skills/`. Wrap quoted bad examples in `<!-- unslop-lint off -->` and `<!-- unslop-lint on -->`.

### Loading rule

- Every skill except `tstack` has `disable-model-invocation: true`, so its description is never shown to the model. The user starts a skill by typing `/<name>`.
- `tstack` has no `disable-model-invocation`. Its description says it is used only when the prompt says tstack, so launchers and other skills can still load it.
- A skill that uses another skill reads it by path. Every skill that names others carries the leaf line: read `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it. Build that path as text and never with `..`, because the install links each skill folder on its own. "The **x** principle skill" is the folder `principle-x`.
- An alias is a wrapper skill whose only content points at the real one (`babysit`, `tdd`). There is no `steward` wrapper, because Claude Code has a built-in `/steward`.

### Portability

- No harness tool names in skills. Write the plain action ("start a subagent", "ask a multiple-choice question") and let harness-map map it.
- No `superpowers:` prefixes, Cursor paths or Cursor-only options. `tests/portability.bats` checks this.
- Workflow skills read repo-conventions first. Its unattended rule decides whether a person is there to answer. An unattended run never asks: it takes the default the skill names and writes an ask item.
- Only autopilot-full merges a PR or names a merge command.

## Tests

- `npx --yes bats tests/` runs everything. It needs `bun` (agent-usage-audit), and `jq`, `python3` and `curl` (evals).
- To prove a change the way a user meets it, run `.claude/skills/verify-skills/` (launch, doctor, drive, batch, cleanup). Before testing a change of a few lines, read its "Testing a small skill change" section: it sets the order, the review and a limit of 60 runs.
- `./install.sh` links every skill into `~/.agents/skills/` and `~/.claude/skills/`. Try it against a throwaway home: `HOME=$(mktemp -d) ./install.sh`. `./uninstall.sh` removes those links and nothing else.
