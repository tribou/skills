# bootstrap --dry-run fails on a machine that has not been bootstrapped

## Problem

On a machine that has not been bootstrapped yet, `just install --dry-run` (and `./bootstrap.sh --dry-run`) fails. The README and `docs/DEVELOPMENT.md` both document it as the way to preview changes:

```
mise ERROR files: sources do not exist:
  [dotfiles]."~/.local/share/nvim/site/autoload/plug.vim": ~/.local/share/vim-plug/plug.vim
files: refusing to overwrite existing files (use --force-dotfiles or run `mise dot apply --force`):
  ~/.bash_profile
  ~/.gitconfig
```

`mise bootstrap --dry-run` neither clones `[bootstrap.repos]` nor runs the `pre-dotfiles` hook. Its dotfiles check then runs against the unprepared home directory and errors. Phases after dotfiles (tools, the `bootstrap` task) are never previewed. A real run works because the clone and the hook's backup happen first.

PR #196 worked around this in macOS CI by cloning the repos and running the hook for real before the dry-run. As a result, CI no longer tests the documented command.

## Fix

- `bootstrap.sh --dry-run` runs `mise bootstrap --dry-run` with the `dotfiles` part skipped, then previews dotfiles separately:
  - `pre_dotfiles.sh --dry-run` prints what the hook would create, chmod, or back up, without changing anything.
  - `mise dot diff` shows the links mise would create.
- `--only` and `--skip` keep working: `--only dotfiles` previews only dotfiles, `--skip dotfiles` skips the preview, and other parts pass through.
- macOS CI runs `./bootstrap.sh --dry-run` instead of the manual repos/hook workaround.

## Acceptance

- `./bootstrap.sh --dry-run` exits 0 on a fresh home that has an existing `~/.gitconfig`/`~/.bash_profile` and no vim-plug clone, and changes nothing in `$HOME` beyond what bootstrap.sh's own setup does (installing mise, linking the global mise config).
- Unit tests cover the argument handling and the hook's dry-run mode.
- macOS CI goes through `bootstrap.sh --dry-run`.

