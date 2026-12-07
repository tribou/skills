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

@test "agent-usage-audit: brainstorm-to-spec records its stage on the issue at handover" {
  f="$REPO_ROOT/skills/brainstorm-to-spec/SKILL.md"
  grep -Fq "**agent-usage-audit**" "$f"
  grep -Fq -- "--stage brainstorm-to-spec --target issue:" "$f"
  grep -Fq "audit" "$f"
}

@test "agent-usage-audit: spec-to-build records its stage on each PR" {
  f="$REPO_ROOT/skills/spec-to-build/SKILL.md"
  grep -Fq "**agent-usage-audit**" "$f"
  grep -Fq -- "--stage spec-to-build --target pr:" "$f"
}

@test "agent-usage-audit: both callers run it only when the profile's audit is on" {
  grep -Fq "profile's \`audit\`" "$REPO_ROOT/skills/brainstorm-to-spec/SKILL.md"
  grep -Fq "profile's \`audit\`" "$REPO_ROOT/skills/spec-to-build/SKILL.md"
}

@test "agent-usage-audit: the stage names the callers use are the preferred stages" {
  grep -Fq '"brainstorm-to-spec"' "$REPO_ROOT/skills/agent-usage-audit/scripts/agent-usage-audit"
  grep -Fq '"spec-to-build"' "$REPO_ROOT/skills/agent-usage-audit/scripts/agent-usage-audit"
}
