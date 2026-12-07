#!/usr/bin/env bats

setup() {
  load 'test_helper/common_setup'
  common_setup
  export HOME="$BATS_TEST_TMPDIR/home"
  mkdir -p "$HOME"
  REPO="$(cd "$REPO_ROOT" && pwd -P)"
}

skill_names() {
  for d in "$REPO"/skills/*/ "$REPO"/.agents/skills/*/; do
    [ -f "$d/SKILL.md" ] && basename "$d"
  done
}

@test "install: links every skill folder into both targets" {
  run "$REPO/install.sh"
  [ "$status" -eq 0 ]
  count=0
  for name in $(skill_names); do
    for target in "$HOME/.agents/skills" "$HOME/.claude/skills"; do
      [ -L "$target/$name" ]
      [ -f "$target/$name/SKILL.md" ]
    done
    count=$((count + 1))
  done
  [ "$count" -gt 0 ]
  [ -L "$HOME/.claude/skills/herdr" ]
  [ "$(readlink "$HOME/.agents/skills/security-review")" = "$REPO/skills/security-review" ]
}

@test "install: a second run changes nothing" {
  "$REPO/install.sh"
  before="$(cd "$HOME" && find . -printf '%p %l\n' | sort)"
  run "$REPO/install.sh"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  after="$(cd "$HOME" && find . -printf '%p %l\n' | sort)"
  [ "$before" = "$after" ]
}

@test "install: skips and lists targets it did not create" {
  mkdir -p "$HOME/.agents/skills/herdr" "$HOME/.claude/skills"
  echo hand-placed > "$HOME/.agents/skills/herdr/SKILL.md"
  ln -s ../../.agents/skills/herdr "$HOME/.claude/skills/herdr"
  run "$REPO/install.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"$HOME/.agents/skills/herdr (not a symlink)"* ]]
  [[ "$output" == *"$HOME/.claude/skills/herdr -> ../../.agents/skills/herdr"* ]]
  [ "$(cat "$HOME/.agents/skills/herdr/SKILL.md")" = hand-placed ]
  [ "$(readlink "$HOME/.claude/skills/herdr")" = ../../.agents/skills/herdr ]
}

@test "install: removes its own link when the skill is gone, and nothing else" {
  mkdir -p "$HOME/.claude/skills"
  ln -s "$REPO/skills/no-such-skill" "$HOME/.claude/skills/no-such-skill"
  ln -s /nowhere/else "$HOME/.claude/skills/foreign"
  run "$REPO/install.sh"
  [ "$status" -eq 0 ]
  [ ! -L "$HOME/.claude/skills/no-such-skill" ]
  [ -L "$HOME/.claude/skills/foreign" ]
}

@test "install: every leaf a workflow skill names resolves beside it in both targets" {
  "$REPO/install.sh" >/dev/null
  for skill in spec-to-build tstack pr-steward autopilot-full brainstorm-to-spec; do
    for target in "$HOME/.agents/skills" "$HOME/.claude/skills"; do
      # <skills> is the folder holding the skill's folder, exactly as linked.
      skills_dir="$target"
      for name in $(grep -ohE '\*\*[a-z][a-z0-9-]+\*\*' "$skills_dir/$skill/SKILL.md" "$skills_dir/$skill"/*.md "$skills_dir/$skill"/playbooks/*.md 2>/dev/null | tr -d '*' | sort -u); do
        [ -f "$skills_dir/$name/SKILL.md" ] || [ -f "$skills_dir/principle-$name/SKILL.md" ] || {
          echo "$skill in $target: $name does not resolve"
          return 1
        }
      done
    done
  done
  # worker.md, which every kickoff reads, is reachable through the tstack link.
  [ -f "$HOME/.agents/skills/tstack/worker.md" ]
  [ -f "$HOME/.claude/skills/tstack/worker.md" ]
}
