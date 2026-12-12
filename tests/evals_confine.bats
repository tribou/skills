#!/usr/bin/env bats

setup() {
  load 'test_helper/common_setup'
  common_setup
  REPO="$(cd "$REPO_ROOT" && pwd -P)"
  abi="$("$REPO/evals/confine" --abi)"
  [ "$abi" -ge 1 ] || skip "Landlock is not available on this kernel"
  ROOT="$BATS_TEST_TMPDIR"
  mkdir -p "$ROOT/allowed" "$ROOT/readonly" "$ROOT/elsewhere"
  echo secret > "$ROOT/elsewhere/answer"
  echo tool > "$ROOT/readonly/tool"
}

@test "confine: a confined command reads and writes where it is allowed" {
  run "$REPO/evals/confine" --rw "$ROOT/allowed" --ro "$ROOT/readonly" -- \
    bash -c "cat '$ROOT/readonly/tool' && echo made > '$ROOT/allowed/new' && cat '$ROOT/allowed/new'"
  [ "$status" -eq 0 ]
  [ "$output" = "tool
made" ]
}

@test "confine: a confined command cannot read or list a folder it was not given" {
  run "$REPO/evals/confine" --rw "$ROOT/allowed" -- cat "$ROOT/elsewhere/answer"
  [ "$status" -ne 0 ]
  [[ "$output" == "cat: $ROOT/elsewhere/answer: Permission denied" ]]
  run "$REPO/evals/confine" --rw "$ROOT/allowed" -- ls "$ROOT/elsewhere"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Permission denied"* ]]
  [[ "$output" != *Traceback* ]]
}

@test "confine: a read-only path cannot be written" {
  run "$REPO/evals/confine" --ro "$ROOT/readonly" -- bash -c "echo x > '$ROOT/readonly/tool'"
  [ "$status" -ne 0 ]
  [[ "$output" == *"$ROOT/readonly/tool: Permission denied"* ]]
  [ "$(cat "$ROOT/readonly/tool")" = tool ]
}
