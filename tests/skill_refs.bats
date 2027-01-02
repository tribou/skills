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

@test "skill refs: tstack routes every listed bucket to a file that exists" {
  for b in investigate-and-context design-and-specs build-and-ship review-and-verify clean-and-write ops-and-meta; do
    grep -qF "buckets/$b.md" skills/tstack/SKILL.md || { echo "not routed: $b"; return 1; }
    [ -f "skills/tstack/buckets/$b.md" ] || { echo "missing: $b"; return 1; }
  done
}

@test "skill refs: every bucket file is routed from tstack" {
  shopt -s nullglob
  files=(skills/tstack/buckets/*.md)
  [ "${#files[@]}" -gt 0 ]
  for f in "${files[@]}"; do
    n="$(basename "$f")"
    grep -qF "buckets/$n" skills/tstack/SKILL.md || { echo "orphan bucket: $n"; return 1; }
  done
}

@test "skill refs: every actionable leaf skill appears in exactly one bucket" {
  ! grep -rqF 'autopilot-full' skills/tstack/buckets/ || { echo "autopilot-full must stay user-only"; return 1; }
  errors=""
  for f in skills/*/SKILL.md; do
    name="$(basename "$(dirname "$f")")"
    case "$name" in
      tstack | tstack-help | autopilot-full | babysit | tdd) continue ;;
      agent-usage-audit | builder-check | comment-sicko | harness-map | principles-index | receiving-code-review | repo-conventions | spikes | subagent-rules | tstack-models | visual-companion) continue ;;
      principle-*) continue ;;
    esac
    count="$(grep -rlF "**$name**" skills/tstack/buckets/ 2>/dev/null | wc -l | tr -d ' ')"
    if [ "$count" -ne 1 ]; then
      errors+="$name: found in $count buckets"$'\n'
    fi
  done
  echo "$errors"
  [ -z "$errors" ]
}

@test "skill refs: every principle skill appears in principles-index with close calls" {
  grep -q '^## Close calls$' skills/principles-index/SKILL.md || { echo "missing Close calls in principles-index"; return 1; }
  missing=""
  for f in skills/principle-*/SKILL.md; do
    short="${f#skills/principle-}"
    short="${short%/SKILL.md}"
    grep -qF "**$short**" skills/principles-index/SKILL.md || missing+="$short"$'\n'
  done
  echo "$missing"
  [ -z "$missing" ]
}

@test "skill refs: heavy leaves carry an applicability check with OUT_OF_DOMAIN" {
  missing=""
  for s in architect arena blast-radius interrogate no-comments recall requesting-code-review security-review spec-to-build; do
    f="skills/$s/SKILL.md"
    grep -q '^## Applicability check$' "$f" && grep -q 'OUT_OF_DOMAIN' "$f" || missing+="$f"$'\n'
  done
  echo "$missing"
  [ -z "$missing" ]
}

@test "skill refs: tstack-models defines triage and non-high effort rows" {
  f="skills/tstack-models/SKILL.md"
  grep -q '| triage and ood checks' "$f" || { echo "missing triage row"; return 1; }
  grep -q 'haiku low' "$f" || { echo "missing haiku low"; return 1; }
  grep -q '| requesting-code-review checker | `sonnet medium`' "$f" || { echo "checker not sonnet medium"; return 1; }
  grep -q '| verification (rerunning a command, checking a finding) | `sonnet medium`' "$f" || { echo "verification not sonnet medium"; return 1; }
}
