#!/usr/bin/env bats

setup() {
  load 'test_helper/common_setup'
  common_setup
  export HOME="$BATS_TEST_TMPDIR/home"
  mkdir -p "$HOME"
  AUDIT="$REPO_ROOT/skills/worktree-cleanup/scripts/worktree-audit.sh"
  W="$(cd "$BATS_TEST_TMPDIR" && pwd -P)"
  git init -q --bare "$W/origin.git"
  git clone -q "$W/origin.git" "$W/repo" 2>/dev/null
  cd "$W/repo"
  git config user.email t@example.invalid
  git config user.name t
  git checkout -qb main
  echo a >a && git add a && git commit -qm init && git push -q origin main
  git remote set-head origin main
}

bucket() { bash "$AUDIT" 2>/dev/null | awk -F'\t' -v w="$1" '$10 == w { print $9 }'; }

@test "worktree-audit: a clean merged worktree is safe; one with edits is held" {
  git worktree add -q -b done "$W/merged"
  (cd "$W/merged" && echo b >b && git add b && git commit -qm b && git push -q origin done)
  git merge -q --ff-only done && git push -q origin main
  git worktree add -q -b wip "$W/wip"
  echo edit >>"$W/wip/a"
  [ "$(bucket "$W/merged")" = safe ]
  [ "$(bucket "$W/wip")" = hold-wip ]
}

@test "worktree-audit: a worktree a process is running in is held" {
  git worktree add -q -b busy "$W/busy"
  (cd "$W/busy" && exec sleep 30) &
  pid=$!
  sleep 0.5
  result="$(bucket "$W/busy")"
  kill "$pid"
  [ "$result" = hold-in-use ]
}

@test "worktree-audit: it never deletes anything" {
  git worktree add -q -b done "$W/merged"
  before="$(git worktree list)"
  bash "$AUDIT" >/dev/null 2>&1
  [ "$(git worktree list)" = "$before" ]
}

@test "worktree-audit: a worktree path with a space keeps its full path and its edits" {
  git worktree add -q -b wip "$W/my wt"
  echo edit >>"$W/my wt/a"
  [ "$(bucket "$W/my wt")" = hold-wip ]
}

@test "worktree-audit: finds Claude Code chats for a checkout path with an underscore" {
  mkdir "$W/my_app"
  git clone -q "$W/origin.git" "$W/my_app/repo" 2>/dev/null
  cd "$W/my_app/repo"
  git remote set-head origin main
  git worktree add -q -b done "$W/my_app/wt"
  proj="$HOME/.claude/projects/$(printf '%s' "$W/my_app/repo" | sed 's/[^a-zA-Z0-9]/-/g')"
  mkdir -p "$proj"
  printf '{"cwd":"%s"}\n' "$W/my_app/wt" >"$proj/s.jsonl"
  [ "$(bucket "$W/my_app/wt")" = verify-recent-chat ]
}

oc_db() {
  unset XDG_DATA_HOME
  mkdir -p "$HOME/.local/share/opencode"
  sqlite3 "$HOME/.local/share/opencode/opencode.db" "$1"
}

@test "worktree-audit: a recent opencode v2 chat holds a merged worktree; an old one does not" {
  git worktree add -q -b new "$W/new"
  git worktree add -q -b old "$W/old"
  now="$(date +%s)"
  oc_db "CREATE TABLE session_v2 (id TEXT PRIMARY KEY, directory TEXT, time_updated INTEGER);
    INSERT INTO session_v2 VALUES ('ses_new', '$W/new', $now * 1000),
      ('ses_old', '$W/old', ($now - 30 * 86400) * 1000);"
  [ "$(bucket "$W/new")" = verify-recent-chat ]
  [ "$(bucket "$W/old")" = safe ]
}

@test "worktree-audit: an opencode database it cannot query never leads to safe" {
  git worktree add -q -b done "$W/merged"
  oc_db "CREATE TABLE session (id TEXT PRIMARY KEY, directory TEXT, time_updated INTEGER);"
  run bash "$AUDIT"
  [ "$status" -eq 0 ]
  [[ "$output" == *"no such table: session_v2"* ]]
  [[ "$output" == *$'\tunknown\tverify-recent-chat\t'"$W/merged"* ]]
}
