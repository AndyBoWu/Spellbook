#!/usr/bin/env bash

set -euo pipefail

SKILL_DIR="${1:?skill dir required}"
SPELLBOOK_ROOT="$(cd "$SKILL_DIR/../.." && pwd)"
SCRIPT="$SKILL_DIR/scripts/equip.sh"

PASS=0
FAIL=0
TMP_DIRS=()

cleanup() {
  local dir
  for dir in "${TMP_DIRS[@]}"; do
    rm -rf "$dir"
  done
}
trap cleanup EXIT

make_project() {
  local dir
  dir="$(mktemp -d)"
  TMP_DIRS+=("$dir")
  mkdir -p "$dir"
  printf '%s\n' "$dir"
}

pass() {
  PASS=$((PASS + 1))
  printf '  PASS: %s\n' "$1"
}

fail() {
  FAIL=$((FAIL + 1))
  printf '  FAIL: %s - %s\n' "$1" "$2"
}

assert_symlink() {
  local path="$1"
  local description="$2"
  if [[ -L "$path" ]]; then
    pass "$description"
  else
    fail "$description" "expected symlink at $path"
  fi
}

assert_missing() {
  local path="$1"
  local description="$2"
  if [[ ! -e "$path" && ! -L "$path" ]]; then
    pass "$description"
  else
    fail "$description" "expected missing path: $path"
  fi
}

assert_contains() {
  local haystack="$1"
  local needle="$2"
  local description="$3"
  if printf '%s' "$haystack" | grep -qF "$needle"; then
    pass "$description"
  else
    fail "$description" "expected to find: $needle"
  fi
}

test_install_creates_project_loadout() {
  local project
  project="$(make_project)"

  "$SCRIPT" install ghactor --project "$project" --spellbook-root "$SPELLBOOK_ROOT" >/tmp/equip-test.out

  assert_symlink "$project/.agents/skills/ghactor" "install creates spell symlink"
  assert_symlink "$project/.claude/skills" "install creates Claude bridge"
}

test_list_reports_loadout() {
  local project output
  project="$(make_project)"

  "$SCRIPT" install repocop --project "$project" --spellbook-root "$SPELLBOOK_ROOT" >/dev/null
  output="$("$SCRIPT" list --project "$project" --spellbook-root "$SPELLBOOK_ROOT")"

  assert_contains "$output" "repocop ->" "list reports equipped spell"
  assert_contains "$output" "[ok]" "list reports healthy link"
}

test_refuses_real_directory() {
  local project output
  project="$(make_project)"
  mkdir -p "$project/.agents/skills/ghactor"

  output="$("$SCRIPT" install ghactor --project "$project" --spellbook-root "$SPELLBOOK_ROOT")"

  assert_contains "$output" "manual review required" "install refuses real directory"
}

test_dry_run_does_not_write() {
  local project
  project="$(make_project)"

  "$SCRIPT" install init2 --project "$project" --spellbook-root "$SPELLBOOK_ROOT" --dry-run >/dev/null

  assert_missing "$project/.agents/skills/init2" "dry run does not create spell link"
}

test_unequip_removes_only_symlink() {
  local project
  project="$(make_project)"

  "$SCRIPT" install init2 --project "$project" --spellbook-root "$SPELLBOOK_ROOT" >/dev/null
  "$SCRIPT" unequip init2 --project "$project" --spellbook-root "$SPELLBOOK_ROOT" >/dev/null

  assert_missing "$project/.agents/skills/init2" "unequip removes symlink"
}

test_repair_fixes_broken_symlink() {
  local project
  project="$(make_project)"
  mkdir -p "$project/.agents/skills"
  ln -s /tmp/nonexistent-spell-source "$project/.agents/skills/repocop"

  "$SCRIPT" repair --project "$project" --spellbook-root "$SPELLBOOK_ROOT" >/dev/null

  assert_symlink "$project/.agents/skills/repocop" "repair keeps symlink entry"
  if [[ -e "$project/.agents/skills/repocop/SKILL.md" ]]; then
    pass "repair points symlink at live Spellbook source"
  else
    fail "repair points symlink at live Spellbook source" "SKILL.md not reachable"
  fi
}

test_install_creates_project_loadout
test_list_reports_loadout
test_refuses_real_directory
test_dry_run_does_not_write
test_unequip_removes_only_symlink
test_repair_fixes_broken_symlink

echo ""
echo "--- Results: $PASS passed | $FAIL failed ---"
[[ "$FAIL" -eq 0 ]]
