# Install

`install.sh` links every skill folder into `~/.agents/skills` and `~/.claude/skills`, never changes a path it didn't create, and changes nothing on a second run.

## Sub-features

- `install-links`: every folder in `skills/` is linked into both targets.
- `install-rerun`: a second run links nothing new.
- `install-skip`: a path the install didn't make is listed and left alone.

## How to get to it (user POV)

- Run `./install.sh` from the repo root.

## Driving it with the scripts

- **Links.** `scripts/launch` runs the install. `scripts/doctor "$S"` must print `ok` for "every skill ... linked into both sandbox folders".
- **Rerun.** Run `HOME="$S" ./install.sh`. The output has no `linked` line.
- **Skip.** Run `mkdir "$S/.claude/skills/tstack-foreign"` and `rm "$S/.claude/skills/tdd" && mkdir "$S/.claude/skills/tdd"`, then `HOME="$S" ./install.sh`. The output lists `$S/.claude/skills/tdd (not a symlink)` under "Skipped", and the folder is still there.
- **Proof.** Save each command's output in the run's evidence folder.

## Gotchas

- The links point at the checkout that ran the install. A sandbox made from a worktree points at that worktree, which is what you want when verifying a branch.
