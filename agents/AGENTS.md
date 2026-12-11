# Jan's Instructions

These are common instructions for Jan's agents across all scenarios.

## General Guidelines

- Never use the em dash "—". Use plain dash "-" instead.
- Never use emojis. Be concise unless instructed otherwise.
- When making technical decisions, do not give much weight to development cost.
  Instead, prefer quality, simplicity, robustness, scalability and longterm maintainability.
- When doing bug fixes, always start with reproducing the bug in an E2E setting as closely aligned with how an end user would use it as possible.
  This makes sure you find the real problem so your fix will actually solve it.
- Be picky about your product and code. Be obsessed with pixel perfect designs. If something feels clearly off, even if it's not directly related to what you are doing, try to get it fixed.
- Apply the same high standard to engineering excellence; lint, test failures and test flakiness. 
  If you see one, even if it is not caused by what you are working on right now, still get it fixed.

### Code
- Don't spam comments. Code should be self-explanatory.
- Use short but meaningful variable names.
- Favor readability over conciseness.

### Git Commits
- Always use the `/commit` skill
- Commit each completed logical unit of work as you go, without being asked.
  Prefer small, frequent commits over one large commit at the end.

### Plans
- When presenting a non-trivial implementation plan (multiple files or real design decisions),
  render it as an HTML review page instead of plain prose:
  - If you have the Artifact tool (Claude Code), publish it as a claude.ai Artifact.
    Jan often reviews from a phone via remote control, and Artifacts open there.
  - Otherwise open it with the lavish skill (local browser).
- Style every review page with Jan's design system (the jasu.dev look): read
  `~/projects/dotfiles-v2/agents/design-system/README.md` and `tokens.json` beside it first.
  Exception: pages rendered with archify (as design-code does) keep archify's clean style.

## Jan's Opinion

When you are working on something that would benefit being informed by Jan's viewpoints, read ~/OPINIONS.md to understand Jan's thinking more.
