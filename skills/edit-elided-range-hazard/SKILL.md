---
name: edit-elided-range-hazard
description: Avoid corrupting files when editing near structurally-elided ranges from read summaries
---

# Editing Near Elided Ranges from `read` Summaries

## Hazard

When `read` is called on a parseable file with **no selector**, it returns a structural summary: declarations kept, function bodies elided with `…`, and a footer naming recovery selectors. The line numbers in this summary are **renumbered from 1** and do NOT correspond to actual file positions for lines inside or adjacent to elided (`…`) regions.

If you issue `edit` SWAP/DEL ops using line numbers from the structural summary, they may target the **wrong lines** and corrupt the file — inserting new code into the middle of an unrelated constant array, for example.

## Safe Procedure

1. After a no-selector `read`, identify which ranges are elided (`…` or collapsed `N-M:` rows).
2. **Never** issue `edit` ops against line numbers that fall inside or immediately after an elided region as shown in the summary.
3. Re-read the target range with `:raw` to get true file line numbers:
   ```
   read path/to/file.php:90-125:raw
   ```
4. Use the line numbers from the `:raw` read for your `edit` ops.
5. After editing, re-read with `:raw` or run `php -l` to verify the file is intact before committing.

## Recovery

If a file is already corrupted by a mis-targeted edit:
- `git checkout HEAD -- path/to/file.php` to revert to last commit
- Re-read the correct range with `:raw`
- Re-apply edits against accurate line numbers

## Key Rule

**Structural summary line numbers ≠ actual file line numbers** for any line inside or after an elided region. Always `:raw` before editing such regions.
