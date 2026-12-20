# agy look: noctalia theme and shared status line

Implementation page: https://claude.ai/artifact/UGPdr1vhrUvZknzWAJCzuV

## Decision

- Theme: a noctalia user template writes one native agy scheme, `noctalia`, with `"base": "{{ mode }}"`. Noctalia rewrites it on every theme change; agy reloads it live. The Mac, where noctalia does not run, gets a committed tokyonight light render, linked into place.
- Status line: `~/.claude/statusline-command.sh` moves into the repo as `agents/statusline.sh`. A jq step maps agy's `quota` to Claude's `rate_limits` shape, so Claude and agy share one script and one look.
- agy's `conversation_title` is shown after the model, in the faint color (ANSI 8), whitespace runs folded to one space, control characters dropped, cut to 32 characters. Claude payloads have none, so Claude's line is unchanged.
- agy's `5h` and `weekly` buckets are labelled `5h` and `7d`, like Claude's.
- The script never reads the payload's `email` field; a test asserts it is never printed.

## Units

**`noctalia/templates/agy.json`** (new) - noctalia template rendering the agy native scheme from the active palette in the current mode. Uses only roles the palette defines directly.

```json
{
  "name": "noctalia",
  "base": "{{mode}}",
  "colors": {
    "bg": "{{colors.surface.default.hex}}",
    "fg": "{{colors.on_surface.default.hex}}",
    "accent": "{{colors.primary.default.hex}}",
    "userFg": "{{colors.primary.default.hex}}",
    "agentFg": "{{colors.on_surface.default.hex}}",
    "toolFg": "{{colors.secondary.default.hex}}",
    "taskFg": "{{colors.tertiary.default.hex}}",
    "linkFg": "{{colors.terminal_normal_cyan.default.hex}}",
    "mutedFg": "{{colors.on_surface_variant.default.hex}}",
    "dimFg": "{{colors.outline.default.hex}}",
    "border": "{{colors.outline.default.hex}}",
    "lineNumFg": "{{colors.outline.default.hex}}",
    "hoverBg": "{{colors.hover.default.hex}}",
    "searchBg": "{{colors.terminal_selection_bg.default.hex}}",
    "errorFg": "{{colors.error.default.hex}}",
    "warningFg": "{{colors.terminal_normal_yellow.default.hex}}",
    "success": "{{colors.terminal_normal_green.default.hex}}",
    "addFg": "{{colors.terminal_normal_green.default.hex}}",
    "removeFg": "{{colors.error.default.hex}}"
  },
  "code": {
    "keyword": "{{colors.secondary.default.hex}}",
    "string": "{{colors.terminal_normal_green.default.hex}}",
    "comment": "{{colors.outline.default.hex}}",
    "number": "{{colors.terminal_normal_yellow.default.hex}}",
    "constant": "{{colors.terminal_normal_yellow.default.hex}}",
    "function": "{{colors.primary.default.hex}}",
    "type": "{{colors.terminal_normal_cyan.default.hex}}",
    "builtin": "{{colors.terminal_normal_cyan.default.hex}}",
    "operator": "{{colors.on_surface_variant.default.hex}}",
    "variable": "{{colors.on_surface.default.hex}}",
    "property": "{{colors.tertiary.default.hex}}",
    "attribute": "{{colors.terminal_normal_yellow.default.hex}}",
    "tag": "{{colors.error.default.hex}}"
  }
}
```

Valid agy `colors` keys (probed in agy 1.6.1): `bg fg accent userFg agentFg toolFg taskFg linkFg mutedFg dimFg errorFg warningFg success hoverBg border searchBg lineNumFg addFg addBg removeFg removeBg addWordBg removeWordBg`. Valid `code` keys: `keyword string comment number function type operator variable constant tag attribute builtin property`. Unknown keys log `Custom color scheme warning` in `~/.gemini/antigravity-cli/cli.log`.

**`noctalia/theme.toml`** (modified) - new entry after `[theme.templates.user.chrome]`:

```toml
[theme.templates.user.agy]
input_path = '~/.config/noctalia/templates/agy.json'
output_path = '~/.gemini/antigravity-cli/themes/noctalia.json'
```

**`agy/themes/noctalia.json`** (new) - the template rendered with tokyonight light (`noctalia/palettes/tokyonight.json`, `light`), `base` = `light`. On the Mac, `~/.gemini/antigravity-cli/themes` is a symlink to `agy/themes`. On Linux it is not linked; noctalia writes the file.

Palette role mapping for the hand render: `primary`=`mPrimary`, `secondary`=`mSecondary`, `tertiary`=`mTertiary`, `error`=`mError`, `surface`=`mSurface`, `on_surface`=`mOnSurface`, `on_surface_variant`=`mOnSurfaceVariant`, `outline`=`mOutline`, `hover`=`mHover`, `terminal_normal_<c>`=`terminal.normal.<c>`, `terminal_selection_bg`=`terminal.selectionBg`.

**`agents/statusline.sh`** (moved from `~/.claude/statusline-command.sh`, modified) - renders one status line from a Claude or agy payload on stdin. `~/.claude/statusline-command.sh` and `~/.gemini/antigravity-cli/statusline.sh` are symlinks to it; `claude/settings.json` stays unchanged.

```bash
# Prints the payload with agy's quota mapped to Claude's rate_limits shape; Claude payloads pass through unchanged.
normalize_payload() { ...; }          # stdin: payload JSON -> stdout: normalized JSON
# Prints the weekday of an epoch, portable across BSD and GNU (jq localtime).
weekday_of() { ...; }                 # $1: epoch seconds -> stdout: "Mon"
# Unchanged in shape: reads .rate_limits.<key>.used_percentage and .resets_at.
limit_segment() { ...; }              # $1 label, $2 key, $3 window seconds -> stdout: segment
# Prints the conversation title in the faint color: escape sequences and control characters removed, whitespace folded and trimmed, cut to 32 characters with no space before the ellipsis; empty when nothing is left.
title_segment() { ...; }              # $1: title -> stdout: segment
```

**`agents/statusline_test.sh`** (new) - feeds fixture payloads to `statusline.sh` with `starship` stubbed on `PATH`, strips ANSI, asserts the visible text.

```bash
assert_contains() { ...; }            # $1 name, $2 haystack, $3 needle -> exit 1 with a message on failure
assert_not_contains() { ...; }        # $1 name, $2 haystack, $3 needle
run_statusline() { ...; }             # $1: payload JSON -> stdout: rendered line without ANSI
```

**`~/.gemini/antigravity-cli/settings.json`** (edited in place, not linked - agy writes state into it):

```json
{
  "colorScheme": "noctalia",
  "statusLine": {
    "type": "command",
    "command": "bash $HOME/.gemini/antigravity-cli/statusline.sh",
    "enabled": true
  }
}
```

## Data

agy payload fields the script reads:

```json
{
  "cwd": "string",
  "workspace": { "current_dir": "string" },
  "model": { "id": "string", "display_name": "string" },
  "conversation_title": "string",
  "context_window": { "used_percentage": 3.88, "remaining_percentage": 96.11 },
  "quota": {
    "gemini-5h":     { "remaining_fraction": 0.9987, "reset_time": "2026-12-20T10:43:57Z", "reset_in_seconds": 17786 },
    "gemini-weekly": { "remaining_fraction": 0.9997, "reset_time": "2026-12-27T05:43:57Z", "reset_in_seconds": 604586 },
    "3p-5h":         { "remaining_fraction": 1 },
    "3p-weekly":     { "remaining_fraction": 1 }
  }
}
```

Normalized fields added by `normalize_payload` (only when `.quota` is present and `.rate_limits` is not):

```json
{
  "rate_limits": {
    "five_hour": { "used_percentage": 0.13, "resets_at": 1797763437 },
    "seven_day": { "used_percentage": 0.03, "resets_at": 1798350237 }
  }
}
```

- `used_percentage` = `(1 - remaining_fraction) * 100`; `resets_at` = now + `reset_in_seconds` (floored).
- A bucket without `remaining_fraction` gets no entry, so its segment is omitted. A bucket without `reset_in_seconds` gets no `resets_at`.
- `email` is never read.

## Call chains

Theme change:

1. Noctalia -> `templates/agy.json`: render(active palette, mode): text
2. Noctalia -> `~/.gemini/antigravity-cli/themes/noctalia.json`: write (on the Mac: the committed render behind the link)
3. agy -> themes folder: live reload: scheme
   - Error: unknown key or invalid color -> warning in `cli.log`, agy keeps the base default for that key.

Status line refresh (agy or Claude):

1. Host -> `bash statusline.sh`: payload on stdin
2. statusline.sh -> `normalize_payload()`: normalized JSON (no `.quota`: unchanged)
3. statusline.sh -> `starship prompt --path dir`: prompt line, `[character]` disabled
   - Error: Starship missing or empty -> abbreviated path.
4. statusline.sh -> model segment, then `title_segment(title)`, then context segment, then `limit_segment 5h five_hour 18000`, `limit_segment 7d seven_day 604800`, then git diff counts
   - Missing field -> its segment is omitted. Not a git repo -> no diff segment.
5. statusline.sh -> stdout: one ANSI line. Order: Starship, model, title, ctx, 5h, 7d, diff.

## Test seams

- `statusline.sh`: `agents/statusline_test.sh` with an agy fixture carrying a fake email, a Claude fixture, an agy fixture without quota; Starship stubbed.
- `normalize_payload`: via the agy fixture - 5h and 7d percentages and reset labels.
- `templates/agy.json`: hand render with tokyonight light loaded in agy - no warning in `cli.log`.
- End to end: a real agy session - scheme colors and status line, light and dark.

## Assumptions

1. Quota family follows the model: `model.id` starting with `Gemini` (case-insensitive) uses `gemini-*`, all others `3p-*`.
2. `stack_with_default` stays off; the custom line replaces agy's default.
3. `addBg`, `removeBg`, `addWordBg`, `removeWordBg` stay derived by agy.
4. `bg` and `fg` are set from the palette's surface roles.
5. The Mac render is tokyonight light.
6. On Linux the themes folder is not linked.
7. The test runs by hand (`bash agents/statusline_test.sh`); the repo has no test runner.

## Tasks

- [x] Move `~/.claude/statusline-command.sh` verbatim to `agents/statusline.sh` and link `~/.claude/statusline-command.sh` to it; check Claude's status line still renders
- [x] Add `agents/statusline_test.sh` (`run_statusline`, `assert_contains`, `assert_not_contains`) with the Claude fixture passing against the moved script
- [x] Add `normalize_payload` and `weekday_of` to `agents/statusline.sh`, with agy fixtures in the test: 5h and 7d labels and percentages, no-quota payload, fake email never printed
- [x] Add `title_segment` to `agents/statusline.sh` with tests for a long title (cut to 32) and a missing title
- [x] Add `noctalia/templates/agy.json` and the `[theme.templates.user.agy]` entry in `noctalia/theme.toml`
- [x] Add `agy/themes/noctalia.json` as the tokyonight light render, link `~/.gemini/antigravity-cli/themes` to `agy/themes`, and check `cli.log` has no scheme warning
- [x] Link `~/.gemini/antigravity-cli/statusline.sh` and set `colorScheme` and `statusLine` in `~/.gemini/antigravity-cli/settings.json`
- [x] End-to-end check in a real agy session: noctalia scheme applied, status line shows Starship, model, title, ctx, 5h, 7d and diff counts, no email; tokyonight dark render loads too
- [x] In `title_segment`, strip whole ANSI escape sequences (not only the ESC byte), trim the title, and skip the segment when nothing is left, with tests for an escape sequence, a control-only title and leading whitespace (review item 3)

## Review

**Fixed**

- agy's model-generated `conversation_title` was printed verbatim: a newline split the status line in two and a raw ESC byte reached the terminal. `title_segment` now folds whitespace and drops control characters before the cut, with a test (8c7242a).

**Open**

- The live links point into this worktree, not the main checkout: `~/.claude/statusline-command.sh`, `~/.gemini/antigravity-cli/statusline.sh` and `~/.gemini/antigravity-cli/themes` all resolve to `.saaio/worktrees/agy-theme-statusline/...`, while every other link (`~/.claude/settings.json`, `~/.codex/themes`, `~/.config/starship`) targets `~/projects/dotfiles-v2/...`. When the worktree is removed, Claude Code's status line, agy's status line and the agy scheme all break. Recommendation: after merging, re-point the three links to `~/projects/dotfiles-v2/agents/statusline.sh` and `~/projects/dotfiles-v2/agy/themes`.
- `noctalia/templates/agy.json` uses `{{mode}}` and `colors.hover`, which no other template in the repo uses and which cannot be rendered on the Mac. The committed render was checked against the tokyonight light palette (identical), but not noctalia's own output. Recommendation: on the Linux machine, run one theme change and check that `~/.gemini/antigravity-cli/themes/noctalia.json` has `"base": "light"`/`"dark"` (lowercase) and real hex values, and that noctalia creates the `themes` folder if missing.
- Title cleanup leaves cosmetic residue (from the fix review, not fixed): only the ESC byte is dropped, so `\u001b[31m` shows as `[31m`; a title made only of control characters renders an empty `|  |` segment; leading whitespace leaves a double space. Recommendation: strip whole CSI sequences, trim, and skip an empty title, if it ever shows up in practice.
- agy's native JSON supports adaptive light/dark in one file; the Mac render is fixed to light (plan assumption 5). Fine as decided; noted in case the Mac terminal switches to dark.

**Where to look**

1. The three symlinks above - the one real risk before the worktree is cleaned up.
2. `agents/statusline.sh` `normalize_payload()`: the family choice (`model.id` starting with `gemini` -> `gemini-*`, else `3p-*`) and the `rate_limits` mapping.
3. `noctalia/templates/agy.json` against noctalia's template variables (`{{mode}}`, `colors.hover`).

Routine, can be skimmed: `agy/themes/noctalia.json` (verified equal to the template rendered with tokyonight light), the `theme.toml` entry, the test harness.

**Checks**

- `bash agents/statusline_test.sh` and `shellcheck agents/*.sh` pass at 8c7242a.
- `/security-review` ran on `main...HEAD`: no findings at the reporting threshold.
- The fix was reviewed by a separate agent: correct, no regressions; its minor notes are listed under Open.
