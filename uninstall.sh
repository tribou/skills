#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

for target in "$HOME/.agents/skills" "$HOME/.claude/skills"; do
  for link in "$target"/*; do
    [ -L "$link" ] || continue
    case "$(readlink "$link")" in
      "$repo"/skills/* | "$repo"/.agents/skills/*)
        rm "$link"
        echo "removed $link"
        ;;
    esac
  done
done
