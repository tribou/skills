#!/usr/bin/env bats

setup() {
  load 'test_helper/common_setup'
  common_setup
}

@test "agent-usage-audit: SKILL.md exists with a matching frontmatter name" {
  [ -f "$REPO_ROOT/skills/agent-usage-audit/SKILL.md" ]
  run grep -Fxq "name: agent-usage-audit" "$REPO_ROOT/skills/agent-usage-audit/SKILL.md"
  [ "$status" -eq 0 ]
}

@test "agent-usage-audit: SKILL.md sits beside the support script it documents" {
  [ -x "$REPO_ROOT/skills/agent-usage-audit/scripts/agent-usage-audit" ]
  run grep -Fq "scripts/agent-usage-audit" "$REPO_ROOT/skills/agent-usage-audit/SKILL.md"
  [ "$status" -eq 0 ]
}

@test "agent-usage-audit: SKILL.md documents both audit comment markers" {
  run grep -Fq "<!-- BEGIN AGENT USAGE -->" "$REPO_ROOT/skills/agent-usage-audit/SKILL.md"
  [ "$status" -eq 0 ]
  run grep -Fq "<!-- END AGENT USAGE -->" "$REPO_ROOT/skills/agent-usage-audit/SKILL.md"
  [ "$status" -eq 0 ]
}
