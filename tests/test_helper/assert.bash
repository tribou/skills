# The few bats-assert helpers the imported tests use, so the suite needs no
# git submodules. Behavior matches bats-assert for these forms.

_fail() { printf '%s\n' "$@" >&2; return 1; }

assert_success() {
  [ "$status" -eq 0 ] || _fail "expected success, got status $status" "output: $output"
}

assert_failure() {
  [ "$status" -ne 0 ] || _fail "expected failure, got status 0" "output: $output"
}

assert_output() {
  case "${1:-}" in
    --partial) [[ "$output" == *"$2"* ]] || _fail "output does not contain: $2" "output: $output" ;;
    --regexp) [[ "$output" =~ $2 ]] || _fail "output does not match: $2" "output: $output" ;;
    *) [ "$output" = "$1" ] || _fail "expected output: $1" "actual output: $output" ;;
  esac
}

refute_output() {
  case "${1:-}" in
    --partial) [[ "$output" != *"$2"* ]] || _fail "output should not contain: $2" "output: $output" ;;
    --regexp) ! [[ "$output" =~ $2 ]] || _fail "output should not match: $2" "output: $output" ;;
    *) [ "$output" != "$1" ] || _fail "output should not equal: $1" ;;
  esac
}

assert_line() {
  local mode=exact want line
  case "$1" in --partial | --regexp) mode="${1#--}"; shift ;; esac
  want="$1"
  for line in "${lines[@]}"; do
    case "$mode" in
      exact) [ "$line" = "$want" ] && return 0 ;;
      partial) [[ "$line" == *"$want"* ]] && return 0 ;;
      regexp) [[ "$line" =~ $want ]] && return 0 ;;
    esac
  done
  _fail "no line matches ($mode): $want" "output: $output"
}
