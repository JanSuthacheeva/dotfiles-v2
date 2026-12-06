#!/usr/bin/env bash
# Turns the hex colors Noctalia writes into the [r, g, b] arrays a Chrome
# theme manifest needs. Usage: chrome-theme.sh [rendered-template] [out-dir]
set -euo pipefail

src="${1:-$HOME/.cache/noctalia/chrome-theme.json}"
out="${2:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/chrome}"
hex='"#([0-9a-fA-F]{2})([0-9a-fA-F]{2})([0-9a-fA-F]{2})"'

mkdir -p "$out"
while IFS= read -r line; do
  if [[ $line =~ $hex ]]; then
    rgb="[$((16#${BASH_REMATCH[1]})), $((16#${BASH_REMATCH[2]})), $((16#${BASH_REMATCH[3]}))]"
    line=${line/"${BASH_REMATCH[0]}"/$rgb}
  fi
  printf '%s\n' "$line"
done < "$src" > "$out/manifest.json"
