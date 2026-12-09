#!/usr/bin/env bats

setup() {
  load 'test_helper/common_setup'
  common_setup
  export HOME="$BATS_TEST_TMPDIR/home"
  mkdir -p "$HOME"
  REPO="$(cd "$REPO_ROOT" && pwd -P)"
}

@test "uninstall: removes every link install made from both targets" {
  "$REPO/install.sh" >/dev/null
  run "$REPO/uninstall.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"removed $HOME/.claude/skills/tstack"* ]]
  for target in "$HOME/.agents/skills" "$HOME/.claude/skills"; do
    [ -d "$target" ]
    [ -z "$(ls -A "$target")" ]
  done
}

@test "uninstall: leaves paths install did not create" {
  mkdir -p "$HOME/.agents/skills/herdr" "$HOME/.claude/skills"
  echo hand-placed > "$HOME/.agents/skills/herdr/SKILL.md"
  ln -s /nowhere/else "$HOME/.claude/skills/foreign"
  ln -s ../../.agents/skills/herdr "$HOME/.claude/skills/herdr"
  "$REPO/install.sh" >/dev/null
  run "$REPO/uninstall.sh"
  [ "$status" -eq 0 ]
  [ "$(cat "$HOME/.agents/skills/herdr/SKILL.md")" = hand-placed ]
  [ "$(readlink "$HOME/.claude/skills/foreign")" = /nowhere/else ]
  [ "$(readlink "$HOME/.claude/skills/herdr")" = ../../.agents/skills/herdr ]
  [ ! -e "$HOME/.claude/skills/tstack" ]
}

@test "uninstall: removes its own links even when the skill is gone" {
  mkdir -p "$HOME/.claude/skills"
  ln -s "$REPO/skills/no-such-skill" "$HOME/.claude/skills/no-such-skill"
  run "$REPO/uninstall.sh"
  [ "$status" -eq 0 ]
  [ ! -L "$HOME/.claude/skills/no-such-skill" ]
}

@test "uninstall: a second run, or a run with nothing installed, changes nothing" {
  run "$REPO/uninstall.sh"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  [ ! -e "$HOME/.agents" ]
  [ ! -e "$HOME/.claude" ]
  "$REPO/install.sh" >/dev/null
  "$REPO/uninstall.sh" >/dev/null
  run "$REPO/uninstall.sh"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}
