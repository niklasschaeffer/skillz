---
name: jira-translation-label-subticket
description: "Use when a feature adds translation labels (textdomain + label pairs) that need a translation sub-ticket in a Jira project — creates the sub-ticket, registers labels on an i18n backend, and assigns to the translator."
---

# Jira Translation-Label Sub-Ticket Workflow

Create a sub-Jira-ticket for a feature's translation labels, create those labels on the project's i18n backend (textdomain + label only, no translation text), then update the Jira ticket with a table of the created labels (linking to each label's backend page) and assign it to the translator for translation.

## When to use

A feature adds new translation keys (labels in a textdomain) that need to be translated. This skill automates:
1. Creating a sub-ticket under the feature's parent Jira issue.
2. Creating the labels (textdomain + label only) on the project's i18n backend create-translation page.
3. Updating the sub-ticket with a Jira-table of the created labels and their backend links.
4. Assigning the sub-ticket to the translator.

## Inputs you must gather before starting

- **Parent Jira issue key** (e.g. `<PROJECT>-10344`) — the feature ticket the sub-ticket belongs to.
- **cloudId** — resolve via `mcp__jira_getaccessibleatlassianresources` or use the site hostname. Ask the user for their Atlassian site if not known.
- **Labels table** — the list of `{ textdomain, label }` pairs added by the feature. Source them from:
  - The Doctrine migration files under `module/DoctrineMigrations/src/Migrations/` (look for `INSERT INTO language_translation` or `language_translation` rows).
  - `dev/p<N>/statements.sql` (grep for `language_translation` + the feature's textdomain).
  - `.phtml` templates: `grep` for `$this->translate('label', 'textdomain')` calls in the feature's templates.
  - Produce a deduplicated list of `{ textdomain, label }` pairs. Do NOT include translation text — the translator fills that in.
- **Translator's accountId** — resolve via `mcp__jira_lookupjiraaccountid` with the translator's name. Ask the user who the translator is if not known.
- **Backend credentials** — read from environment, do NOT hardcode:
  - `<PROJECT>_BACKEND_EMAIL` (project-specific env var for the i18n backend)
  - `<PROJECT>_BACKEND_PASSWORD`
  - If env vars are not set, ask the user for the credentials at runtime. Never persist plaintext passwords in the skill or in memory (`retain`).
  - NOTE: the backend may already have an active session — check the snapshot first before filling a login form.

## Step 1 — Create the sub-Jira-ticket

Use `mcp__jira_createjiraissue` with:

- `cloudId`: the resolved cloudId
- `projectKey`: the parent ticket's project key (extract from the parent issue key prefix)
- `issueTypeName`: `Sub-Task` (use the display name; the issue type id may vary per project — check via `mcp__jira_getjiraprojectissuetypesmetadata` if `Sub-Task` is rejected)
- `parent`: the parent issue key (e.g. `<PROJECT>-10344`) — dedicated parameter, NOT inside additional_fields
- `summary`: `Translation labels for <parent summary short>`
- `description`: **table only** — no intro/outro text. Use wiki-markup table syntax with 4 columns (label, textdomain, backend-id, link) and placeholder links:

```
|| label || textdomain || backend-id || link ||
| <label example> | <textdomain> | | [Create on backend|<backend-i18n-create-url>] |
```

- `additional_fields`: **REQUIRED if the project enforces components** — copy the parent ticket's components, e.g. `{"components": [{"name": "<component>"}]}`. Fetch the parent with `mcp__jira_getjiraissue` `fields: ["*all"]` to read its `components` array.

After Step 2, update the description with the per-label detail-translation IDs and links.

## Step 2 — Create the labels on the i18n backend

Use the **browseros** MCP tools (NOT agent-browser / puppeteer). Flow:

1. Resolve credentials from `<PROJECT>_BACKEND_EMAIL` / `<PROJECT>_BACKEND_PASSWORD` env vars. If unset, ask the user at runtime. Never persist them. **Check the snapshot first** — the backend may already be logged in (no login form visible), in which case skip straight to navigation.
2. `mcp__browseros_tabs` `action: "new"` with `url: "<backend-url>"` to open the backend. Ask the user for the backend URL if not known.
3. If a login form is present, snapshot (`mcp__browseros_snapshot`), find the email + password field refs, and `mcp__browseros_act` `kind: "fill"` with the resolved credentials. Then click the submit button.
4. Navigate to `<backend-url>/i18n/createtranslation` via `mcp__browseros_navigate` `action: "url"`. The page has 3 elements: `textbox "textdomain"`, `textbox "label"`, `button "create"` — refs may vary, always snapshot to confirm.
5. For EACH `{ textdomain, label }` pair:
   a. `mcp__browseros_snapshot` to get fresh refs (skip if you just navigated and the snapshot is current).
   b. `mcp__browseros_act` `kind: "fill"` with `fields: [{"ref": "<textdomain-ref>", "value": "<textdomain>"}, {"ref": "<label-ref>", "value": "<label>"}]`.
   c. `mcp__browseros_act` `kind: "click"` on the create button ref.
   d. After submit, the page redirects to `/i18n/detailtranslation/<ID>` — this is the per-label backend link. Capture the ID from the URL in the diff/snapshot. If the diff is too large to inline, it's saved to a tool-output file; grep it for `detailtranslation/[0-9]*`.
   e. Navigate back to `<backend-url>/i18n/createtranslation` for the next label.
6. Collect the final list: `{ textdomain, label, detailTranslationId, backendLink }`.

### browseros tips

- Always `snapshot` before `act` — refs are invalidated after navigation and after large DOM changes.
- If a ref is not found, snapshot again and retry once. After 2 failures, describe the blocker and ask the user.
- Use `mcp__browseros_grep` over `content` to find a label's text on the page without dumping the full tree.
- Use `mcp__browseros_read` `format: "markdown"` to extract page text after submit to confirm success / capture a label id.
- Cookie banners / popups → dismiss and continue.
- Large diffs are saved to a tool-output file (`diff-*.md` in the browseros output directory) — grep them for the detail-translation ID.
- Transient 503 errors on the backend are just load glitches — retry the navigation.

## Step 3 — Update the Jira sub-ticket with the created labels + links

Use `mcp__jira_editjiraissue` to update the sub-ticket's description. **Use `contentFormat: "adf"` and pass an ADF document in `fields.description`** — the markdown content format escapes wiki-markup link brackets (`\[...\]`) so links don't render. ADF gives you proper tables and clickable links.

**The description should contain ONLY the table — no heading, no intro text, no outro.** The user prefers a minimal description.

**Table columns: `label`, `textdomain`, `backend-id`, `link`** (4 columns, with backend-id and link as separate columns).

The `editJiraIssue` schema requires a `fields` object (NOT top-level `description`/`assignee` keys). Set both description and assignee in one call:

```json
{
  "cloudId": "<cloudId>",
  "issueIdOrKey": "<sub-ticket-key>",
  "contentFormat": "adf",
  "fields": {
    "description": { "type": "doc", "version": 1, "content": [ <table only> ] },
    "assignee": { "accountId": "<translator-accountId>" }
  }
}
```

### ADF document structure for the label table (table only, 4 columns)

```
doc
└── table
    ├── tableRow (headers): label | textdomain | backend-id | link
    ├── tableRow (per label): label | textdomain | "<id>" | link("open", detailtranslation URL)
    └── ...
```

The `backend-id` cell contains a plain text node with the numeric ID. The `link` cell contains a text node with a `link` mark pointing to `<backend-url>/i18n/detailtranslation/<id>` and text `open`.

## Step 4 — Assign the sub-ticket to the translator

Set `fields.assignee.accountId` to the translator's accountId (resolved in the Inputs section) in the same `editJiraIssue` call as the description update (Step 3). If the accountId ever fails, re-resolve via `mcp__jira_lookupjiraaccountid`.

## Verification checklist

- [ ] Sub-ticket created under the correct parent, in the correct project, with required components.
- [ ] Description contains ONLY the 4-column table (label, textdomain, backend-id, link) — no intro/outro text. Renders as a proper table in Jira (use ADF, not wiki-markup via markdown format).
- [ ] Each label was created on the backend with textdomain + label only (no translation text).
- [ ] Per-label detail-translation IDs and links captured and added to the Jira description table.
- [ ] Sub-ticket assigned to the translator.
- [ ] Reply to the user with the sub-ticket key + URL.

## Conventions to respect

- This skill is project-specific. Gather the cloudId, project key, backend URL, and translator's accountId from the user or project config before starting.
- **Credentials security:** backend login credentials MUST come from env vars or be requested at runtime. Never hardcode, log, or persist plaintext passwords in the skill, in `retain` memory, or in artifacts.
- **Components may be required** — if the Jira project enforces components, always copy the parent ticket's components into `additional_fields` when creating a sub-task.
- **Description is table-only with 4 columns** (label, textdomain, backend-id, link) — no headings, no intro text, no outro.
- Do NOT fill translation text in the backend — the translator owns translations.
- Use the `age verification` / `adult restriction` textdomain conventions established by prior tickets (see project memory). New textdomains must be agreed with the team first.
