# tstack

Personal skills that work the same in Claude Code and opencode, with no plugin dependencies.

## Layout

- `skills/<name>/SKILL.md`: skills tstack owns or has adapted. The install links every folder here. Principles keep the `principle-` prefix.
- `vendor/<source>/<name>/`: upstream skills imported verbatim and not yet adapted. Nothing here is installed, and `npx skills` does not look here. A skill moves to `skills/` (with `git mv`) in the commit that adapts it.
- `vendor/reference/`: upstream material kept only to read, such as pstack playbooks. It is never installed.
- `.agents/skills/<name>/`: third-party skills used unchanged, managed by `npx skills`. Add or update one with `scripts/npx-skills add <source> --skill <name> -y`, never with bare `npx skills`, so the lock stays in `third-party-skills.lock.json` and `npx skills add tribou/skills` keeps re-exporting the copy. A skill moves to `vendor/` and then `skills/` only once tstack needs to edit it.

## Provenance and licenses

- Every imported skill has a row in `PROVENANCE.md`: source repo, path, commit, license, and where it lives now. Update the row when a skill moves, is renamed or is merged.
- Every imported skill folder keeps the upstream `LICENSE` file. Apache-2.0 sources also keep any `NOTICE` file.
- `.agents/skills/` copies keep their license in `THIRD_PARTY_NOTICES.md`, since `npx skills` copies only the skill folder.
- Import verbatim in its own commit first, then adapt in later commits, so `git diff -M` shows each change.

## Writing skills

- Plain `SKILL.md` with `name`, `description`, and optionally `disable-model-invocation`. No harness-only frontmatter, agent files, plugin manifests or per-harness copies. The skill ID is the folder name.
- Leaf skills stay separate and are cited by name. Never fold one skill's content into another.
- Use the writing-skills skill (`skills/writing-skills/SKILL.md`) to write or change a skill.
- Run the unslop lint on every prose change.

## Tests

- `npx --yes bats tests/` runs everything. It needs `bun` (agent-usage-audit) and `jq`.
- `./install.sh` links every skill into `~/.agents/skills/` and `~/.claude/skills/`. Try it against a throwaway home: `HOME=$(mktemp -d) ./install.sh`.
