#!/usr/bin/env bats

setup() {
  load 'test_helper/common_setup'
  common_setup
  S="$BATS_TEST_TMPDIR/sandbox"
  SCRIPTS="$REPO_ROOT/.claude/skills/verify-skills/scripts"
  export LOG="$BATS_TEST_TMPDIR/claude.log" LIMIT_FROM=0
  mkdir -p "$S/project" "$BATS_TEST_TMPDIR/evidence" "$BATS_TEST_TMPDIR/bin"
  touch "$S/.verify-skills-sandbox" "$LOG"
  echo "$BATS_TEST_TMPDIR/evidence" > "$S/.evidence"
  cat > "$BATS_TEST_TMPDIR/bin/claude" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$LOG"
n=$(wc -l < "$LOG")
if [ "$LIMIT_FROM" -gt 0 ] && [ "$n" -ge "$LIMIT_FROM" ]; then
  echo '{"type":"rate_limit_event","rate_limit_info":{"status":"rejected","resetsAt":1798862400}}'
  echo '{"type":"result","result":"You hit your limit","total_cost_usd":0,"modelUsage":{}}'
  exit 1
fi
if [ -n "${BROKEN:-}" ]; then
  echo '{"type":"result","is_error":true,"result":"API Error: 529 Overloaded","modelUsage":{}}'
  exit "$BROKEN"
fi
echo '{"type":"rate_limit_event","rate_limit_info":{"status":"allowed_warning"}}'
printf '{"type":"result","result":"reply to %s","total_cost_usd":0.5,"modelUsage":{"m":{"inputTokens":1,"outputTokens":2,"cacheReadInputTokens":3,"cacheCreationInputTokens":4}}}\n' "${!#}"
SH
  chmod +x "$BATS_TEST_TMPDIR/bin/claude"
  PATH="$BATS_TEST_TMPDIR/bin:$PATH"
  echo good > "$BATS_TEST_TMPDIR/a.txt"
  echo bad > "$BATS_TEST_TMPDIR/b.txt"
}

@test "verify-skills: a drive loads only its allowed tools and no connected service" {
  run "$SCRIPTS/drive" "$S" one hello
  [ "$status" -eq 0 ]
  [[ "$output" == *"tokens 10 "* ]]
  grep -qF -- '--tools Skill,Read,Glob,Grep --allowedTools Read,Glob,Grep --strict-mcp-config' "$LOG"
}

@test "verify-skills: a typed skill is driven without the Skill tool" {
  "$SCRIPTS/drive" "$S" one "/tdd read it"
  grep -qF -- '--tools Read,Glob,Grep --allowedTools' "$LOG"
}

@test "verify-skills: a drive can ask for more tools and for connected services" {
  VERIFY_MCP=1 VERIFY_TOOLS='Read,Bash(git log *)' run "$SCRIPTS/drive" "$S" one hello
  [ "$status" -eq 0 ]
  grep -qF -- '--tools Skill,Read,Bash --allowedTools Read,Bash(git log *)' "$LOG"
  ! grep -q strict-mcp-config "$LOG"
}

@test "verify-skills: a drive cut off by the usage limit exits 3 and names the reset time" {
  LIMIT_FROM=1 run "$SCRIPTS/drive" "$S" one hello
  [ "$status" -eq 3 ]
  [[ "$output" == *"resets 2027-01-02 04:00 UTC"* ]]
}

@test "verify-skills: a batch counts passes and failures per step" {
  printf '#!/bin/sh\ngrep -q good "$2" || { echo "$1 is not good"; exit 1; }\n' > "$BATS_TEST_TMPDIR/check"
  chmod +x "$BATS_TEST_TMPDIR/check"
  VERIFY_CHECK="$BATS_TEST_TMPDIR/check" run "$SCRIPTS/batch" "$S" 3 "a=$BATS_TEST_TMPDIR/a.txt" "b=$BATS_TEST_TMPDIR/b.txt"
  [ "$status" -eq 1 ]
  [[ "$output" == *"== 6 runs  tokens 60  cost_usd 3.00"* ]]
  [[ "$output" == *"pass 3  fail 3  unchecked 0  cut off 0  not started 0"* ]]
  [[ "$output" == *"FAIL  b-haiku-1: b is not good"* ]]
}

@test "verify-skills: a batch stops after its probe when the limit is already reached" {
  LIMIT_FROM=1 run "$SCRIPTS/batch" "$S" 5 "a=$BATS_TEST_TMPDIR/a.txt"
  [ "$status" -eq 3 ]
  [ "$(wc -l < "$LOG")" -eq 1 ]
  [[ "$output" == *"cut off 1  not started 4"* ]]
}

@test "verify-skills: a batch starts nothing more once the limit is reached" {
  LIMIT_FROM=3 VERIFY_JOBS=1 run "$SCRIPTS/batch" "$S" 6 "a=$BATS_TEST_TMPDIR/a.txt"
  [ "$status" -eq 3 ]
  [ "$(wc -l < "$LOG")" -eq 3 ]
  [[ "$output" == *"unchecked 2  cut off 1  not started 3"* ]]
}

@test "verify-skills: a batch won't overwrite an earlier run's evidence" {
  "$SCRIPTS/batch" "$S" 1 "a=$BATS_TEST_TMPDIR/a.txt"
  run "$SCRIPTS/batch" "$S" 1 "a=$BATS_TEST_TMPDIR/a.txt"
  [ "$status" -eq 2 ]
  [ "$(wc -l < "$LOG")" -eq 1 ]
}

@test "verify-skills: batches for one branch share a run budget" {
  echo topic > "$BATS_TEST_TMPDIR/evidence/.branch"
  VERIFY_BUDGET=3 run "$SCRIPTS/batch" "$S" 2 "a=$BATS_TEST_TMPDIR/a.txt"
  [ "$status" -eq 0 ]
  VERIFY_BUDGET=3 run "$SCRIPTS/batch" "$S" 2 "b=$BATS_TEST_TMPDIR/b.txt"
  [ "$status" -eq 4 ]
  [[ "$output" == *"2 runs already made for topic, 2 more planned, limit 3"* ]]
  [ "$(wc -l < "$LOG")" -eq 2 ]
  echo other > "$BATS_TEST_TMPDIR/evidence/.branch"
  rm "$BATS_TEST_TMPDIR"/evidence/.runs.*
  VERIFY_BUDGET=3 run "$SCRIPTS/batch" "$S" 2 "b=$BATS_TEST_TMPDIR/b.txt"
  [ "$status" -eq 0 ]
}

@test "verify-skills: runs the limit cut off don't use up the budget" {
  echo topic > "$BATS_TEST_TMPDIR/evidence/.branch"
  LIMIT_FROM=1 run "$SCRIPTS/batch" "$S" 3 "a=$BATS_TEST_TMPDIR/a.txt"
  [ "$status" -eq 3 ]
  VERIFY_BUDGET=3 run "$SCRIPTS/batch" "$S" 3 "b=$BATS_TEST_TMPDIR/b.txt"
  [ "$status" -eq 0 ]
}

@test "verify-skills: an API error is a failure, even when the check would pass it" {
  printf '#!/bin/sh\nexit 0\n' > "$BATS_TEST_TMPDIR/check"
  chmod +x "$BATS_TEST_TMPDIR/check"
  for code in 0 1; do
    : > "$LOG"
    BROKEN=$code VERIFY_CHECK="$BATS_TEST_TMPDIR/check" run "$SCRIPTS/batch" "$S" 3 "s$code=$BATS_TEST_TMPDIR/a.txt"
    [ "$status" -eq 1 ]
    [ "$(wc -l < "$LOG")" -eq 1 ]
    [[ "$output" == *"pass 0  fail 1 "*"not started 2"* ]]
  done
}

@test "verify-skills: batches started together can't both pass the budget" {
  export VERIFY_BUDGET=3
  for s in one two; do
    cp -R "$S" "$BATS_TEST_TMPDIR/$s"
    mkdir -p "$BATS_TEST_TMPDIR/shared/$s"
    echo topic > "$BATS_TEST_TMPDIR/shared/$s/.branch"
    echo "$BATS_TEST_TMPDIR/shared/$s" > "$BATS_TEST_TMPDIR/$s/.evidence"
    "$SCRIPTS/batch" "$BATS_TEST_TMPDIR/$s" 2 "a=$BATS_TEST_TMPDIR/a.txt" > /dev/null 2>&1 &
  done
  wait
  [ "$(wc -l < "$LOG")" -le 3 ]
}

@test "verify-skills: a step named twice is refused" {
  run "$SCRIPTS/batch" "$S" 2 "a=$BATS_TEST_TMPDIR/a.txt" "a=$BATS_TEST_TMPDIR/b.txt"
  [ "$status" -eq 2 ]
  [ "$(wc -l < "$LOG")" -eq 0 ]
}

@test "verify-skills: launch records the branch, or the commit when detached" {
  git clone -q "$REPO_ROOT" "$BATS_TEST_TMPDIR/clone"
  cp "$SCRIPTS/launch" "$BATS_TEST_TMPDIR/clone/.claude/skills/verify-skills/scripts/launch"
  cd "$BATS_TEST_TMPDIR/clone"
  export HOME="$BATS_TEST_TMPDIR/home" VERIFY_EVIDENCE_DIR="$BATS_TEST_TMPDIR/ev" TMPDIR="$BATS_TEST_TMPDIR"
  mkdir -p "$HOME"
  git checkout -q -b topic
  one="$(.claude/skills/verify-skills/scripts/launch one)"
  [ "$(cat "$(cat "$one/.evidence")/.branch")" = topic ]
  git checkout -q --detach
  two="$(.claude/skills/verify-skills/scripts/launch two)"
  [ "$(cat "$(cat "$two/.evidence")/.branch")" = "$(git rev-parse HEAD)" ]
}
