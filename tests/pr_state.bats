#!/usr/bin/env bats

setup() {
  load 'test_helper/common_setup'
  common_setup
  STUB="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$STUB"
  cat >"$STUB/gh" <<'GH'
#!/usr/bin/env bash
case "$1 $2" in
  "repo view") echo o/r ;;
  "api graphql")
    for a in "$@"; do
      case "$a" in *__typename*) typed=1 ;; esac
    done
    if [ -n "${typed:-}" ]; then
      cat <<'JSON'
[{"id":"T1","isResolved":false,"isOutdated":false,"path":"a","line":1,
  "comments":{"nodes":[{"databaseId":1,"author":{"login":"talbot","__typename":"User"},"createdAt":"x","body":"b"}]}},
 {"id":"T2","isResolved":false,"isOutdated":false,"path":"a","line":2,
  "comments":{"nodes":[{"databaseId":2,"author":{"login":"coderabbitai","__typename":"Bot"},"createdAt":"x","body":"b"}]}}]
JSON
    else
      cat <<'JSON'
[{"id":"T1","isResolved":false,"isOutdated":false,"path":"a","line":1,
  "comments":{"nodes":[{"databaseId":1,"author":{"login":"talbot"},"createdAt":"x","body":"b"}]}},
 {"id":"T2","isResolved":false,"isOutdated":false,"path":"a","line":2,
  "comments":{"nodes":[{"databaseId":2,"author":{"login":"coderabbitai"},"createdAt":"x","body":"b"}]}}]
JSON
    fi ;;
  "pr checks") echo '[]' ;;
  "pr view") echo '{"number":7,"state":"OPEN"}' ;;
esac
GH
  chmod +x "$STUB/gh"
  PATH="$STUB:$PATH"
}

@test "pr-state: marks bots by account type, not by a login ending in bot" {
  run bash "$REPO_ROOT/skills/pr-steward/scripts/pr-state" 7
  assert_success
  [ "$(jq -r '.threads[] | select(.author=="talbot") | .bot' <<<"$output")" = false ]
  [ "$(jq -r '.threads[] | select(.author=="coderabbitai") | .bot' <<<"$output")" = true ]
}
