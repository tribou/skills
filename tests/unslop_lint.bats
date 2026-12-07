#!/usr/bin/env bats

setup() {
  load 'test_helper/common_setup'
  common_setup
  LINT="$REPO_ROOT/skills/unslop/scripts/lint"
}

@test "unslop lint: flags each mechanical rule" {
  f="$BATS_TEST_TMPDIR/bad.md"
  printf '%s\n' "One — two." "A “quote”." "Ship it 🚀" "We leverage it." > "$f"
  run "$LINT" "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"13 dash"* ]]
  [[ "$output" == *"19 curly quote"* ]]
  [[ "$output" == *"18 emoji"* ]]
  [[ "$output" == *"banned word"* ]]
}

@test "unslop lint: skips code and marked regions" {
  f="$BATS_TEST_TMPDIR/ok.md"
  printf '%s\n' 'Run `a -- b`.' '```' 'x — y' '```' '<!-- unslop-lint off -->' 'leverage' '<!-- unslop-lint on -->' '- a list item' > "$f"
  run "$LINT" "$f"
  [ "$status" -eq 0 ]
}

@test "unslop lint: passes on every skill in skills/" {
  run "$LINT" "$REPO_ROOT/skills"
  echo "$output"
  [ "$status" -eq 0 ]
}
