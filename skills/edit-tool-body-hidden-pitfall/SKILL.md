---
name: edit-tool-body-hidden-pitfall
description: "Workaround for the edit tool rejecting hunks against line numbers hidden inside a structural-summary read (collapsed bodies with a fresh tag still won't display them)."
---

# edit tool: structural-summary hides bodies, hunk claims get rejected

## Symptom

`edit` fails with:
> This edit targets line(s) N..M of <file> that were not shown in the read/search output for `<file>#TAG>` — a partial range, a search hit, or a structural summary that collapsed bodies was displayed, not those exact lines. Re-read those lines, then re-issue the edit against the fresh tag.

The tag is fresh (`#TAG` matches your latest read), so it looks valid — but the read returned a **structural summary** with `..`/`…` placeholders, and your hunk targets a line *inside* the collapsed region.

## Why

`read <file>` (no selector) on a parseable file returns a structural summary: declarations kept, bodies collapsed to `..` or `…`. The snapshot tag is real, but the exact line TEXT for body lines was never shown.

`read <file>:50-80` (offset/limit) on the same file **does** display body lines and mints a tag that authorizes hunks inside the range.

## Fix

Before authoring a hunk that targets any line inside a function/method body or a multi-line construct:

1. `read <file>:<start>-<end>` (offset/limit, NOT a structural read) covering every line you intend to touch.
2. Re-issue the edit; the new tag authorizes the range you actually saw.

For surgical cases where you only need to know "is this still `loop = asyncio.get_running_loop()`", `bash` + `sed -n 'A,Bp' <file>` is faster than the read/edit dance — but the read-with-limits path is the canonical fix.

## Anti-patterns to avoid

- Trusting the structural summary's tag for hunk claims inside a function body.
- Using `:raw` selector expecting it to display body lines — `:raw` only bypasses the summary rendering, not the structural collapse.
- Authoring a hunk based on memory of what was on a line from a prior conversation or earlier read.
