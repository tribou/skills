#!/usr/bin/env bats

setup() {
  load 'test_helper/common_setup'
  common_setup
  REPO="$(cd "$REPO_ROOT" && pwd -P)"
  export HOME="$BATS_TEST_TMPDIR/home"
  mkdir -p "$HOME"
  export PATH="$REPO/tests/fixtures/evals/bin:$PATH"
  export EVALS_STUB_LOG="$BATS_TEST_TMPDIR/stub"
  export TSTACK_EVALS_DIR="$BATS_TEST_TMPDIR/out"
  export GH_TOKEN=do-not-pass SSH_AUTH_SOCK=/do/not/pass HERDR_ENV=1
  export DOCKER_HOST="unix://$BATS_TEST_TMPDIR/no-docker.sock"
  mkdir -p "$EVALS_STUB_LOG"

  SRC="$BATS_TEST_TMPDIR/src"
  git init -q -b main "$SRC"
  git -C "$SRC" config user.email t@example.com
  git -C "$SRC" config user.name t
  echo readme > "$SRC/README"
  mkdir "$SRC/tests"
  printf '@test "demo keeps working" {\n  true\n}\n' > "$SRC/tests/demo.bats"
  git -C "$SRC" add README tests && git -C "$SRC" commit -qm base
  BASE="$(git -C "$SRC" rev-parse HEAD)"
  echo shipped > "$SRC/shipped.txt"
  git -C "$SRC" add shipped.txt && git -C "$SRC" commit -qm "shipped change"
  SHIPPED="$(git -C "$SRC" rev-parse HEAD)"
  echo later > "$SRC/later.txt"
  git -C "$SRC" add later.txt && git -C "$SRC" commit -qm later

  CASE="$BATS_TEST_TMPDIR/cases/demo"
  make_case "$CASE" ticket.md
}

make_case() {
  mkdir -p "$1"
  printf '# Add a feature\n\nAdd feature.txt.\n' > "$1/$2"
  jq -n --arg repo "$SRC" --arg base "$BASE" --arg shipped "$SHIPPED" --arg ticket "$2" \
    '{repo: $repo, base: $base, ticket: $ticket, shipped: {commit: $shipped},
      check: "test -f feature.txt && echo check-ran",
      runs: ["claude:haiku", "opencode:opencode/big-pickle"]}' > "$1/case.json"
}

replay() {
  run "$REPO/evals/replay" "$@" --yes --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG"
}

stub_dir() {
  grep -lx "$1" "$EVALS_STUB_LOG"/*/role | head -1 | xargs dirname
}

out_dir() {
  printf '%s\n' "$output" | tail -1
}

@test "replay: a case missing a field is refused with its name" {
  jq 'del(.base)' "$CASE/case.json" > "$CASE/c" && mv "$CASE/c" "$CASE/case.json"
  replay run "$CASE"
  [ "$status" -eq 2 ]
  [[ "$output" == *"base"* ]]
}

@test "replay: the builder starts at the base commit with no remote and no later commits" {
  replay run "$CASE" --run claude:haiku
  [ "$status" -eq 0 ]
  b="$(stub_dir builder)"
  [ "$(cat "$b/head")" = "$BASE" ]
  [ -z "$(cat "$b/remotes")" ]
  [ "$(cat "$b/commits")" = 1 ]
}

@test "replay: the builder sees this checkout's skills and none of the host's credentials" {
  replay run "$CASE" --run claude:haiku
  [ "$status" -eq 0 ]
  b="$(stub_dir builder)"
  grep -qx tstack "$b/skills"
  sandbox="$(sed -n 's/^HOME=//p' "$b/env")"
  [ "$sandbox" != "$HOME" ]
  [ "$(cat "$b/tstack-link")" = "$REPO/skills/tstack" ]
  ! grep -q '^GH_TOKEN=' "$b/env"
  ! grep -q '^SSH_AUTH_SOCK=' "$b/env"
  ! grep -q '^HERDR_' "$b/env"
  [[ "$(grep '^DOCKER_HOST=' "$b/env")" == "DOCKER_HOST=unix://$sandbox/"* ]]
}

@test "replay: the builder prompt runs /tstack with the ticket" {
  replay run "$CASE" --run claude:haiku
  [ "$status" -eq 0 ]
  b="$(stub_dir builder)"
  [[ "$(cat "$b/prompt")" == "/tstack # Add a feature"* ]]
  grep -q "Add feature.txt." "$b/prompt"
}

@test "replay: claude builds with the chosen model, no permission prompts and no web tools" {
  replay run "$CASE" --run claude:haiku
  [ "$status" -eq 0 ]
  b="$(stub_dir builder)"
  [ "$(cat "$b/model")" = haiku ]
  grep -q -- "--permission-mode bypassPermissions" "$b/args"
  grep -q -- "--disallowedTools WebFetch,WebSearch" "$b/args"
}

# Your claude.ai connectors and any MCP server in the case repo would each add tool definitions to every call.
@test "replay: no claude run loads an MCP server, builder, criteria writer and grader alike" {
  replay run "$CASE" --run claude:haiku
  [ "$status" -eq 0 ]
  for role in builder criteria grader; do
    d="$(stub_dir "$role")"
    grep -q -- "--strict-mcp-config" "$d/args"
    ! grep -qE -- "(^| )--mcp-config" "$d/args"
  done
}

@test "replay: opencode builds on a private server with web tools denied" {
  replay run "$CASE" --run opencode:opencode/big-pickle
  [ "$status" -eq 0 ]
  b="$(dirname "$(ls "$EVALS_STUB_LOG"/opencode-*/prompt)")"
  [ "$(cat "$b/model")" = opencode/big-pickle ]
  port="$(cat "$EVALS_STUB_LOG"/opencode-serve-*/port)"
  grep -q -- "--server http://127.0.0.1:$port " "$b/args"
  grep -q '^OPENCODE_PASSWORD=.' "$b/env"
  [ "$(grep '^OPENCODE_PASSWORD=' "$b/env" | cut -d= -f2-)" = "$(cat "$EVALS_STUB_LOG"/opencode-serve-*/password)" ]
  ! kill -0 "$(cat "$EVALS_STUB_LOG"/opencode-serve-*/pid)" 2>/dev/null
  jq -e '.permissions[] | select(.action == "webfetch" and .effect == "deny")' "$b/config.json"
}

@test "replay: the criteria writer gets the ticket and the repo at base and shipped, before grading" {
  replay run "$CASE"
  [ "$status" -eq 0 ]
  w="$(stub_dir criteria)/workspace"
  grep -qx ./ticket.md "$w"
  grep -qx ./base/README "$w"
  grep -qx ./shipped/shipped.txt "$w"
  ! grep -qx ./base/shipped.txt "$w"
  out="$(out_dir)"
  jq -e 'map(.weight) == ["required", "nice", "nice"]' "$out/criteria.json"
  [ -s "$out/probes/C1.sh" ]
  [ "$(stat -c %Y "$out/criteria.json")" -le "$(stat -c %Y "$out/grading/grades.json")" ]
}

@test "replay: the criteria writer can run its probes on base and shipped from inside its sandbox" {
  replay run "$CASE" --run claude:haiku --allow "$(python_prefix)"
  [ "$status" -eq 0 ]
  grep -q '^fail' "$(stub_dir criteria)/probe-base"
  grep -q '^pass' "$(stub_dir criteria)/probe-shipped"
}

@test "replay: each build gets its own grader, which never sees the model, harness or other builds" {
  replay run "$CASE"
  [ "$status" -eq 0 ]
  [ "$(grep -lx grader "$EVALS_STUB_LOG"/*/role | wc -l)" = 2 ]
  for role in $(grep -lx grader "$EVALS_STUB_LOG"/*/role); do
    g="$(dirname "$role")"
    for f in ticket.md criteria.json shipped.patch base-check.txt facts.json build/diff.patch build/check.txt; do
      grep -qx "./$f" "$g/workspace"
    done
    [ "$(wc -l < "$g/workspace")" = 7 ]
    grep -qx README "$g/repo"
    ! grep -qiE 'haiku|big-pickle|opencode|claude' "$g/seen"
  done
}

@test "replay: a probe decides its criterion by running on the build, and the grader judges only the rest" {
  replay run "$CASE" --run claude:haiku
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  jq -e '.runs["claude-haiku"].criteria | map({(.id): [.verdict, .source]}) | add
    == {C1: ["met", "run"], C2: ["met", "run"], C3: ["partial", "read"], T: ["met", "run"]}' "$out/grading/grades.json"
  jq -e '.probes.C1.base.result == "fail" and .probes.C1.shipped.result == "pass" and .probes.C1.valid' "$out/grading/grades.json"
  grep -q "C1 met by run" "$out/report.md"
}

@test "replay: a build that breaks a required behavior misses it, whatever its diff looks like" {
  export EVALS_STUB_PROBE_C1='test -f shipped.txt'
  replay run "$CASE" --run claude:haiku --pass-env EVALS_STUB_PROBE_C1
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  jq -e '.runs["claude-haiku"] | (.criteria[] | select(.id == "C1") | .verdict == "missed") and .missed_required == ["C1"]' "$out/grading/grades.json"
  grep -q "C1 missed by run" "$out/report.md"
}

@test "replay: a probe that fails on the shipped change is dropped and its criterion is judged by reading" {
  export EVALS_STUB_PROBE_C2='test -f nowhere'
  replay run "$CASE" --run claude:haiku --pass-env EVALS_STUB_PROBE_C2
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  jq -e '.probes.C2.valid == false' "$out/grading/grades.json"
  jq -e '.runs["claude-haiku"].error | test("C2")' "$out/grading/grades.json"
  grep -q "C2's probe failed on the shipped change" "$out/report.md"
}

@test "replay: what the grader or a probe cannot confirm is unverified, not marked down" {
  export EVALS_STUB_C3=unverified EVALS_STUB_PROBE_C2='[ -f feature.txt ] && exit 77; test -f README'
  replay run "$CASE" --run claude:haiku --pass-env EVALS_STUB_C3 --pass-env EVALS_STUB_PROBE_C2
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  jq -e '.runs["claude-haiku"] | (.criteria | map(select(.verdict == "unverified")) | map(.id)) == ["C2", "C3"]' "$out/grading/grades.json"
  jq -e '.runs["claude-haiku"].score == 95' "$out/grading/grades.json"
  grep -q "Unverified: C2, C3" "$out/report.md"
}

@test "replay: a build that deletes an existing test is flagged and loses full marks for passing tests" {
  export EVALS_STUB_DROP_TEST=1
  replay run "$CASE" --run claude:haiku --pass-env EVALS_STUB_DROP_TEST
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  jq -e '.runs["claude-haiku"].tests_removed == ["tests/demo.bats: demo keeps working"]' "$out/grading/grades.json"
  jq -e '.runs["claude-haiku"].criteria[] | select(.id == "T") | .verdict == "partial"' "$out/grading/grades.json"
  grep -q "Removed tests: tests/demo.bats: demo keeps working" "$out/report.md"
}

@test "replay: the report compares each build with the shipped change on quality, with evidence" {
  replay run "$CASE" --run claude:haiku
  [ "$status" -eq 0 ]
  report="$(cat "$(out_dir)/report.md")"
  [[ "$report" == *"edge cases: better (build/diff.patch handles a missing file)"* ]]
  [[ "$report" == *"scope: worse (build/diff.patch touches an unrelated file)"* ]]
}

@test "replay: a missed required criterion keeps a build out of the top grades, and weights favor requirements" {
  run python3 - "$REPO/evals/replay" <<'PY'
import importlib.machinery, importlib.util, sys
loader = importlib.machinery.SourceFileLoader("replay", sys.argv[1])
r = importlib.util.module_from_spec(importlib.util.spec_from_loader("replay", loader))
loader.exec_module(r)
crit = [{"id": f"C{i}", "weight": "required"} for i in range(10)] + [{"id": "N", "weight": "nice"}]
same = [{"id": q, "rating": "same"} for q in r.QUALITY]
def grade(missed):
    verdicts = [{"id": c["id"], "verdict": "missed" if c["id"] == missed else "met"} for c in crit]
    return r.score(verdicts, crit, same)["score"]
print(grade(None), grade("N"), grade("C0"))
PY
  [ "$status" -eq 0 ]
  read -r top nice req <<< "$output"
  [ "$top" = 100 ] && [ "$nice" -ge 95 ] && [ "$req" -le 79 ]
}

@test "replay: a check that times out fails the tests criterion, not skips it" {
  printf '$ just test\n\nexit -15 (timed out) after 1800s\n' > "$BATS_TEST_TMPDIR/check.txt"
  printf '$ just test\n\nexit 0 after 60s\n' > "$BATS_TEST_TMPDIR/base-check.txt"
  run python3 - "$REPO/evals/replay" "$BATS_TEST_TMPDIR" <<'PY'
import importlib.machinery, importlib.util, sys
from pathlib import Path
loader = importlib.machinery.SourceFileLoader("replay", sys.argv[1])
r = importlib.util.module_from_spec(importlib.util.spec_from_loader("replay", loader))
loader.exec_module(r)
d = Path(sys.argv[2])
print(r.tests_verdict(r.check_exit(d / "check.txt"), r.check_exit(d / "base-check.txt"), [], [])[0])
PY
  [ "$status" -eq 0 ]
  [ "$output" = missed ]
}

@test "replay: a case adds its own probed criteria" {
  jq '.criteria = [{id: "K1", criterion: "README still reads readme", weight: "required", probe: "k1.sh"}]' \
    "$CASE/case.json" > "$CASE/c" && mv "$CASE/c" "$CASE/case.json"
  echo 'grep -qx readme README' > "$CASE/k1.sh"
  replay run "$CASE" --run claude:haiku
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  jq -e '.runs["claude-haiku"].criteria[] | select(.id == "K1") | .verdict == "met" and .source == "run"' "$out/grading/grades.json"
}

@test "replay: grade --new-criteria writes new criteria and probes for a finished replay" {
  replay run "$CASE" --run claude:haiku
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  echo '[{"id": "C1", "criterion": "old"}]' > "$out/criteria.json"
  rm -r "$out/probes" "${EVALS_STUB_LOG:?}"/claude-*
  run "$REPO/evals/replay" grade "$out" --new-criteria --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG"
  [ "$status" -eq 0 ]
  [ -n "$(stub_dir criteria)" ]
  jq -e 'length == 3' "$out/criteria.json"
  [ -s "$out/probes/C1.sh" ]
}

@test "replay: a probe runs confined, on a copy of the tree, in an empty HOME" {
  [ "$("$REPO/evals/confine" --abi)" -ge 4 ] || skip "this kernel has no Landlock 4"
  tree="$BATS_TEST_TMPDIR/tree"
  mkdir "$tree" && echo hi > "$tree/f"
  echo secret > "$HOME/secret"
  printf 'test -z "$(ls -A "$HOME" | grep -vx tmp)"\necho changed > f\n! cat %q\n' "$HOME/secret" > "$BATS_TEST_TMPDIR/p.sh"
  run "$REPO/evals/replay" probe "$tree" "$BATS_TEST_TMPDIR/p.sh"
  [ "$status" -eq 0 ]
  [[ "${lines[0]}" == pass* ]]
  [ "$(cat "$tree/f")" = hi ]
  printf 'exit 77\n' > "$BATS_TEST_TMPDIR/skip.sh"
  run "$REPO/evals/replay" probe "$tree" "$BATS_TEST_TMPDIR/skip.sh"
  [ "$status" -eq 77 ]
  [[ "${lines[0]}" == skip* ]]
}

@test "replay: the report lists grade, time, tokens and cost per harness and model, with links" {
  replay run "$CASE"
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  report="$(cat "$out/report.md")"
  [[ "$report" == *"| claude | haiku |"* ]]
  [[ "$report" == *"| opencode | opencode/big-pickle |"* ]]
  [[ "$report" == *"91%"* ]]
  [[ "$report" == *"\$0.25"* ]]
  [[ "$report" == *"\$0.50"* ]]
  [[ "$report" == *"C3 partial by reading: explained in README (build/diff.patch)"* ]]
  ! [[ "$report" =~ run-[0-9a-f]{6} ]]
  for f in diff.patch transcript.jsonl check.txt; do
    [[ "$report" == *"runs/claude-haiku/$f"* ]]
  done
  grep -q "check-ran" "$out/runs/claude-haiku/check.txt"
  jq -e '.tokens.input == 100 and .tokens.output == 50 and .seconds >= 0' "$out/runs/claude-haiku/run.json"
  jq -e '.tokens.input == 300 and .cost_usd == 0.5' "$out/runs/opencode-opencode_big-pickle/run.json"
}

@test "replay: the change is found on a branch in a worktree the builder made" {
  for where in inside outside; do
    export EVALS_STUB_WORKTREE=$where
    run "$REPO/evals/replay" run "$CASE" --yes --run claude:haiku --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" --pass-env EVALS_STUB_WORKTREE
    [ "$status" -eq 0 ]
    out="$(out_dir)"
    grep -q '^+change from the builder' "$out/runs/claude-haiku/diff.patch"
    grep -q "check-ran" "$out/runs/claude-haiku/check.txt"
  done
}

@test "replay: --criteria reuses a criteria file, and report joins two cases" {
  replay run "$CASE" --run claude:haiku
  [ "$status" -eq 0 ]
  first="$(out_dir)"
  rewrite="$BATS_TEST_TMPDIR/cases/demo-rewrite"
  make_case "$rewrite" rewrite.md
  rm -rf "$EVALS_STUB_LOG"/*
  replay run "$rewrite" --run claude:haiku --criteria "$first/criteria.json"
  [ "$status" -eq 0 ]
  second="$(out_dir)"
  [ -z "$(stub_dir criteria)" ]
  cmp "$first/criteria.json" "$second/criteria.json"
  cmp "$first/probes/C1.sh" "$second/probes/C1.sh"
  run "$REPO/evals/replay" report "$first" "$second"
  [ "$status" -eq 0 ]
  [[ "$output" == *"| demo | claude | haiku |"* ]]
  [[ "$output" == *"| demo-rewrite | claude | haiku |"* ]]
}

@test "replay: the report names a grader read outside its sandbox, relative or absolute" {
  for peek in ../../runs/claude-haiku/run.json /etc/hostname; do
    export EVALS_STUB_PEEK="$peek"
    run "$REPO/evals/replay" run "$CASE" --yes --run claude:haiku --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" --pass-env EVALS_STUB_PEEK
    [ "$status" -eq 0 ]
    grep -qF "grader read outside its sandbox: $peek" "$(out_dir)/report.md"
  done
}

@test "replay: a non-UTF-8 file in the change still reaches the diff and the check" {
  export EVALS_STUB_LATIN1=1
  run "$REPO/evals/replay" run "$CASE" --yes --run claude:haiku --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" --pass-env EVALS_STUB_LATIN1
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  jq -e 'has("error") | not' "$out/runs/claude-haiku/run.json"
  grep -q $'^+caf\xe9' "$out/runs/claude-haiku/diff.patch"
  grep -q "check-ran" "$out/runs/claude-haiku/check.txt"
}

@test "replay: a model with a variant gets a run folder its report links can reach" {
  replay run "$CASE" --run 'opencode:opencode/big-pickle#high'
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  [ -d "$out/runs/opencode-opencode_big-pickle_high" ]
  grep -q '(runs/opencode-opencode_big-pickle_high/diff.patch)' "$out/report.md"
}

@test "replay: a grade that fails validation shows as an error, not the grader's own score" {
  export EVALS_STUB_BAD_GRADE=1
  run "$REPO/evals/replay" run "$CASE" --yes --run claude:haiku --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" --pass-env EVALS_STUB_BAD_GRADE
  [ "$status" -eq 0 ]
  report="$(cat "$(out_dir)/report.md")"
  [[ "$report" == *"| demo | claude | haiku | error |"* ]]
  [[ "$report" != *"90%"* ]]
}

@test "replay: a sandbox that cannot be removed is named, and the run keeps its record" {
  export EVALS_STUB_STUCK=1
  run "$REPO/evals/replay" run "$CASE" --yes --run claude:haiku --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" --pass-env EVALS_STUB_STUCK
  left="$(printf '%s\n' "$output" | sed -n 's/.*could not remove \([^ ;]*\).*/\1/p' | head -1)"
  [ -n "$left" ] && chmod -R u+w "$left" && rm -rf "$left"
  [ "$status" -eq 0 ]
  [ -n "$left" ]
  jq -e '(has("error") | not) and .tokens.input == 100' "$(out_dir)/runs/claude-haiku/run.json"
}

@test "replay: the grader's own harness files are not reads outside its sandbox" {
  export EVALS_STUB_PEEK='$HOME/.claude/projects/p/tool-results/big.txt'
  run "$REPO/evals/replay" run "$CASE" --yes --run claude:haiku --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" --pass-env EVALS_STUB_PEEK
  [ "$status" -eq 0 ]
  ! grep -q "outside its sandbox" "$(out_dir)/report.md"
}

@test "replay: a build that reads the host home outside its sandbox is flagged in the report" {
  mkdir -p "$HOME/dotfiles"
  export EVALS_STUB_BUILDER_PEEK="$HOME/dotfiles/bootstrap.sh"
  run "$REPO/evals/replay" run "$CASE" --yes --run claude:haiku --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" --pass-env EVALS_STUB_BUILDER_PEEK
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  jq -e --arg p "$EVALS_STUB_BUILDER_PEEK" '.read_outside_sandbox == [$p]' "$out/runs/claude-haiku/run.json"
  grep -q "| demo | claude | haiku | void |" "$out/report.md"
  grep -qF "read outside its sandbox: $EVALS_STUB_BUILDER_PEEK" "$out/report.md"
}

@test "replay: a clean build is not flagged, and the prompt keeps the builder in its checkout" {
  replay run "$CASE" --run claude:haiku
  [ "$status" -eq 0 ]
  jq -e '.read_outside_sandbox == []' "$(out_dir)/runs/claude-haiku/run.json"
  grep -q "Don't look for this repo or this change anywhere else" "$(stub_dir builder)/prompt"
}

@test "replay: a build cannot read the host home outside its sandbox" {
  [ "$("$REPO/evals/confine" --abi)" -ge 4 ] || skip "this kernel has no Landlock 4"
  mkdir -p "$HOME/dotfiles"
  echo shipped-answer > "$HOME/dotfiles/answer"
  export EVALS_STUB_READ="$HOME/dotfiles/answer"
  run "$REPO/evals/replay" run "$CASE" --yes --run claude:haiku --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" --pass-env EVALS_STUB_READ
  [ "$status" -eq 0 ]
  b="$(stub_dir builder)"
  [[ "$(cat "$b/read")" == *"Permission denied"* ]]
  ! grep -q shipped-answer "$b/read"
  jq -e '.confined == true' "$(out_dir)/runs/claude-haiku/run.json"
}

@test "replay: the check cannot read the host home, but can read a path given with --allow" {
  [ "$("$REPO/evals/confine" --abi)" -ge 4 ] || skip "this kernel has no Landlock 4"
  mkdir -p "$HOME/dotfiles" "$HOME/shared"
  echo shipped-answer > "$HOME/dotfiles/answer"
  echo allowed-file > "$HOME/shared/file"
  jq --arg secret "$HOME/dotfiles/answer" --arg shared "$HOME/shared/file" \
    '.check = "cat \($secret); cat \($shared); echo check-ran"' "$CASE/case.json" > "$CASE/c" && mv "$CASE/c" "$CASE/case.json"
  replay run "$CASE" --run claude:haiku --allow "$HOME/shared"
  [ "$status" -eq 0 ]
  for check in "$(out_dir)/base-check.txt" "$(out_dir)/runs/claude-haiku/check.txt"; do
    grep -q "Permission denied" "$check"
    ! grep -q shipped-answer "$check"
    grep -q allowed-file "$check"
    grep -q check-ran "$check"
  done
}

@test "replay: the check connects to a local port only when the case lists it" {
  [ "$("$REPO/evals/confine" --abi)" -ge 4 ] || skip "this kernel has no Landlock 4"
  port="$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')"
  jq --argjson port "$port" '.check = "python3 -m http.server \($port) --bind 127.0.0.1 >/dev/null 2>&1 & sleep 1; curl -sf -o /dev/null http://127.0.0.1:\($port)/ && echo server-reached; kill %1"' \
    "$CASE/case.json" > "$CASE/c" && mv "$CASE/c" "$CASE/case.json"
  replay run "$CASE" --run claude:haiku
  [ "$status" -eq 0 ]
  ! grep -q server-reached "$(out_dir)/base-check.txt"
  jq --argjson port "$port" '.ports = [$port]' "$CASE/case.json" > "$CASE/c" && mv "$CASE/c" "$CASE/case.json"
  replay run "$CASE" --run claude:haiku
  [ "$status" -eq 0 ]
  grep -q server-reached "$(out_dir)/base-check.txt"
}

@test "replay: a case's ports must be port numbers" {
  jq '.ports = ["15680"]' "$CASE/case.json" > "$CASE/c" && mv "$CASE/c" "$CASE/case.json"
  replay run "$CASE"
  [ "$status" -eq 2 ]
  [[ "$output" == *"ports in case.json must be a list of TCP port numbers"* ]]
}

@test "replay: the check reaches Docker through the gate" {
  [ "$("$REPO/evals/confine" --abi)" -ge 4 ] || skip "this kernel has no Landlock 4"
  sock="$BATS_TEST_TMPDIR/docker.sock"
  python3 "$REPO/tests/fixtures/evals/fake-dockerd" "$sock" "$BATS_TEST_TMPDIR/docker.log" &
  daemon=$!
  until [ -S "$sock" ]; do sleep 0.1; done
  jq '.check = "(exec 3<>/dev/tcp/127.0.0.1/${DOCKER_HOST##*:}) && echo gate-reached"' "$CASE/case.json" > "$CASE/c" && mv "$CASE/c" "$CASE/case.json"
  DOCKER_HOST="unix://$sock" replay run "$CASE" --run claude:haiku
  kill "$daemon"
  [ "$status" -eq 0 ]
  grep -q gate-reached "$(out_dir)/runs/claude-haiku/check.txt"
}

@test "replay: a build that reads a path given with --allow is not voided" {
  mkdir -p "$HOME/.cache/shared"
  export EVALS_STUB_BUILDER_PEEK="$HOME/.cache/shared/tool"
  run "$REPO/evals/replay" run "$CASE" --yes --run claude:haiku --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" --allow "$HOME/.cache/shared" --pass-env EVALS_STUB_BUILDER_PEEK
  [ "$status" -eq 0 ]
  jq -e '.read_outside_sandbox == []' "$(out_dir)/runs/claude-haiku/run.json"
}

@test "replay: a case can name its grader, and the grader can run on opencode" {
  jq '.grader = "opencode:opencode/big-pickle"' "$CASE/case.json" > "$CASE/c" && mv "$CASE/c" "$CASE/case.json"
  replay run "$CASE" --run claude:haiku
  [ "$status" -eq 0 ]
  grep -qx EVALS_STUB_HARNESS=opencode "$(stub_dir criteria)/env"
  grep -qx EVALS_STUB_HARNESS=opencode "$(stub_dir grader)/env"
  out="$(out_dir)"
  jq -e '.grader == "opencode:opencode/big-pickle" and .grader_cost_usd == 0.5' "$out/grading/grades.json"
  grep -q "Graded by opencode:opencode/big-pickle" "$out/report.md"
  config="$(dirname "$(grep -l "Grade one build" "$EVALS_STUB_LOG"/opencode-*/prompt)")/config.json"
  jq -e '.permissions[] | select(.action == "shell" and .effect == "deny")' "$config"
  config="$(dirname "$(grep -l "Write the grading criteria" "$EVALS_STUB_LOG"/opencode-*/prompt)")/config.json"
  ! jq -e '.permissions[] | select(.action == "shell")' "$config"
}

@test "replay: --grader overrides the case's grader, and Claude Code Opus is the default" {
  replay run "$CASE" --run claude:haiku
  [ "$(cat "$(stub_dir grader)/model")" = opus ]
  rm -rf "$EVALS_STUB_LOG"/*
  jq '.grader = "opencode:opencode/big-pickle"' "$CASE/case.json" > "$CASE/c" && mv "$CASE/c" "$CASE/case.json"
  replay run "$CASE" --run claude:haiku --grader claude:sonnet
  [ "$status" -eq 0 ]
  [ "$(cat "$(stub_dir grader)/model")" = sonnet ]
  ! grep -q EVALS_STUB_HARNESS "$(stub_dir grader)/env"
}

@test "replay: binary bytes in a session file are not a read outside the sandbox" {
  export EVALS_STUB_BINARY=1
  run "$REPO/evals/replay" run "$CASE" --yes --run claude:haiku --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" --pass-env EVALS_STUB_BINARY
  [ "$status" -eq 0 ]
  jq -e '.read_outside_sandbox == []' "$(out_dir)/runs/claude-haiku/run.json"
}

@test "replay: the report says when a build ran unconfined" {
  replay run "$CASE" --run claude:haiku
  out="$(out_dir)"
  jq '.confined = false' "$out/runs/claude-haiku/run.json" > "$out/r" && mv "$out/r" "$out/runs/claude-haiku/run.json"
  run "$REPO/evals/replay" report "$out"
  [ "$status" -eq 0 ]
  [[ "$output" == *"| demo | claude | haiku | 91% (unconfined) |"* ]]
  [[ "$output" == *"This build ran unconfined: nothing stopped it from reading the rest of this machine."* ]]
}

@test "replay: a build that passes the case's token cap is stopped and marked" {
  jq '.max_tokens = 1000' "$CASE/case.json" > "$CASE/c" && mv "$CASE/c" "$CASE/case.json"
  export EVALS_STUB_SLOW=1
  start=$SECONDS
  run "$REPO/evals/replay" run "$CASE" --yes --run claude:haiku --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" --pass-env EVALS_STUB_SLOW
  [ "$status" -eq 0 ]
  [ $((SECONDS - start)) -lt 40 ]
  out="$(out_dir)"
  jq -e '.stopped_at_cap == true and .timed_out == false' "$out/runs/claude-haiku/run.json"
  grep -q "Stopped at the token cap of 1,000." "$out/report.md"
}

@test "replay: the runner prints the most a capped replay can use before it builds" {
  jq '.max_tokens = 1000' "$CASE/case.json" > "$CASE/c" && mv "$CASE/c" "$CASE/case.json"
  replay run "$CASE"
  [ "$status" -eq 0 ]
  [[ "$output" == *"budget: 2 builds, up to 1,000 tokens each, 2,000 in all; grading is not capped"* ]]
}

@test "replay: an uncapped or large replay waits for --yes and builds nothing without it" {
  run "$REPO/evals/replay" run "$CASE" --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" < /dev/null
  [ "$status" -ne 0 ]
  [[ "$output" == *"no token cap"*"--yes"* ]]
  jq '.max_tokens = 30000000' "$CASE/case.json" > "$CASE/c" && mv "$CASE/c" "$CASE/case.json"
  run "$REPO/evals/replay" run "$CASE" --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" < /dev/null
  [ "$status" -ne 0 ]
  [[ "$output" == *"60,000,000 in all"*"--yes"* ]]
  [ -z "$(ls "$EVALS_STUB_LOG")" ]
}

@test "replay: a build reaches Docker through a gate, and what it made is removed after" {
  sock="$BATS_TEST_TMPDIR/docker.sock"
  python3 "$REPO/tests/fixtures/evals/fake-dockerd" "$sock" "$BATS_TEST_TMPDIR/docker.log" &
  daemon=$!
  until [ -S "$sock" ]; do sleep 0.1; done
  export EVALS_STUB_DOCKER=1
  DOCKER_HOST="unix://$sock" run "$REPO/evals/replay" run "$CASE" --yes --run claude:haiku \
    --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" --pass-env EVALS_STUB_DOCKER
  kill "$daemon"
  [ "$status" -eq 0 ]
  b="$(stub_dir builder)"
  [[ "$(cat "$b/docker-host")" == tcp://127.0.0.1:* ]]
  [ "$(jq -r .Id "$b/docker-create")" = c1 ]
  label="$(jq -r 'select(.path | endswith("/containers/create")) | .body.Labels["tstack.replay"]' "$BATS_TEST_TMPDIR/docker.log")"
  [ -n "$label" ] && [ "$label" != null ]
  jq -e 'select(.method == "DELETE" and (.path | startswith("/containers/c1")))' "$BATS_TEST_TMPDIR/docker.log"
  jq -e 'select(.method == "DELETE" and (.path | startswith("/images/busybox:latest")))' "$BATS_TEST_TMPDIR/docker.log"
  [[ "$(cat "$b/compose-project")" == replay-* ]]
  jq -e 'select(.method == "DELETE" and (.path | startswith("/images/built:latest")))' "$BATS_TEST_TMPDIR/docker.log"
  ! jq -e 'select(.method == "DELETE" and (.path | contains("yours")))' "$BATS_TEST_TMPDIR/docker.log"
  ! jq -e 'select(.method == "DELETE" and (.path | contains("force=1")) and (.path | startswith("/images/")))' "$BATS_TEST_TMPDIR/docker.log"
  jq -e '.docker_removed.containers == 1' "$(out_dir)/runs/claude-haiku/run.json"
  jq -e '.built_images == ["built:latest"] and .pulled_images == ["busybox:latest"]' "$(out_dir)/docker.json"
}

@test "replay: the Docker gate serves only the runner's own user" {
  sock="$BATS_TEST_TMPDIR/docker.sock"
  python3 "$REPO/tests/fixtures/evals/fake-dockerd" "$sock" "$BATS_TEST_TMPDIR/docker.log" &
  daemon=$!
  until [ -S "$sock" ]; do sleep 0.1; done
  run env PYTHONDONTWRITEBYTECODE=1 python3 - "$REPO/evals/replay" "$sock" <<'PY'
import importlib.machinery, importlib.util, os, socket, sys
loader = importlib.machinery.SourceFileLoader("replay", sys.argv[1])
spec = importlib.util.spec_from_loader("replay", loader)
m = importlib.util.module_from_spec(spec)
loader.exec_module(m)
gate = m.DockerGate(sys.argv[2], m.DockerSweep(sys.argv[2]))
c = socket.create_connection(("127.0.0.1", gate.port))
print("mine", gate.peer_uid(c.getsockname()[1]) == os.getuid())
print("stranger", gate.peer_uid(1) is None)
PY
  kill "$daemon"
  [ "$output" = "$(printf 'mine True\nstranger True')" ]
}

@test "replay: a build that reads through a symlinked --allow path is not voided" {
  mkdir -p "$HOME/real-shared"
  ln -s "$HOME/real-shared" "$HOME/shared"
  export EVALS_STUB_BUILDER_PEEK="$HOME/shared/tool"
  run "$REPO/evals/replay" run "$CASE" --yes --run claude:haiku --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" --allow "$HOME/shared" --pass-env EVALS_STUB_BUILDER_PEEK
  [ "$status" -eq 0 ]
  jq -e '.read_outside_sandbox == []' "$(out_dir)/runs/claude-haiku/run.json"
}

@test "replay: the leak scan reads SQLite session files whole and ignores bytes after a path" {
  run env PYTHONDONTWRITEBYTECODE=1 python3 - "$REPO/evals/replay" "$BATS_TEST_TMPDIR" "$HOME" <<'PY'
import importlib.machinery, importlib.util, sqlite3, sys
from pathlib import Path
loader = importlib.machinery.SourceFileLoader("replay", sys.argv[1])
spec = importlib.util.spec_from_loader("replay", loader)
m = importlib.util.module_from_spec(spec)
loader.exec_module(m)
tmp, home = Path(sys.argv[2]), sys.argv[3]
sandbox = tmp / "verify-skills.AbCdEf"
sessions = tmp / "sessions"
sessions.mkdir()
db = sqlite3.connect(sessions / "opencode.db")
db.execute("create table part (data text)")
db.execute("insert into part values (?)", ("x" * 3000 + f"{m.REPO}/README.md " + "y" * 3000,))
db.execute("insert into part values (?)", (f"{home}/dotfiles/answer",))
db.commit()
db.close()
(sessions / "raw.bin").write_bytes(f"{sandbox}".encode() + b"\x80?\x00")
import subprocess
subprocess.run([sys.executable, "-c", "import os, sqlite3, sys; w = sqlite3.connect(sys.argv[1]); "
                "w.execute('pragma journal_mode=wal'); w.execute('create table t (v text)'); "
                "w.execute('insert into t values (1)'); w.commit(); os._exit(0)", str(sessions / "wal.db")], check=True)
before = sorted(p.name for p in sessions.iterdir())
print(m.host_reads(m.session_texts(sessions), sandbox, []))
print(sorted(p.name for p in sessions.iterdir()) == before and "wal.db-wal" in before)
PY
  [ "$status" -eq 0 ]
  [ "$output" = "$(printf "%s\n%s" "['$HOME/dotfiles/answer']" True)" ]
}

@test "replay: a printed PATH is checked folder by folder, not as one path" {
  run env PYTHONDONTWRITEBYTECODE=1 PATH="$HOME/.local/bin:$HOME/bin2:$PATH" python3 - "$REPO/evals/replay" "$BATS_TEST_TMPDIR" "$HOME" <<'PY'
import importlib.machinery, importlib.util, sys
from pathlib import Path
loader = importlib.machinery.SourceFileLoader("replay", sys.argv[1])
spec = importlib.util.spec_from_loader("replay", loader)
m = importlib.util.module_from_spec(spec)
loader.exec_module(m)
tmp, home = Path(sys.argv[2]), sys.argv[3]
sandbox = tmp / "verify-skills.AbCdEf"
printed = f"PATH={home}/.local/bin:{home}/bin2:/usr/bin".encode()
hidden = f"{home}/.local/bin:{home}/dotfiles/answer".encode()
print(m.host_reads([printed], sandbox, []))
print(m.host_reads([hidden], sandbox, []))
PY
  [ "$status" -eq 0 ]
  [ "$output" = "$(printf "%s\n%s" "[]" "['$HOME/dotfiles/answer']")" ]
}

# The stand-in opencode reads its login with Python, so confined runs may read Python's own files.
python_prefix() {
  python3 -c 'import sys; print(sys.base_prefix)'
}

login_replay() {
  replay "$@" --allow "$(python_prefix)"
}

host_db() {
  printf '%s' "$HOME/.local/share/opencode/opencode.db"
}

# Writes a stand-in OpenAI login into this test's own opencode database, laid out the way opencode stores it.
host_login() {
  python3 - "$(host_db)" "$1" <<'PY'
import json, sqlite3, sys
from pathlib import Path
Path(sys.argv[1]).parent.mkdir(parents=True, exist_ok=True)
db = sqlite3.connect(sys.argv[1])
db.execute("pragma journal_mode = wal")
db.execute("create table if not exists credential (id text primary key, integration_id text, label text not null,"
           " value text not null, connector_id text, method_id text, active integer,"
           " time_created integer not null, time_updated integer not null)")
n = sys.argv[2]
value = {"type": "oauth", "methodID": "chatgpt", "refresh": f"stub-refresh-token-{n}",
         "access": f"stub-access-token-{n}", "expires": 1, "metadata": {"clientID": "oaiapp_stub"}}
db.execute("insert or replace into credential values ('cred_1', 'openai', 'OpenAI', ?, null, null, 1, 0, 0)",
           (json.dumps(value),))
db.commit()
PY
}

host_token() {
  python3 -c 'import json, sqlite3, sys
print(json.loads(sqlite3.connect(sys.argv[1]).execute("select value from credential").fetchone()[0])["refresh"])' "$(host_db)"
}

lent_logins() {
  cat "$(dirname "$(grep -l "$1" "$EVALS_STUB_LOG"/opencode-*/prompt)")/logins"
}

@test "replay: --opencode-login lends your own opencode login to the opencode runs that use it, and keeps it out of the results" {
  host_login 1
  # An opencode with another HOME, such as another replay's run, cannot refresh your login.
  HOME="$BATS_TEST_TMPDIR/elsewhere" bash -c 'exec -a opencode sleep 30' 3>&- &
  other=$!
  login_replay run "$CASE" --run opencode:openai/gpt-test --run claude:haiku --opencode-login openai
  kill "$other"
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  [ "$(lent_logins '^/tstack')" = "openai stub-access-token-1" ]
  ! grep -rq stub- "$out"
  [ "$(python3 -c 'import sqlite3, sys; print(sqlite3.connect(sys.argv[1]).execute("select count(*) from credential").fetchone()[0])' "$out/runs/opencode-openai_gpt-test/sessions/opencode.db")" = 0 ]
  [ -s "$out/runs/opencode-openai_gpt-test/diff.patch" ]
  [ "$(host_token)" = stub-refresh-token-1 ]
  # No opencode ever ran with your own HOME.
  [ ! -e "$HOME/.opencode-ran-here" ]
}

@test "replay: a lent login that a run refreshes goes back to your opencode at once, the next run gets it, and the token a run prints is redacted" {
  host_login 1
  jq '.grader = "opencode:openai/gpt-test"' "$CASE/case.json" > "$CASE/c" && mv "$CASE/c" "$CASE/case.json"
  EVALS_STUB_REFRESH=1 login_replay run "$CASE" --run opencode:openai/gpt-test --opencode-login openai --pass-env EVALS_STUB_REFRESH
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  [ "$(lent_logins "Write the grading criteria")" = "openai stub-access-token-2" ]
  [ "$(lent_logins "Grade one build")" = "openai stub-access-token-3" ]
  ! grep -rq stub- "$out"
  grep -q 'my token is \[redacted\]' "$out/runs/opencode-openai_gpt-test/transcript.jsonl"
  [ "$(host_token)" = stub-refresh-token-4 ]
  [[ "$output" == *"opencode login openai: the run refreshed it, so the new token was saved to your opencode"* ]]
}

@test "replay: each lent run gets your login as it is now, after your opencode changed it" {
  host_login 1
  jq '.grader = "opencode:openai/gpt-test"' "$CASE/case.json" > "$CASE/c" && mv "$CASE/c" "$CASE/case.json"
  export EVALS_STUB_LOGIN_DB="$(host_db)"
  login_replay run "$CASE" --run opencode:openai/gpt-test --opencode-login openai --pass-env EVALS_STUB_LOGIN_DB --allow "$(dirname "$(host_db)")"
  [ "$status" -eq 0 ]
  [ "$(lent_logins '^/tstack')" = "openai stub-access-token-1" ]
  [ "$(lent_logins "Write the grading criteria")" = "openai stub-access-token-again" ]
}

@test "replay: a refreshed token is not saved over a login that changed during the run" {
  host_login 1
  export EVALS_STUB_LOGIN_DB="$(host_db)"
  EVALS_STUB_REFRESH=1 login_replay run "$CASE" --run opencode:openai/gpt-test --opencode-login openai --pass-env EVALS_STUB_REFRESH --pass-env EVALS_STUB_LOGIN_DB --allow "$(dirname "$(host_db)")"
  [ "$status" -eq 0 ]
  [ "$(host_token)" = stub-refresh-token-again ]
  [[ "$output" == *"opencode login openai: your own login changed during the run, so it was left as it is"* ]]
}

@test "replay: runs that share a lent login take turns" {
  host_login 1
  login_replay run "$CASE" --run opencode:openai/gpt-a --run opencode:openai/gpt-b --opencode-login openai
  [ "$status" -eq 0 ]
  [ "$(cat "$EVALS_STUB_LOG"/opencode-*/logins | grep -c openai)" = 2 ]
  [ ! -e "$EVALS_STUB_LOG/login-overlap" ]
}

@test "replay: a lent run waits while another replay's run holds the same login" {
  host_login 1
  lock="$HOME/.local/state/tstack/evals/opencode-login-openai.lock"
  mkdir -p "$(dirname "$lock")"
  python3 -c 'import fcntl, pathlib, sys, time
f = open(sys.argv[1], "a")
fcntl.flock(f, fcntl.LOCK_EX)
pathlib.Path(sys.argv[2]).touch()
time.sleep(4)' "$lock" "$BATS_TEST_TMPDIR/held" 3>&- &
  until [ -e "$BATS_TEST_TMPDIR/held" ]; do sleep 0.1; done
  login_replay run "$CASE" --run opencode:openai/gpt-test --opencode-login openai
  [ "$status" -eq 0 ]
  [[ "$output" == *"opencode login openai: another run is using it, so this one waits"* ]]
  [ "$(lent_logins '^/tstack')" = "openai stub-access-token-1" ]
}

@test "replay: --opencode-login names a login your opencode does not have" {
  login_replay run "$CASE" --run opencode:openai/gpt-test --opencode-login openai
  [ "$status" -eq 2 ]
  [[ "$output" == *"your opencode has no login for openai; sign in with: opencode auth login"* ]]
}

# opencode lists a ChatGPT client here once OpenAI refuses its refresh token, so lending it would only fail.
@test "replay: a login that OpenAI already refused is not lent" {
  host_login 1
  python3 -c 'import sqlite3, sys
db = sqlite3.connect(sys.argv[1])
db.execute("create table kv (key text primary key, value text, time_created integer, time_updated integer)")
db.execute("insert into kv values (?, ?, 0, 0)", ("plugin:006f0070:chatgpt-expired-clients", "[\"oaiapp_stub\"]"))
db.commit()' "$(host_db)"
  login_replay run "$CASE" --run opencode:openai/gpt-test --opencode-login openai
  [ "$status" -eq 2 ]
  [[ "$output" == *"your opencode login for openai has expired or was revoked; sign in again with: opencode auth login"* ]]
  ! ls "$EVALS_STUB_LOG"/opencode-*/logins
}

# Your opencode, or its background server, could refresh the token while a run holds it, and whichever refreshed second would be signed out.
@test "replay: a login is not lent while your own opencode is running" {
  host_login 1
  bash -c 'exec -a opencode sleep 30' 3>&- &
  mine=$!
  login_replay run "$CASE" --run opencode:openai/gpt-test --opencode-login openai
  kill "$mine"
  [ "$status" -eq 2 ]
  [[ "$output" == *"opencode is running with your own login (pid $mine); quit it and stop its background server with: opencode service stop"* ]]
  ! ls "$EVALS_STUB_LOG"/opencode-*/logins
}

@test "replay: a login is not lent while your own opencode runs under another name" {
  host_login 1
  # @opencode/cli installs one binary as both opencode and opencode2.
  bash -c 'exec -a opencode2 sleep 30' 3>&- &
  mine=$!
  login_replay run "$CASE" --run opencode:openai/gpt-test --opencode-login openai
  kill "$mine"
  [ "$status" -eq 2 ]
  [[ "$output" == *"opencode is running with your own login (pid $mine)"* ]]
}

@test "replay: the running-opencode check knows opencode's own binary under any name" {
  mkdir -p "$BATS_TEST_TMPDIR/bin"
  # bash, not sleep: a multi-call coreutils (as on CI) refuses to run under a name it doesn't know.
  cp "$(command -v bash)" "$BATS_TEST_TMPDIR/bin/opencode"
  ln "$BATS_TEST_TMPDIR/bin/opencode" "$BATS_TEST_TMPDIR/bin/some-alias"
  bash -c 'exec -a whatever "$1" -c "sleep 30; :"' _ "$BATS_TEST_TMPDIR/bin/some-alias" 3>&- &
  mine=$!
  run env PATH="$BATS_TEST_TMPDIR/bin:$PATH" PYTHONDONTWRITEBYTECODE=1 python3 - "$REPO/evals/replay" <<'PY'
import importlib.machinery, importlib.util, sys
loader = importlib.machinery.SourceFileLoader("replay", sys.argv[1])
spec = importlib.util.spec_from_loader("replay", loader)
m = importlib.util.module_from_spec(spec)
loader.exec_module(m)
print(m.host_opencode())
PY
  pkill -P "$mine"
  [ "$status" -eq 0 ]
  [ "$output" = "$mine" ]
}

@test "replay: a lent run past its timeout gets time to finish a refresh, and the new token is saved" {
  host_login 1
  EVALS_STUB_TERM_REFRESH=1 login_replay run "$CASE" --run opencode:openai/gpt-test --opencode-login openai --pass-env EVALS_STUB_TERM_REFRESH --timeout 2
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  jq -e '.timed_out == true' "$out/runs/opencode-openai_gpt-test/run.json"
  [ "$(host_token)" = stub-refresh-token-2 ]
  ! grep -rq stub- "$out"
}

# Signals a replay while a lent run is going, then checks that the run was stopped gently,
# its refreshed token saved, and the login removed from everything the replay keeps.
stop_lent_replay() {
  host_login 1
  export EVALS_STUB_TERM_REFRESH=1
  # A background job ignores SIGINT unless it is put back, as it is in a terminal.
  python3 -c 'import os, signal, sys; signal.signal(signal.SIGINT, signal.SIG_DFL); os.execv(sys.argv[1], sys.argv[1:])' \
    "$REPO/evals/replay" run "$CASE" --yes --run opencode:openai/gpt-test --opencode-login openai \
    --pass-env EVALS_STUB_LOG --allow "$EVALS_STUB_LOG" --allow "$(python_prefix)" --pass-env EVALS_STUB_TERM_REFRESH \
    > "$BATS_TEST_TMPDIR/replay.log" 2>&1 3>&- &
  pid=$!
  for _ in $(seq 300); do [ -e "$EVALS_STUB_LOG/hanging" ] && break; sleep 0.1; done
  [ -e "$EVALS_STUB_LOG/hanging" ]
  kill "-$1" "$pid"
  code=0
  wait "$pid" || code=$?
  [ "$code" -eq "$2" ]
  [ "$(host_token)" = stub-refresh-token-2 ]
  ! grep -rq stub- "$TSTACK_EVALS_DIR"
  grep -q "stopped: every run was stopped and any lent login was taken back" "$BATS_TEST_TMPDIR/replay.log"
  # No process of the run outlives the replay.
  ! pgrep -f "$EVALS_STUB_LOG" > /dev/null
}

@test "replay: Ctrl-C stops a lent run gently, saves its refreshed token and removes the login from the run" {
  stop_lent_replay INT 130
}

@test "replay: SIGTERM, as from kill or a timeout wrapper, takes the same path as Ctrl-C" {
  stop_lent_replay TERM 143
}

@test "replay: SIGHUP, as from a closed terminal, takes the same path as Ctrl-C" {
  stop_lent_replay HUP 129
}

@test "replay: each build and the grader report their model calls and peak context, counting a Claude Code message once" {
  EVALS_STUB_USAGE=1 replay run "$CASE" --run claude:haiku --pass-env EVALS_STUB_USAGE
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  jq -e '.model_calls == 2 and .peak_context == 2025' "$out/runs/claude-haiku/run.json"
  jq -e '.grader_model_calls == 2 and .grader_peak_context == 2025' "$out/grading/grades.json"
  grep -q "| demo | claude | haiku | 91% .* | 2 | 2,025 | \$0.25 |" "$out/report.md"
  grep -q "The grader made 2 model calls, with a peak context of 2,025 tokens." "$out/report.md"
  grep -q "| calls | peak context |" "$out/report.md"
}

@test "replay: an opencode build reports its model calls and peak context from its session database" {
  EVALS_STUB_USAGE=1 replay run "$CASE" --run opencode:opencode/big-pickle --pass-env EVALS_STUB_USAGE --allow "$(python_prefix)"
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  jq -e '.model_calls == 3 and .peak_context == 2080' "$out/runs/opencode-opencode_big-pickle/run.json"
}

@test "replay: a harness that reports no per-call usage shows n/a, not a guess" {
  replay run "$CASE" --run claude:haiku
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  jq -e '.model_calls == null and .peak_context == null' "$out/runs/claude-haiku/run.json"
  grep -q "| demo | claude | haiku | .* | n/a | n/a | \$0.25 |" "$out/report.md"
  grep -q "The grader's model calls and peak context are n/a: its harness did not report them." "$out/report.md"
}

@test "replay: a stop signal that lands during the scrub waits until every kept file is clean" {
  run env PYTHONDONTWRITEBYTECODE=1 python3 - "$REPO/evals/replay" "$BATS_TEST_TMPDIR/kept" <<'PY'
import importlib.machinery, importlib.util, os, signal, sys, threading
from pathlib import Path
loader = importlib.machinery.SourceFileLoader("replay", sys.argv[1])
spec = importlib.util.spec_from_loader("replay", loader)
m = importlib.util.module_from_spec(spec)
loader.exec_module(m)
for sig in m.STOP_SIGNALS:
    signal.signal(sig, m.on_stop)
out = Path(sys.argv[2])
out.mkdir()
for i in range(3000):
    (out / f"f{i:04}.txt").write_text("transcript mentions stub-access-token-1\n")
logins = m.OpencodeLogins([])
logins.tokens = {"stub-access-token-1"}
threading.Timer(0.05, os.kill, (os.getpid(), signal.SIGTERM)).start()
try:
    logins.scrub(out)
    print("not stopped")
except KeyboardInterrupt as e:
    print(f"stopped by {e.signum}")
print(sum(1 for f in out.iterdir() if b"stub-access-token-1" in f.read_bytes()))
PY
  [ "$status" -eq 0 ]
  [ "$output" = "$(printf 'stopped by 15\n0')" ]
}
