# jasu.dev

Engineering in the age of AI. Understanding over shortcuts.

The look of [jasu.dev](https://jasu.dev): a quiet reading page in the Nord palette with one purple accent. It is built for reading, not for show. Use it for every page made for Jan: plans, design reviews, reports, explainers. Taken from the site's stylesheet (Hugo PaperMod with a Nord theme); the site has no logo, so the name is set in type.

These files are the source. The claude.ai design system (https://claude.ai/artifact/227krLBkUmJQEGegpdTV6N) is a copy for Claude's Slides and Design types; change these first, then sync it.

## Voice

- Plain, short, direct sentences. First person where it is Jan's own view.
- Say what something is and why it matters; no hype, no filler.
- Real names, real numbers, real file paths. No lorem ipsum.
- Never an em dash; use a plain hyphen. No emoji.

## Visual foundations

- **One reading column**, `main-width` (720px) wide, centred, with at least 16px side gutter. Wider content (tables, diagrams, code) scrolls inside its own box.
- **Surface and cards.** The page is `surface`. Groups of content sit in cards: `card` fill, 1px `border`, `radius`, `gap` padding (`gap-phone` on phones), `gap` between cards. No shadows anywhere.
- **Type is system sans** (`sans`) at 18px / 1.6 for body. One `page-title` per page (800 weight, tight -0.03em tracking). Card headings use `entry-title`. Dates and secondary facts use `meta` in `muted`. Code uses `mono`.
- **Accent with restraint.** `accent` marks the one thing that matters most in a view: a category or status pill, the recommended option, a focus ring. Pills are `radius-pill`, `pill` type, `accent` fill with `on-accent` text. `accent-warm` is a rare second highlight.
- **Links** are `link`, underlined 1px with a 0.18em offset.
- **State colours** come from Nord: `constructive` (done, added), `warning` (open risk), `critical` (blocked, removed). Use them as fills, stripes or icons with ink text; only the dark theme lets them carry text on their own.
- **Code.** Inline code: `code-bg` fill, `code-ink` text, `radius-code`. Blocks: `code-block` fill in both themes, light text, `radius`.
- **Light by default.** Every colour has a light and a dark value; the dark theme is Nord's polar night. Pages open in light even when the device is set to dark, and switch to dark only when the viewer picks it explicitly.

## Iconography

None of its own. Where an icon is needed, use simple 24px stroke icons (2px stroke, round caps), as the site's theme toggle does, coloured `ink` or `muted`.

## Using it on a page

Copy the tokens into `:root` custom properties (light values, `color-scheme: light`) and redefine them for dark only under `:root[data-theme="dark"]` (with `color-scheme: dark`). Leave out any `prefers-color-scheme: dark` block, so a dark device still gets the light page. Set `body { background: var(--surface); color: var(--ink) }`, and build every component from those tokens.
