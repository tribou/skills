# covers: skills/session-outline/*
setup() {
  load 'test_helper/common_setup'
  common_setup
  SCRIPT="$REPO_ROOT/skills/session-outline/session-outline.sh"
  TMPDIR_TEST="$(mktemp -d)"
  export SESSION_OUTLINE_OPENCODE_DB="$TMPDIR_TEST/opencode.db"
  db_init
}

teardown() {
  rm -rf "$TMPDIR_TEST"
}

db() { sqlite3 "$SESSION_OUTLINE_OPENCODE_DB" "$1"; }

# Mirror the names opencode v2's own schema uses, so the queries under test are
# the ones that will run against a real opencode.db.
db_init() {
  db "CREATE TABLE project (id TEXT PRIMARY KEY, worktree TEXT NOT NULL);
      CREATE TABLE session_v2 (id TEXT PRIMARY KEY, project_id TEXT, parent_id TEXT, directory TEXT, title TEXT,
                               agent TEXT, model TEXT, metadata TEXT, time_created INTEGER, time_updated INTEGER);
      CREATE TABLE session_message (id TEXT PRIMARY KEY, session_id TEXT, type TEXT, seq INTEGER,
                                    time_created INTEGER, data TEXT);
      CREATE TABLE session_part (message_id TEXT, session_id TEXT, ordinal INTEGER, type TEXT, call_id TEXT,
                                 data TEXT, PRIMARY KEY (message_id, ordinal));"
}

# Escape a directory the same way the backend must: it can legitimately contain
# a quote. The doubled quote is held in a variable because the \'\' escape form
# keeps its backslashes under bash 3.2 (macOS /bin/bash).
session() { # id title time [directory]
  local q="''" dir=${4:-/w}
  db "INSERT INTO session_v2 (id,project_id,directory,title,time_created,time_updated)
      VALUES ('$1','p','${dir//\'/$q}','$2',$3,$3);"
}

child() { # id parent agent title model time
  db "INSERT INTO session_v2 (id,project_id,parent_id,directory,title,agent,model,time_created,time_updated)
      VALUES ('$1','p','$2','$PWD','$4','$3',json_object('id','$5','providerID','x'),$6,$6);"
}

# A message's seq doubles as its creation time.
user() { # id session json seq
  db "INSERT INTO session_message VALUES ('$1','$2','user',$4,$4,'$3');"
}

assistant() { # id session model seq
  db "INSERT INTO session_message
      VALUES ('$1','$2','assistant',$4,$4,json_object('model',json_object('id','$3','providerID','x'),'content',json_array()));"
}

tool() { # message session ordinal name state
  db "INSERT INTO session_part
      VALUES ('$1','$2',$3,'tool','call_$1_$3',json_object('type','tool','name','$4','state',json('$5')));"
}

@test "opencode: reports the models a session ran on" {
  session ses_a 'Some work' 100
  assistant msg_1 ses_a claude-sonnet-5 101
  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "Models:  claude-sonnet-5"
}

@test "opencode: lists every model a session used, in first-seen order" {
  session ses_a 'Some work' 100
  assistant msg_1 ses_a big-pickle 101
  assistant msg_2 ses_a gemini-3-pro 102
  assistant msg_3 ses_a big-pickle 103
  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "Models:  big-pickle,gemini-3-pro"
}

@test "opencode: shows the session title" {
  session ses_a 'Reading wip directory' 100
  assistant msg_1 ses_a big-pickle 101
  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "Title:   Reading wip directory"
}

@test "opencode: prints user prompts" {
  session ses_a 'Some work' 100
  user msg_1 ses_a '{"text":"refactor the parser"}' 101
  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "PROMPT refactor the parser"
}

@test "opencode: filters out synthetic injected text" {
  session ses_a 'Some work' 100
  user msg_1 ses_a '{"text":"real prompt"}' 101
  db "INSERT INTO session_message VALUES ('msg_2','ses_a','synthetic',102,102,'{\"text\":\"<background-result>\"}');"
  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "PROMPT real prompt"
  refute_output --partial "background-result"
}

@test "opencode: lists skills loaded via the skill tool" {
  session ses_a 'Some work' 100
  assistant msg_1 ses_a big-pickle 101
  tool msg_1 ses_a 0 skill '{"input":{"id":"brainstorming"}}'
  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "SKILL  brainstorming"
}

@test "opencode: lists subagents with type, description and model" {
  session ses_a 'Some work' 100
  assistant msg_1 ses_a big-pickle 101
  tool msg_1 ses_a 0 subagent '{"input":{"agent":"general","description":"Fix auth"},"metadata":{"sessionID":"ses_kid"}}'
  child ses_kid ses_a general 'Fix auth' big-pickle 102
  assistant msg_k ses_kid gpt-6-astra 103
  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "AGENT  [general] Fix auth (gpt-6-astra)"
}

@test "opencode: nests a subagent's own skills under its agent line" {
  session ses_a 'Some work' 100
  assistant msg_1 ses_a big-pickle 101
  tool msg_1 ses_a 0 subagent '{"input":{"agent":"general","description":"Fix auth"},"metadata":{"sessionID":"ses_kid"}}'
  child ses_kid ses_a general 'Fix auth' gpt-6-astra 103
  assistant msg_k ses_kid gpt-6-astra 104
  tool msg_k ses_kid 0 skill '{"input":{"id":"test-driven-development"}}'
  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "AGENT  [general] Fix auth (gpt-6-astra)"
  assert_line --regexp '^ {6,}SKILL  test-driven-development'
}

@test "opencode: picks the newest non-child session for the working directory" {
  session ses_old 'Older work' 100 "$PWD"
  assistant msg_o ses_old big-pickle 101
  session ses_new 'Newer work' 200 "$PWD"
  assistant msg_n ses_new gemini-3-pro 201
  run "$SCRIPT" --runtime opencode
  assert_success
  assert_output --partial "Title:   Newer work"
}

@test "opencode: never selects a subagent child session as the session for a directory" {
  session ses_main 'Main work' 100 "$PWD"
  assistant msg_m ses_main big-pickle 101
  child ses_kid ses_main general 'Fix auth' gpt-6-astra 300
  assistant msg_k ses_kid gpt-6-astra 301
  run "$SCRIPT" --runtime opencode
  assert_success
  assert_output --partial "Title:   Main work"
  refute_output --partial "Title:   Fix auth"
}

@test "opencode: auto-detects the runtime from a ses_ session id" {
  session ses_a 'Autodetected' 100
  assistant msg_1 ses_a big-pickle 101
  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "Runtime: opencode"
}

@test "opencode: reports when the directory has no opencode sessions" {
  session ses_a 'Elsewhere' 100 /somewhere/else
  run "$SCRIPT" --runtime opencode
  assert_failure
  assert_output --partial "No opencode sessions"
}

@test "opencode: rejects a session id that is not a plain identifier" {
  session ses_a 'Some work' 100
  assistant msg_1 ses_a claude-sonnet-5 101

  run "$SCRIPT" "ses_a'; SELECT writefile('$TMPDIR_TEST/pwned.txt','OWNED');--"
  assert_failure
  assert_output --partial "Invalid session id"
  [ ! -e "$TMPDIR_TEST/pwned.txt" ]
}

@test "opencode: a quote in the working directory cannot inject SQL" {
  local work="$TMPDIR_TEST/x'; SELECT writefile('$TMPDIR_TEST/pwned.txt','OWNED'); --"
  mkdir -p "$work"
  session ses_a 'Some work' 100

  cd "$work"
  run "$SCRIPT" --runtime opencode
  assert_failure
  [ ! -e "$TMPDIR_TEST/pwned.txt" ]
}

@test "opencode: finds the newest top-level session for a quoted working directory" {
  local work="$TMPDIR_TEST/it's here"
  mkdir -p "$work"
  session ses_a 'Quoted worktree' 100 "$work"
  assistant msg_1 ses_a claude-sonnet-5 101

  cd "$work"
  run "$SCRIPT" --runtime opencode
  assert_success
  assert_output --partial "Session: ses_a"
  assert_output --partial "Title:   Quoted worktree"
}

@test "opencode: a record separator inside a prompt cannot shift fields" {
  session ses_a 'Some work' 100
  user msg_1 ses_a '{"text":"clean\u001fprompt"}' 101
  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "PROMPT clean prompt"
}

@test "opencode: a record separator inside an agent description cannot spoof fields" {
  session ses_a 'Some work' 100
  assistant msg_1 ses_a big-pickle 101
  tool msg_1 ses_a 0 subagent '{"input":{"agent":"general","description":"Fix\u001fauth"},"metadata":{"sessionID":"ses_kid"}}'
  child ses_kid ses_a general 'Fix auth' gpt-6-astra 102
  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "AGENT  [general] Fix auth (gpt-6-astra)"
  refute_output --partial "Fix auth (ses_kid)"
}

@test "opencode: stops instead of looping when a subagent points back at its parent" {
  session ses_a 'Some work' 100
  assistant msg_1 ses_a big-pickle 101
  tool msg_1 ses_a 0 subagent '{"input":{"agent":"general","description":"Loop"},"metadata":{"sessionID":"ses_a"}}'

  # macOS ships no `timeout`; fall back to coreutils' gtimeout, then to no
  # wrapper -- the backend's own depth cap still bounds a runaway loop.
  if command -v timeout >/dev/null 2>&1; then
    run timeout 20 "$SCRIPT" ses_a
  elif command -v gtimeout >/dev/null 2>&1; then
    run gtimeout 20 "$SCRIPT" ses_a
  else
    run "$SCRIPT" ses_a
  fi
  assert_success
  assert_output --partial "AGENT  [general] Loop"
}

@test "opencode: shows the chosen model for a subagent that has not answered yet" {
  session ses_a 'Some work' 100
  assistant msg_1 ses_a big-pickle 101
  tool msg_1 ses_a 0 subagent '{"input":{"agent":"general","description":"Fix auth"},"metadata":{"sessionID":"ses_kid"}}'
  child ses_kid ses_a general 'Fix auth' gpt-6-astra 103

  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "AGENT  [general] Fix auth (gpt-6-astra)"
}

@test "opencode: nests a subagent's work once when a follow-up reuses its session" {
  session ses_a 'Some work' 100
  assistant msg_1 ses_a big-pickle 101
  tool msg_1 ses_a 0 subagent '{"input":{"agent":"general","description":"Fix auth"},"metadata":{"sessionID":"ses_kid"}}'
  child ses_kid ses_a general 'Fix auth' gpt-6-astra 102
  assistant msg_k ses_kid gpt-6-astra 103
  tool msg_k ses_kid 0 skill '{"input":{"id":"test-driven-development"}}'
  assistant msg_2 ses_a big-pickle 110
  tool msg_2 ses_a 0 subagent '{"input":{"agent":"general","description":"Double check","sessionID":"ses_kid"},"metadata":{"sessionID":"ses_kid"}}'

  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "AGENT  [general] Fix auth (gpt-6-astra)
        SKILL  test-driven-development
  AGENT  [general] Double check (gpt-6-astra)"
  [ "$(grep -c 'SKILL' <<<"$output")" = 1 ]
}

@test "opencode: lists a subagent that no subagent call started, under the prompt it ran for" {
  session ses_a 'Some work' 100
  user msg_1 ses_a '{"text":"first"}' 101
  user msg_2 ses_a '{"text":"second"}' 110
  child ses_kid ses_a explore 'Probe command' gpt-6-astra 105
  assistant msg_k ses_kid gpt-6-astra 106
  tool msg_k ses_kid 0 skill '{"input":{"id":"brainstorming"}}'

  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "PROMPT first
  AGENT  [explore] Probe command (gpt-6-astra)
        SKILL  brainstorming
PROMPT second"
}

@test "opencode: lists skills the user attached to a prompt" {
  session ses_a 'Some work' 100
  user msg_1 ses_a '{"text":"use @grilling and @unslop","skills":[{"id":"grilling","name":"grilling"},{"id":"unslop","name":"unslop"}]}' 101
  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "PROMPT use @grilling and @unslop
  SKILL  grilling
  SKILL  unslop"
}

@test "opencode: lists a skill activated outside a prompt" {
  session ses_a 'Some work' 100
  db "INSERT INTO session_message VALUES ('msg_1','ses_a','skill',101,101,'{\"skill\":\"grilling\",\"name\":\"Grilling\",\"text\":\"body\"}');"
  run "$SCRIPT" ses_a
  assert_success
  assert_output --partial "SKILL  grilling"
}

@test "opencode: finds the session of a linked git worktree, not the main checkout's" {
  local work="$TMPDIR_TEST/linked"
  mkdir -p "$work"
  db "INSERT INTO project VALUES ('p','$TMPDIR_TEST/main');"
  session ses_main 'Main checkout' 200 "$TMPDIR_TEST/main"
  session ses_linked 'Linked worktree' 100 "$work"

  cd "$work"
  run "$SCRIPT" --runtime opencode
  assert_success
  assert_output --partial "Title:   Linked worktree"
}

@test "opencode: never selects a /btw side thread as the session for a directory" {
  session ses_main 'Main work' 100 "$PWD"
  session ses_side 'Side question' 200 "$PWD"
  db "UPDATE session_v2 SET metadata = '{\"\$opencode_experimental_side\":true}' WHERE id = 'ses_side';"
  run "$SCRIPT" --runtime opencode
  assert_success
  assert_output --partial "Title:   Main work"
}

@test "opencode: says so when the session id is not in the database" {
  run "$SCRIPT" ses_missing
  assert_failure
  assert_output --partial "No opencode session ses_missing"
}

@test "opencode: refuses a database only opencode v1 has written" {
  db "DROP TABLE session_v2; CREATE TABLE session (id TEXT PRIMARY KEY, title TEXT);
      INSERT INTO session VALUES ('ses_a','Old work');"
  run "$SCRIPT" ses_a
  assert_failure
  assert_output --partial "opencode v2"
}
