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
  git -C "$SRC" add README && git -C "$SRC" commit -qm base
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

@test "replay: criteria come from the ticket alone, before grading" {
  replay run "$CASE"
  [ "$status" -eq 0 ]
  [ "$(cat "$(stub_dir criteria)/workspace")" = ticket.md ]
  out="$(out_dir)"
  [ -s "$out/criteria.json" ]
  [ "$(stat -c %Y "$out/criteria.json")" -le "$(stat -c %Y "$out/grading/grades.json")" ]
}

@test "replay: the grader sees anonymous runs and never the model or harness" {
  replay run "$CASE"
  [ "$status" -eq 0 ]
  g="$(stub_dir grader)"
  grep -q '^./ticket.md$' "$g/workspace"
  grep -q '^./criteria.json$' "$g/workspace"
  grep -q '^./shipped.patch$' "$g/workspace"
  [ "$(grep -c '/diff.patch$' "$g/workspace")" = 2 ]
  [ "$(grep -c '/check.txt$' "$g/workspace")" = 2 ]
  ! grep -qiE 'haiku|big-pickle|opencode|claude' "$g/seen"
  ! grep -qiE 'haiku|pickle|opencode|claude' "$g/workspace"
  ! grep -q transcript "$g/workspace"
}

@test "replay: the report lists grade, time, tokens and cost per harness and model, with links" {
  replay run "$CASE"
  [ "$status" -eq 0 ]
  out="$(out_dir)"
  report="$(cat "$out/report.md")"
  [[ "$report" == *"| claude | haiku |"* ]]
  [[ "$report" == *"| opencode | opencode/big-pickle |"* ]]
  [[ "$report" == *"75%"* ]]
  [[ "$report" == *"\$0.25"* ]]
  [[ "$report" == *"\$0.50"* ]]
  [[ "$report" == *"feature.txt added (runs/claude-haiku/diff.patch)"* ]]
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
  config="$(dirname "$(grep -l "Grade each run" "$EVALS_STUB_LOG"/opencode-*/prompt)")/config.json"
  jq -e '.permissions[] | select(.action == "shell" and .effect == "deny")' "$config"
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
  [[ "$output" == *"| demo | claude | haiku | 75% (unconfined) |"* ]]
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
