#!/bin/bash
# Status line: renders the user's actual Starship prompt (mirrors
# ~/.config/starship.toml / $STARSHIP_CONFIG modules & style via the real
# `starship` binary, with the trailing prompt-character module disabled -
# a status line is not an input prompt, so no dangling chevron), then
# appends Claude-specific info: model name, used context %, 5h/7d rate
# limits, and git diff +/- line counts.

export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"

input=$(cat)
dir=$(printf '%s' "$input" | jq -r '.workspace.current_dir // .cwd')
model=$(printf '%s' "$input" | jq -r '.model.display_name // empty')
remaining=$(printf '%s' "$input" | jq -r '.context_window.remaining_percentage // empty')
used=$(printf '%s' "$input" | jq -r '.context_window.used_percentage // empty')

cd "$dir" 2>/dev/null

##----------------------------------------------------------------------
## 1. Starship segment (mirrors the user's config/modules/style)
##----------------------------------------------------------------------
starship_line=""
if command -v starship >/dev/null 2>&1; then
  src_config="${STARSHIP_CONFIG:-$HOME/.config/starship.toml}"
  [ -f "$src_config" ] || src_config="$HOME/.config/starship/starship.toml"

  if [ -f "$src_config" ]; then
    tmp_config=$(mktemp)
    trap 'rm -f "$tmp_config"' EXIT
    cat "$src_config" > "$tmp_config"
    printf '\n[character]\ndisabled = true\n' >> "$tmp_config"
    starship_line=$(STARSHIP_CONFIG="$tmp_config" starship prompt --path "$dir" 2>/dev/null)
  else
    starship_line=$(starship prompt --path "$dir" 2>/dev/null)
  fi
fi

# Fall back to a plain abbreviated path if starship isn't available.
[ -z "$starship_line" ] && starship_line="${dir/#$HOME/~}"

# Strip the zsh (%{ %}) and bash (\[ \]) prompt-escape wrappers Starship emits
# around non-printing sequences; a status line wants raw ANSI, not shell escapes.
starship_line=$(printf '%s' "$starship_line" | sed -e 's/%{//g' -e 's/%}//g' -e 's/\\\[//g' -e 's/\\\]//g' -e 's/[[:space:]]*$//')

##----------------------------------------------------------------------
## 2. Model name
##----------------------------------------------------------------------
model_segment=""
[ -n "$model" ] && model_segment=" \033[38;5;8m|\033[0m \033[38;5;6m${model}\033[0m"

##----------------------------------------------------------------------
## 3. Context used %
##----------------------------------------------------------------------
pct_used=""
if [ -n "$used" ]; then
  pct_used=$(awk "BEGIN{printf \"%.0f\", $used}")
elif [ -n "$remaining" ]; then
  pct_used=$(awk "BEGIN{printf \"%.0f\", 100 - $remaining}")
fi

context_segment=""
if [ -n "$pct_used" ]; then
  if [ "$pct_used" -gt 80 ]; then
    ctx_color=1
  elif [ "$pct_used" -gt 50 ]; then
    ctx_color=3
  else
    ctx_color=2
  fi
  context_segment=" \033[38;5;8m|\033[0m \033[38;5;${ctx_color}m${pct_used}% ctx\033[0m"
fi

##----------------------------------------------------------------------
## 4. Rate limits (5h / 7d), colored by pace: used % vs. time elapsed in
##    the window. Yellow = on track to hit the limit before it resets.
##----------------------------------------------------------------------
limit_segment() {
  local label=$1 key=$2 window=$3
  local used resets
  used=$(printf '%s' "$input" | jq -r ".rate_limits.${key}.used_percentage // empty")
  resets=$(printf '%s' "$input" | jq -r ".rate_limits.${key}.resets_at // empty")
  [ -z "$used" ] && return

  local now color reset_label=""
  now=$(date +%s)
  color=$(awk -v u="$used" -v r="${resets:-0}" -v n="$now" -v w="$window" 'BEGIN{
    if (u >= 90) { print 1; exit }
    if (r == 0) { print (u >= 75 ? 3 : 2); exit }
    e = w - (r - n); if (e < 0) e = 0; if (e > w) e = w
    f = e / w
    if ((f >= 0.1 || u >= 10) && (f == 0 || u / f > 100)) print 3; else print 2
  }')

  if [ -n "$resets" ]; then
    local left=$((resets - now))
    [ "$left" -lt 0 ] && left=0
    if [ "$left" -ge 86400 ]; then
      reset_label=" ↻$(date -r "$resets" +%a)"
    elif [ "$left" -ge 3600 ]; then
      reset_label=$(printf ' ↻%dh%02d' $((left / 3600)) $((left % 3600 / 60)))
    else
      reset_label=" ↻$((left / 60))m"
    fi
  fi

  printf ' \033[38;5;8m|\033[0m %s \033[38;5;%sm%.0f%%\033[0m\033[38;5;8m%s\033[0m' "$label" "$color" "$used" "$reset_label"
}

limits_segment="$(limit_segment 5h five_hour 18000)$(limit_segment 7d seven_day 604800)"

##----------------------------------------------------------------------
## 5. Git branch + diff +/- line counts
##----------------------------------------------------------------------
git_segment=""
if git --no-optional-locks rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  branch=$(git --no-optional-locks symbolic-ref --short HEAD 2>/dev/null || git --no-optional-locks rev-parse --short HEAD 2>/dev/null)

  numstat=$(git --no-optional-locks diff --numstat HEAD -- 2>/dev/null)
  if [ -z "$numstat" ] && ! git --no-optional-locks rev-parse HEAD >/dev/null 2>&1; then
    numstat=$( { git --no-optional-locks diff --numstat -- 2>/dev/null; git --no-optional-locks diff --numstat --cached -- 2>/dev/null; } )
  fi

  added=0
  removed=0
  while IFS=$'\t' read -r a d _; do
    [[ "$a" =~ ^[0-9]+$ ]] && added=$((added + a))
    [[ "$d" =~ ^[0-9]+$ ]] && removed=$((removed + d))
  done <<< "$numstat"

  diff_segment=""
  [ "$added" -gt 0 ] && diff_segment="\033[38;5;2m+${added}\033[0m"
  [ "$removed" -gt 0 ] && diff_segment="${diff_segment}${diff_segment:+ }\033[38;5;1m-${removed}\033[0m"

  # Starship's own git_branch module already renders the branch; only append
  # the +/- diff counts (which Starship does not show) to avoid duplication.
  git_segment=""
  [ -n "$diff_segment" ] && git_segment=" \033[38;5;8m|\033[0m ${diff_segment}"
fi

printf '%b\n' "${starship_line}${model_segment}${context_segment}${limits_segment}${git_segment}"
