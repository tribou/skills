# shellcheck shell=bash
# opencode v2 backend: a single SQLite store. session_v2 rows carry the directory,
# session_message rows the prompts and models, session_part rows the tool calls,
# and a subagent is a child session.
# rec_sep (the record field separator) is assigned by session-outline.sh and
# detect.sh, which source this file.
# shellcheck disable=SC2154

oc_db=${SESSION_OUTLINE_OPENCODE_DB:-$HOME/.local/share/opencode/opencode.db}

# Read-only so an opencode instance writing the same database is never disturbed.
oc_q() { sqlite3 -readonly -noheader -separator "$rec_sep" "$oc_db" "$1"; }

# Render a value as a SQL string literal. The sqlite3 CLI runs every statement a
# string contains and can read and write files through readfile()/writefile(),
# which -readonly does not prevent, so nothing reaches a query unescaped -- not
# even a worktree path, which may legitimately contain a quote.
# The doubled quote is held in a variable because the \'\' escape form is
# parsed differently by bash 3.2 (macOS /bin/bash), which keeps the backslashes
# in the output and corrupts the literal.
oc_lit() { local q="''"; local v=${1//\'/$q}; printf "'%s'" "$v"; }

# SQL condition for the sessions a user drove in this directory. A subagent is a
# child session, and a /btw side thread is a fork marked in its metadata. The
# directory is the session's own: a project's worktree is always the main
# checkout, even for a session in a linked git worktree.
oc_here() {
  printf '%s' "directory = $(oc_lit "$(pwd)") AND parent_id IS NULL
    AND json_type(metadata, '\$.\"\$opencode_experimental_side\"') IS NOT 'true'"
}

backend_resolve() {
  local arg=$1
  [[ -f $oc_db ]] || { echo "No opencode database at $oc_db" >&2; exit 1; }
  command -v sqlite3 >/dev/null 2>&1 || { echo "sqlite3 not found in PATH (the opencode backend needs it)" >&2; exit 1; }
  # A database that v2 has never opened has no session_v2 table.
  [[ -n $(oc_q "SELECT 1 FROM sqlite_master WHERE name = 'session_v2';") ]] ||
    { echo "$oc_db has no opencode v2 sessions (v1 is not supported)" >&2; exit 1; }
  if [[ -n $arg ]]; then
    require_plain_id "$arg"
    oc_session=$(oc_q "SELECT id FROM session_v2 WHERE id = $(oc_lit "$arg");")
    [[ -n $oc_session ]] || { echo "No opencode session $arg" >&2; exit 1; }
  else
    oc_session=$(oc_q "SELECT id FROM session_v2 WHERE $(oc_here)
                       ORDER BY time_updated DESC, time_created DESC LIMIT 1;")
    [[ -n $oc_session ]] || { echo "No opencode sessions for $(pwd)" >&2; exit 1; }
  fi
}

# Distinct models a session's assistant messages ran on, in first-seen order.
oc_models() {
  oc_q "SELECT COALESCE(json_extract(data,'\$.model.id'),'') FROM session_message
        WHERE session_id = $(oc_lit "$1") AND type = 'assistant'
        ORDER BY seq;" | awk 'NF && !seen[$0]++' | paste -sd, -
}

backend_header() {
  local title models
  echo "Session: $oc_session"
  title=$(oc_q "SELECT COALESCE(title,'') FROM session_v2 WHERE id = $(oc_lit "$oc_session");")
  [[ -n $title ]] && echo "Title:   $title"
  models=$(oc_models "$oc_session")
  [[ -n $models ]] && echo "Models:  $models"
  return 0
}

# Flatten whitespace and the record separator (US) in a SQL expression, so every
# row stays on one line and no field can be spoofed by a crafted prompt.
oc_flat() {
  printf '%s' "trim(replace(replace(replace(replace(COALESCE($1,''),char(31),' '),char(10),' '),char(13),' '),char(9),' '))"
}

# Emit kind, text, child session and nest rows for one session, in message then
# part order. nest is 1 on the first row that names a child: a follow-up runs in
# the same child session, whose work must not be printed twice.
oc_scan() {
  local id
  id=$(oc_lit "$1")
  oc_q "
    WITH rows (seq, ord, sub, kind, text, child) AS (
      SELECT seq, -1, -1, 'PROMPT', $(oc_flat "json_extract(data,'\$.text')"), ''
      FROM session_message WHERE session_id = $id AND type = 'user'
      UNION ALL
      -- Skills the user attached to a prompt with @.
      SELECT m.seq, -1, s.key, 'SKILL', $(oc_flat "json_extract(s.value,'\$.id')"), ''
      FROM session_message m, json_each(m.data,'\$.skills') s
      WHERE m.session_id = $id AND m.type = 'user'
      UNION ALL
      -- Skills activated by a client, outside any prompt.
      SELECT seq, -1, -1, 'SKILL', $(oc_flat "json_extract(data,'\$.skill')"), ''
      FROM session_message WHERE session_id = $id AND type = 'skill'
      UNION ALL
      SELECT m.seq, p.ordinal, 0, 'SKILL', $(oc_flat "json_extract(p.data,'\$.state.input.id')"), ''
      FROM session_part p JOIN session_message m ON m.id = p.message_id
      WHERE p.session_id = $id AND p.type = 'tool' AND json_extract(p.data,'\$.name') = 'skill'
      UNION ALL
      SELECT m.seq, p.ordinal, 0, 'AGENT',
             '[' || $(oc_flat "json_extract(p.data,'\$.state.input.agent')") || '] ' ||
                    $(oc_flat "json_extract(p.data,'\$.state.input.description')"),
             COALESCE(json_extract(p.data,'\$.state.metadata.sessionID'),'')
      FROM session_part p JOIN session_message m ON m.id = p.message_id
      WHERE p.session_id = $id AND p.type = 'tool' AND json_extract(p.data,'\$.name') = 'subagent'
      UNION ALL
      -- Subagents with no subagent call, such as those a slash command or Code
      -- Mode started, placed after the last message that precedes them.
      SELECT COALESCE((SELECT MAX(m.seq) FROM session_message m
                       WHERE m.session_id = $id AND m.time_created <= c.time_created), 0),
             1e9, c.time_created, 'AGENT',
             '[' || $(oc_flat c.agent) || '] ' || $(oc_flat c.title), c.id
      FROM session_v2 c
      WHERE c.parent_id = $id AND NOT EXISTS (
        SELECT 1 FROM session_part p
        WHERE p.session_id = $id AND p.type = 'tool' AND json_extract(p.data,'\$.name') = 'subagent'
          AND json_extract(p.data,'\$.state.metadata.sessionID') = c.id)
    )
    SELECT kind,
           CASE WHEN kind = 'PROMPT' AND length(text) > 110 THEN substr(text,1,110) || '...' ELSE text END,
           child,
           ROW_NUMBER() OVER (PARTITION BY kind, child ORDER BY seq, ord, sub) = 1
    FROM rows WHERE text <> ''
    ORDER BY seq, ord, sub;"
}

# Walk a session, recursing into each subagent's own child session one level down.
oc_emit() {
  local depth=$1 session=$2 kind text child nest model
  while IFS=$rec_sep read -r kind text child nest; do
    model=
    if [[ -n $child ]]; then
      model=$(oc_models "$child")
      # A child that has not answered yet still records the model it was given.
      [[ -n $model ]] || model=$(oc_q "SELECT COALESCE(json_extract(model,'\$.id'),'') FROM session_v2 WHERE id = $(oc_lit "$child");")
    fi
    printf '%s%s%s%s%s%s%s\n' "$depth" "$rec_sep" "$kind" "$rec_sep" "$text" "$rec_sep" "$model"
    [[ -n $child && $nest = 1 ]] || continue
    # A child that points back up the tree would recurse forever.
    [[ $depth -lt 10 ]] || continue
    oc_emit "$((depth + 1))" "$child" | awk -F"$rec_sep" '$2 != "PROMPT"' || true
  done < <(oc_scan "$session")
}

backend_records() { oc_emit 0 "$oc_session"; }
