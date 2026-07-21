---
name: ascii-banner-replace
description: Replace or trim ASCII art banners in source code (e.g. figlet banners in help text)
---

## When to Use
Use when asked to replace, trim, or modify an ASCII art banner in a codebase — e.g., "should only be WIKI" (trim "WIKI AGENT" to "WIKI").

## Procedure
1. Locate the banner: grep for distinctive line fragments from the art (e.g., `_ __   ___`), not the word it spells.
2. Identify the rendering context: is it a JS/TS template literal, a raw heredoc, a Python triple-quoted string? This determines escape rules.
3. To regenerate cleanly, use `npx --yes figlet-cli -f <Font> "<TEXT>"` (Font is case-sensitive; e.g., `Standard`, `Ghost`, `Big`). List with `npx figlet-cli --list`.
4. **Escape backslashes** if the banner lives inside a template literal or any string that processes escapes: every `\` becomes `\\`. Failing to do this silently corrupts the output (backslash + next char consumed). This is the #1 pitfall.
5. Preserve left-indent alignment if the original had leading spaces for centering.
6. Rebuild (if compiled: `npm run build`) and run the command that prints the banner to verify rendering before yielding.

## Pitfalls
- `figlet-cli` font names are case-sensitive (`Ghost` not `ghost`).
- Not all figlet fonts are installed; check `--list` before assuming a specific font.
- The original art may be hand-drawn, not from any standard font — don't waste time brute-force matching the exact font; pick a clean replacement if the user doesn't require font fidelity.
- In TS strict mode, unused vars are allowed (`noUnusedLocals: false` in wiki-agent) but the build still catches syntax errors from bad escaping.
