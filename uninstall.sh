#!/usr/bin/env bash
# Remove every link install.sh made in ~/.agents/skills/ and ~/.claude/skills/.
#
# A link is removed only when it points into this clone's skills/ or
# .agents/skills/. Anything else is left alone. Delete the clone afterward
# to finish uninstalling.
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
