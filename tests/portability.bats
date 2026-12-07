#!/usr/bin/env bats

setup() {
  load 'test_helper/common_setup'
  common_setup
  cd "$REPO_ROOT"
}

@test "portability: skills/ names no Cursor or superpowers-only references" {
  run grep -rnF -e 'superpowers:' -e 'poteto-mode' -e '~/.cursor' -e 'generalPurpose' \
    -e 'environment: "cloud"' -e 'cloud_base_branch' skills/
  echo "$output"
  [ "$status" -eq 1 ]
}

@test "portability: no skill names a dropped skill" {
  run grep -rnwE 'writing-plans|subagent-driven-development|executing-plans|requesting-code-review|issue-to-plan|plan-to-implementation' skills/
  echo "$output"
  [ "$status" -eq 1 ]
}

@test "portability: every skill except tstack has disable-model-invocation: true" {
  for f in skills/*/SKILL.md; do
    name="$(basename "$(dirname "$f")")"
    front="$(awk '/^---$/ { n++; next } n == 1' "$f")"
    grep -qx "name: $name" <<<"$front" || { echo "name mismatch: $f"; return 1; }
    if [ "$name" = tstack ]; then
      ! grep -q '^disable-model-invocation' <<<"$front" || { echo "tstack must load by name"; return 1; }
    else
      grep -qx 'disable-model-invocation: true' <<<"$front" || { echo "missing: $f"; return 1; }
    fi
  done
}

@test "portability: frontmatter uses only name, description and disable-model-invocation" {
  for f in skills/*/SKILL.md; do
    keys="$(awk '/^---$/ { n++; next } n == 1' "$f" | grep -oE '^[a-z-]+:' | sort -u | tr -d ':' | tr '\n' ' ')"
    for k in $keys; do
      case "$k" in name | description | disable-model-invocation) ;; *) echo "$f: $k"; return 1 ;; esac
    done
  done
}

@test "portability: vendor/ holds only reference material and not-yet-merged imports" {
  run bash -c "ls vendor"
  [[ "$output" != *pstack* ]] && [[ "$output" != *superpowers* ]] && [[ "$output" != *mattpocock* ]]
}

@test "portability: only autopilot-full names a merge command" {
  run grep -rlnE 'gh pr merge|pr merge <|/pulls/[^ ]*/merge|enablePullRequestAutoMerge|mergePullRequest' skills/
  echo "$output"
  [ "$output" = "skills/autopilot-full/SKILL.md" ]
}

@test "portability: autopilot-full can only be started by the user" {
  grep -qx 'disable-model-invocation: true' skills/autopilot-full/SKILL.md
}

@test "portability: frontmatter values hold no YAML comment marker" {
  for f in skills/*/SKILL.md; do
    if awk '/^---$/ { n++; next } n == 1' "$f" | grep -E '^[a-z-]+: [^"'"'"'].* #'; then
      echo "$f: ' #' starts a YAML comment and cuts the value"
      return 1
    fi
  done
}
