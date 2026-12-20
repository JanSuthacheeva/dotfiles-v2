#!/usr/bin/env bash
# Tests for statusline.sh. Run: bash agents/statusline_test.sh
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin" "$tmp/work"
printf '#!/bin/sh\necho STARSHIP\n' > "$tmp/bin/starship"
chmod +x "$tmp/bin/starship"

failures=0
now=$(date +%s)

run_statusline() {
  printf '%s' "$1" | PATH="$tmp/bin:$PATH" bash "$here/statusline.sh" | sed $'s/\033\\[[0-9;]*m//g'
}

assert_contains() {
  if [[ $2 != *"$3"* ]]; then
    printf 'FAIL %s: expected %q in %q\n' "$1" "$3" "$2"
    failures=$((failures + 1))
  fi
}

assert_not_contains() {
  if [[ $2 == *"$3"* ]]; then
    printf 'FAIL %s: did not expect %q in %q\n' "$1" "$3" "$2"
    failures=$((failures + 1))
  fi
}

claude=$(run_statusline "{
  \"cwd\": \"$tmp/work\",
  \"model\": {\"display_name\": \"Opus\"},
  \"context_window\": {\"used_percentage\": 42.4},
  \"rate_limits\": {
    \"five_hour\": {\"used_percentage\": 20, \"resets_at\": $((now + 1830))},
    \"seven_day\": {\"used_percentage\": 5, \"resets_at\": $((now + 300000))}
  }
}")
assert_contains claude "$claude" "STARSHIP | Opus | 42% ctx"
assert_contains claude "$claude" "| 5h 20% ↻30m"
assert_contains claude "$claude" "| 7d 5% ↻"

if [ "$failures" -gt 0 ]; then
  printf '%d failure(s)\n' "$failures"
  exit 1
fi
echo "all passed"
