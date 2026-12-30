#!/usr/bin/env bash
# Print the runtime with the most recent session for the current directory.
# Claude Code wins ties, since its transcript is the one this tool grew up on.
# opencode.sh, sourced below, reads rec_sep and sets oc_db.
# shellcheck disable=SC2034,SC2154
set -euo pipefail

cc_root=${SESSION_OUTLINE_CLAUDE_PROJECTS_DIR:-$HOME/.claude/projects}
cc_proj=$cc_root/$(pwd | sed 's#[^A-Za-z0-9]#-#g')
rec_sep=$'\x1f'
# shellcheck source=/dev/null
. "$(dirname -- "${BASH_SOURCE[0]}")/opencode.sh"

cc_time=0
for f in "$cc_proj"/*.jsonl; do
  [[ -f $f ]] || continue
  # GNU stat first: on BSD, -c fails with no stdout so the chain is safe both
  # ways, while GNU stat -f (file-system mode) would dump the whole statx blob
  # to stdout and still exit 1. A non-numeric result must not reach an
  # arithmetic test, same guard as oc_time below.
  t=$(stat -c %Y "$f" 2>/dev/null || stat -f %m "$f" 2>/dev/null || echo 0)
  [[ $t =~ ^[0-9]+$ ]] || t=0
  [[ $t -gt $cc_time ]] && cc_time=$t
done

oc_time=0
if [[ -f $oc_db ]] && command -v sqlite3 >/dev/null 2>&1; then
  oc_time=$(oc_q "SELECT COALESCE(MAX(time_updated)/1000,0) FROM session_v2 WHERE $(oc_here);" 2>/dev/null || echo 0)
  # A sqlite error or an unexpected row count must not reach an arithmetic test.
  [[ $oc_time =~ ^[0-9]+$ ]] || oc_time=0
fi

if [[ $oc_time -gt $cc_time ]]; then echo opencode; else echo claude-code; fi
