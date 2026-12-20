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

agy_quota="{
  \"3p-5h\": {\"remaining_fraction\": 0.5, \"reset_in_seconds\": 630},
  \"3p-weekly\": {\"remaining_fraction\": 0.9, \"reset_in_seconds\": 7300},
  \"gemini-5h\": {\"remaining_fraction\": 0.75, \"reset_time\": \"2026-12-20T10:43:57Z\", \"reset_in_seconds\": 1830},
  \"gemini-weekly\": {\"remaining_fraction\": 0.96, \"reset_time\": \"2026-12-27T05:43:57Z\", \"reset_in_seconds\": 300000}
}"

gemini=$(run_statusline "{
  \"cwd\": \"$tmp/work\",
  \"model\": {\"id\": \"Gemini Helium (Medium)\", \"display_name\": \"Gemini Helium (Medium)\"},
  \"context_window\": {\"used_percentage\": 3.88, \"remaining_percentage\": 96.12},
  \"quota\": $agy_quota,
  \"email\": \"someone@example.com\"
}")
assert_contains agy-gemini "$gemini" "STARSHIP | Gemini Helium (Medium) | 4% ctx"
assert_contains agy-gemini "$gemini" "| 5h 25% ↻30m"
assert_contains agy-gemini "$gemini" "| 7d 4% ↻$(jq -rn --argjson t $((now + 300000)) '$t | localtime | strftime("%a")')"
assert_not_contains agy-gemini "$gemini" "someone@example.com"
assert_not_contains agy-gemini "$gemini" "example.com"

claude_on_agy=$(run_statusline "{
  \"cwd\": \"$tmp/work\",
  \"model\": {\"id\": \"Claude Opus 5.5 (Thinking)\", \"display_name\": \"Claude Opus 5.5 (Thinking)\"},
  \"context_window\": {\"used_percentage\": 10},
  \"quota\": $agy_quota
}")
assert_contains agy-3p "$claude_on_agy" "| 5h 50% ↻10m"
assert_contains agy-3p "$claude_on_agy" "| 7d 10% ↻2h01"

no_quota=$(run_statusline "{
  \"cwd\": \"$tmp/work\",
  \"model\": {\"id\": \"Gemini Helium (Medium)\", \"display_name\": \"Gemini Helium (Medium)\"},
  \"context_window\": {\"used_percentage\": 10},
  \"quota\": {\"gemini-5h\": {\"reset_in_seconds\": 1830}}
}")
assert_contains agy-no-quota "$no_quota" "| 10% ctx"
assert_not_contains agy-no-quota "$no_quota" "5h"
assert_not_contains agy-no-quota "$no_quota" "7d"

titled=$(run_statusline "{
  \"cwd\": \"$tmp/work\",
  \"model\": {\"display_name\": \"Gemini Helium (Medium)\"},
  \"conversation_title\": \"Responding To Test Prompt\",
  \"context_window\": {\"used_percentage\": 10}
}")
assert_contains agy-title "$titled" "| Gemini Helium (Medium) | Responding To Test Prompt | 10% ctx"

long_title=$(run_statusline "{
  \"cwd\": \"$tmp/work\",
  \"model\": {\"display_name\": \"Gemini Helium (Medium)\"},
  \"conversation_title\": \"Ein sehr langer Titel für das Gespräch über Themes\",
  \"context_window\": {\"used_percentage\": 10}
}")
assert_contains agy-long-title "$long_title" "| Ein sehr langer Titel für das G… | 10% ctx"

backslash_title=$(run_statusline "{
  \"cwd\": \"$tmp/work\",
  \"model\": {\"display_name\": \"Gemini\"},
  \"conversation_title\": \"Fix C:\\\\temp\\\\new paths\",
  \"context_window\": {\"used_percentage\": 10}
}")
assert_contains agy-backslash-title "$backslash_title" '| Fix C:\temp\new paths | 10% ctx'

control_title=$(printf '%s' "{
  \"cwd\": \"$tmp/work\",
  \"model\": {\"display_name\": \"Gemini\"},
  \"conversation_title\": \"Line one\\nline\\u001b[31m two\",
  \"context_window\": {\"used_percentage\": 10}
}" | PATH="$tmp/bin:$PATH" bash "$here/statusline.sh")
assert_not_contains agy-control-title "$control_title" $'\n'
assert_not_contains agy-control-title "$control_title" $'\033[31m'
assert_contains agy-control-title "$(printf '%s' "$control_title" | sed $'s/\033\\[[0-9;]*m//g')" "| Line one line two | 10% ctx"

osc_title=$(run_statusline "{
  \"cwd\": \"$tmp/work\",
  \"model\": {\"display_name\": \"Gemini\"},
  \"conversation_title\": \"\\u001b]0;pwned\\u0007Tidy up\",
  \"context_window\": {\"used_percentage\": 10}
}")
assert_contains agy-osc-title "$osc_title" "| Gemini | Tidy up | 10% ctx"

empty_title=$(run_statusline "{
  \"cwd\": \"$tmp/work\",
  \"model\": {\"display_name\": \"Gemini\"},
  \"conversation_title\": \" \\u001b[0m\\u0007 \",
  \"context_window\": {\"used_percentage\": 10}
}")
assert_contains agy-empty-title "$empty_title" "| Gemini | 10% ctx"

padded_title=$(run_statusline "{
  \"cwd\": \"$tmp/work\",
  \"model\": {\"display_name\": \"Gemini\"},
  \"conversation_title\": \"   Hello there  \",
  \"context_window\": {\"used_percentage\": 10}
}")
assert_contains agy-padded-title "$padded_title" "| Gemini | Hello there | 10% ctx"

space_cut_title=$(run_statusline "{
  \"cwd\": \"$tmp/work\",
  \"model\": {\"display_name\": \"Gemini\"},
  \"conversation_title\": \"Update the readme and the note about it\",
  \"context_window\": {\"used_percentage\": 10}
}")
assert_contains agy-space-cut-title "$space_cut_title" "| Update the readme and the note… | 10% ctx"

odd_model=$(printf '%s' "{
  \"cwd\": \"$tmp/work\",
  \"model\": {\"display_name\": \"Gemini\\\\nano\\u001b[31m Pro\\n\"},
  \"context_window\": {\"used_percentage\": 10}
}" | PATH="$tmp/bin:$PATH" bash "$here/statusline.sh")
assert_not_contains agy-odd-model "$odd_model" $'\033[31m'
assert_contains agy-odd-model "$(printf '%s' "$odd_model" | sed $'s/\033\\[[0-9;]*m//g')" '| Gemini\nano Pro | 10% ctx'

assert_contains claude-no-title "$claude" "| Opus | 42% ctx"

if [ "$failures" -gt 0 ]; then
  printf '%d failure(s)\n' "$failures"
  exit 1
fi
echo "all passed"
