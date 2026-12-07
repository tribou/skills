# Install

`install.sh` links every skill folder (each folder in `skills/` or `.agents/skills/` that holds a `SKILL.md`) into `~/.agents/skills` and `~/.claude/skills`. It removes its own links whose skill is gone, never changes a path it didn't create, and prints nothing on a second run.

## Sub-features

- `install-links`: every folder in `skills/` is linked into both targets.
- `install-rerun`: a second run prints nothing.
- `install-skip`: a path named after a skill that the install didn't make is listed and left alone.
- `install-prune`: a link into this checkout whose skill folder is gone is removed.

## How to get to it (user POV)

- Run `./install.sh` from the repo root.

## Driving it with the scripts

- **Links.** `scripts/launch` runs the install. `scripts/doctor "$S"` must print `ok` for "every skill ... linked into both sandbox folders".
- **Rerun.** Run `HOME="$S" ./install.sh`. The output is empty.
- **Skip.** Run `rm "$S/.claude/skills/tdd" && mkdir "$S/.claude/skills/tdd"`, then `HOME="$S" ./install.sh`. The output is a blank line, the `Skipped, because this install didn't create them ...` heading, and `$S/.claude/skills/tdd (not a symlink)`. `$S/.claude/skills/tdd` is still a folder, not a link.
- **Prune.** Run `ln -s "$(pwd -P)/skills/tstack-gone" "$S/.claude/skills/tstack-gone"` from the repo root, then `HOME="$S" ./install.sh`. The output is `removed $S/.claude/skills/tstack-gone (its skill is gone)`, and the link is gone.
- **Proof.** Save each command's output in the run's evidence folder.

## Gotchas

- The links point at the checkout that ran the install. A sandbox made from a worktree points at that worktree, which is what you want when verifying a branch.
- Skip breaks the `tdd` link the alias drive needs. Before any other drive, run `rmdir "$S/.claude/skills/tdd" && HOME="$S" ./install.sh` (it prints `linked $S/.claude/skills/tdd`), then doctor again. Or run Skip last.
- A folder whose name matches no skill, such as `tstack-foreign`, is never looked at, so it is neither listed nor changed. It proves nothing about Skip.
