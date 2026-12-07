#!/usr/bin/env bats

setup() {
  load 'test_helper/common_setup'
  common_setup
  cd "$REPO_ROOT"
}

# Paths from the "Lives at" column of PROVENANCE.md.
provenance_paths() {
  awk -F'|' 'NR > 2 && /^\| / { gsub(/[ `]/, "", $3); print $3 }' PROVENANCE.md | grep -v '^Livesat$' | grep -v '^---$'
}

@test "provenance: every recorded path exists and carries a license notice" {
  for p in $(provenance_paths); do
    [ -d "$p" ] || { echo "missing: $p"; return 1; }
    [ -f "$p/LICENSE" ] || [ -f "$(dirname "$p")/LICENSE" ] || { echo "no LICENSE: $p"; return 1; }
  done
}

@test "provenance: every vendored skill has a provenance row" {
  paths="$(provenance_paths)"
  for d in vendor/*/*/; do
    d="${d%/}"
    case "$d" in vendor/reference/*) continue ;; esac
    grep -qxF "$d" <<<"$paths" || { echo "no row: $d"; return 1; }
  done
}

@test "provenance: every .agents/skills copy is in the lock file and the notices file" {
  for d in .agents/skills/*/; do
    [ -d "$d" ] || continue
    name="$(basename "$d")"
    jq -e --arg n "$name" '.skills[$n].source' third-party-skills.lock.json >/dev/null || { echo "not locked: $name"; return 1; }
    grep -qx "## $name" THIRD_PARTY_NOTICES.md || { echo "no notice: $name"; return 1; }
  done
}
