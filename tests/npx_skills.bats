#!/usr/bin/env bats

setup() {
  load 'test_helper/common_setup'
  common_setup
  command -v npx >/dev/null || skip "npx not installed"
  export npm_config_cache="${npm_config_cache:-$HOME/.npm}"
  export HOME="$BATS_TEST_TMPDIR/home"
  mkdir -p "$HOME"
}

@test "npx skills: lists every skill in skills/ and .agents/skills/" {
  run bash -c "npx --yes skills@latest add '$REPO_ROOT' --list 2>&1 | sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g'"
  [ "$status" -eq 0 ]
  for d in "$REPO_ROOT"/skills/*/ "$REPO_ROOT"/.agents/skills/*/; do
    [ -d "$d" ] || continue
    name="$(basename "$d")"
    grep -qE "^│ +$name\$" <<<"$output" || { echo "not listed: $name"; return 1; }
  done
}

@test "npx skills: the repo's own verify-skills stays internal" {
  run bash -c "npx --yes skills@latest add '$REPO_ROOT' --list 2>&1 | sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g'"
  [ "$status" -eq 0 ]
  ! grep -qE "^│ +verify-skills\$" <<<"$output"
}
