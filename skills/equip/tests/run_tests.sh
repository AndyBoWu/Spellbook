#!/usr/bin/env bash
# run_tests.sh - Entry point for equip tests.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SKILL_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
TEST_FAILURES=0

echo "======================================="
echo " Equip - Test Suite"
echo "======================================="
echo ""

for test_file in "$SCRIPT_DIR"/test_*.sh; do
  [[ -f "$test_file" ]] || continue
  [[ "$(basename "$test_file")" != "run_tests.sh" ]] || continue

  if "$BASH" "$test_file" "$SKILL_DIR"; then
    echo "  OK: $(basename "$test_file")"
  else
    echo "  FAIL: $(basename "$test_file")"
    TEST_FAILURES=$((TEST_FAILURES + 1))
  fi
  echo ""
done

if [[ "$TEST_FAILURES" -gt 0 ]]; then
  echo "$TEST_FAILURES test file(s) failed"
  exit 1
fi

echo "All test files passed"
