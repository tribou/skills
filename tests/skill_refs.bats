#!/usr/bin/env bats
# Every skill a tstack workflow skill names in bold must exist in skills/.

setup() {
  load 'test_helper/common_setup'
  common_setup
  cd "$REPO_ROOT"
}

# Bold lowercase names in these files are skill references by convention.
workflow_files() {
  find skills/tstack skills/brainstorm-to-spec skills/spec-to-build skills/pr-steward \
    skills/autopilot-full skills/requesting-code-review skills/pause-safely skills/session-pickup \
    skills/worktree-cleanup skills/deslop -name '*.md' 2>/dev/null
}

resolve() {
  [ -d "skills/$1" ] || [ -d "skills/principle-$1" ] || [ -d ".agents/skills/$1" ]
}

@test "skill refs: every bold skill name in a workflow skill exists" {
  missing=""
  for f in $(workflow_files); do
    for name in $(grep -oE '\*\*[a-z][a-z0-9-]+\*\*' "$f" | tr -d '*' | sort -u); do
      resolve "$name" || missing+="$f: $name"$'\n'
    done
  done
  echo "$missing"
  [ -z "$missing" ]
}

@test "skill refs: tstack routes every listed playbook to a file that exists" {
  for p in feature bug-fix pr-follow-up investigation refactor prototype unattended-run perf-issue hillclimb visual-parity; do
    grep -qF "playbooks/$p.md" skills/tstack/SKILL.md || { echo "not routed: $p"; return 1; }
    [ -f "skills/tstack/playbooks/$p.md" ] || { echo "missing: $p"; return 1; }
  done
}

@test "skill refs: every playbook file is routed from tstack or used as a shared step" {
  for f in skills/tstack/playbooks/*.md; do
    n="$(basename "$f")"
    grep -rqF "$n" skills/tstack/SKILL.md skills/tstack/playbooks/ --exclude="$n" || { echo "orphan: $n"; return 1; }
  done
}
