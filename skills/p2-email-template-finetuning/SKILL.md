---
name: p2-email-template-finetuning
description: "Apply wave design finetuning to P2 email templates in the correct default/ variant folder, not standard/"
---

# P2 Email Template Finetuning

## Critical Path Rule
P2 emails render from `module/Application/view/email/<category>/<name>/default/html.phtml` — **never** `standard/`.

## How to Apply Finetuning

1. **Identify the correct file**: `module/Application/view/email/<category>/<name>/default/html.phtml`
2. **Translate the intent to the wave design layout**, not copy verbatim from standard/:
   - Benefits lists → green-check-mark-circle.png inline spans (not bordered table grids)
   - User images → `userPicEmail()` with circular `border-radius:50%` display
   - Logo → `$this->projectImage($project_id, 'email_dark')` in hero section
3. **Verify with `php -l`** after every edit
4. **Run `php -l` on all changed files** before committing

## Confluence Task Reference
Finetuning items may be tracked on a Confluence page. Ask the user for the page ID and cloudId if ticket tracking is needed.

## Logo-Dark Fix — Check ALL Variants

`projectImage($id, 'email')` auto-selects the logo based on `project_color_email` config. For P2 this resolves to the **bright** logo (`project_logo_bright_background`), which is illegible on colored hero backgrounds.

`projectImage($id, 'email_dark')` always returns `project_logo_dark_background` (logo-dark.png) — the correct variant for colored hero sections.

**Gotcha:** When applying the logo-dark fix, check **both** `html.phtml` AND `mobile.phtml` in each variant folder (`default/`, `<whitelabel-variant>/`). A prior wave-design pass fixed `html.phtml` but missed the mobile variants, causing a Blocker bug.

Find all mismatches with:
```bash
grep -rn "projectImage([^)]*['\"]email['\"]" module/Application/view/email/
```
Then change every hit on a colored hero to `'email_dark'`.

## Common Finetuning Changes
- **Logo-dark**: `projectImage($project_id, 'email')` → `projectImage($project_id, 'email_dark')` in all default/ hero sections (html AND mobile)
- **User image size**: `userPicEmail(..., '170x170', ...)` → `'220x220'` + increase CSS display size (120px→160px, 85px→120px)
- **Benefits list**: Green checkmark spans with `email_premium_features_text_1` through `_5`
- **Vote fix (#5)**: Add Username (age) + `email_user_vote_text_5`, remove `text_3` + neighborhood row
- **Welcome spacing (#2)**: Extra `<br />` between `text_6` and icons table
- **EmailTemplate4 color_dark (#29)**: Already in HEAD, do not revert
