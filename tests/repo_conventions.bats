#!/usr/bin/env bats

setup() {
  load 'test_helper/common_setup'
  common_setup
  PROFILE="$REPO_ROOT/skills/repo-conventions/scripts/profile"
  export TSTACK_CONFIG_DIR="$BATS_TEST_TMPDIR/config"
  unset TSTACK_UNATTENDED
  make_repo personal-repo git@github.com:me/personal-repo.git
  make_repo team-repo https://github.com/acme/team-repo.git
  mkdir -p "$BATS_TEST_TMPDIR/team-repo/.github"
  echo "## Summary" > "$BATS_TEST_TMPDIR/team-repo/.github/pull_request_template.md"
}

make_repo() {
  git init -q "$BATS_TEST_TMPDIR/$1"
  git -C "$BATS_TEST_TMPDIR/$1" remote add origin "$2"
}

field() { jq -r "$1" <<<"$output"; }

@test "repo-conventions: keys answers by the normalized remote URL" {
  cd "$BATS_TEST_TMPDIR/personal-repo"
  run "$PROFILE" key
  [ "$output" = "github.com/me/personal-repo" ]
  cd "$BATS_TEST_TMPDIR/team-repo"
  run "$PROFILE" key
  [ "$output" = "github.com/acme/team-repo" ]
}

@test "repo-conventions: returns the stored profile for a personal repo" {
  cd "$BATS_TEST_TMPDIR/personal-repo"
  "$PROFILE" save mode=personal spec=github-issues verify=now >/dev/null
  run "$PROFILE"
  [ "$status" -eq 0 ]
  [ "$(field .mode)" = personal ]
  [ "$(field .pr_open_as)" = ready ]
  [ "$(field .agents_may_merge)" = true ]
  [ "$(field .ask_items)" = pr-blocked-section ]
  [ "$(field .verify)" = now ]
  [ "$(field .onboarding)" = false ]
}

@test "repo-conventions: returns the stored profile for a team repo" {
  cd "$BATS_TEST_TMPDIR/team-repo"
  "$PROFILE" save mode=team spec=jira verify_location=per-user >/dev/null
  run "$PROFILE"
  [ "$(field .mode)" = team ]
  [ "$(field .spec)" = jira ]
  [ "$(field .pr_open_as)" = draft ]
  [ "$(field .agents_may_merge)" = false ]
  [ "$(field .audit)" = false ]
  [ "$(field .pr_template)" = .github/pull_request_template.md ]
}

@test "repo-conventions: an attended run with no stored answer asks for onboarding" {
  cd "$BATS_TEST_TMPDIR/team-repo"
  run "$PROFILE"
  [ "$(field .onboarding)" = true ]
  [ ! -f "$TSTACK_CONFIG_DIR/repos.json" ]
}

@test "repo-conventions: an unattended run with no stored answer returns the team-safe profile and saves the question" {
  cd "$BATS_TEST_TMPDIR/personal-repo"
  run "$PROFILE" --unattended
  [ "$status" -eq 0 ]
  [ "$(field .onboarding)" = false ]
  [ "$(field .mode)" = team ]
  [ "$(field .pr_open_as)" = draft ]
  [ "$(field .agents_may_merge)" = false ]
  [ "$(field '.pending | join(",")')" = "mode,spec,verify" ]
  run jq -r '."github.com/me/personal-repo".pending | length' "$TSTACK_CONFIG_DIR/repos.json"
  [ "$output" = 3 ]
}

@test "repo-conventions: saving an answer clears it from pending" {
  cd "$BATS_TEST_TMPDIR/personal-repo"
  "$PROFILE" --unattended >/dev/null
  "$PROFILE" save mode=personal >/dev/null
  run "$PROFILE"
  [ "$(field .mode)" = personal ]
  [ "$(field '.pending | join(",")')" = "spec,verify" ]
}

@test "repo-conventions: never writes inside the repo" {
  cd "$BATS_TEST_TMPDIR/team-repo"
  "$PROFILE" --unattended >/dev/null
  "$PROFILE" save mode=team >/dev/null
  run git status --porcelain --ignored
  [ "$output" = "?? .github/" ]
}
