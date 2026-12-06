#!/usr/bin/env bash
# Link every skill in skills/ and .agents/skills/ into ~/.agents/skills/
# (opencode) and ~/.claude/skills/ (Claude Code and opencode).
#
# Safe to run again: links that already point here are left alone, links
# this install made for a skill that no longer exists are removed, and any
# path it didn't create is skipped and listed, never changed.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
targets=("$HOME/.agents/skills" "$HOME/.claude/skills")
skipped=()

for dir in "$repo"/skills/*/ "$repo"/.agents/skills/*/; do
  [ -f "$dir/SKILL.md" ] || continue
  src="${dir%/}"
  name="${src##*/}"
  if [ "$src" = "$repo/.agents/skills/$name" ] && [ -d "$repo/skills/$name" ]; then
    echo "error: $name is in both skills/ and .agents/skills/" >&2
    exit 1
  fi
  for target in "${targets[@]}"; do
    mkdir -p "$target"
    dest="$target/$name"
    if [ -L "$dest" ]; then
      current="$(readlink "$dest")"
      [ "$current" = "$src" ] || skipped+=("$dest -> $current")
    elif [ -e "$dest" ]; then
      skipped+=("$dest (not a symlink)")
    else
      ln -s "$src" "$dest"
      echo "linked $dest"
    fi
  done
done

for target in "${targets[@]}"; do
  for link in "$target"/*; do
    [ -L "$link" ] && [ ! -e "$link" ] || continue
    case "$(readlink "$link")" in
      "$repo"/skills/* | "$repo"/.agents/skills/*)
        rm "$link"
        echo "removed $link (its skill is gone)"
        ;;
    esac
  done
done

if [ "${#skipped[@]}" -gt 0 ]; then
  echo
  echo "Skipped, because this install didn't create them (remove by hand to use this repo's copy):"
  printf '  %s\n' "${skipped[@]}"
fi
