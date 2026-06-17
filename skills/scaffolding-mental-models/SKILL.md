---
name: scaffolding-mental-models
description: Use when entering a new project folder for the first time, switching between projects, or when mental models are missing, untagged, or leaking cross-project content. Triggers include starting work in an unfamiliar directory, noticing wrong-project conventions in the system prompt, or after a major refactoring that invalidated existing models.
---

# Scaffolding Mental Models

Every project needs correctly scoped mental models. Models without `project:` tags leak conventions across projects.

## Flow

```
DISCOVER → AUDIT → SCAFFOLD → SEED → VERIFY
```

## 1. Discover

```bash
# Project tag from cwd
PROJECT=$(basename "$(pwd)")  # e.g. "p2" → project:p2

# Config — read Hindsight connection from OMP config
cat ~/.omp/agent/config.yml   # extract: hindsight.apiUrl, apiToken, bankId, scoping
```

Also check which projects already have memories in the bank:

```bash
curl -s -H "Authorization: Bearer $TOKEN" \
  "$API_URL/v1/default/banks/$BANK_ID/tags" | python3 -m json.tool
```

List existing models and tags:

```bash
curl -s -H "Authorization: Bearer $TOKEN" \
  "$API_URL/v1/default/banks/$BANK_ID/mental-models" | \
  python3 -c "
import json, sys
for m in json.load(sys.stdin).get('items', []):
    tags = ', '.join(m['tags']) if m['tags'] else '(GLOBAL — LEAK!)'
    print(f'{m[\"id\"]:25s}  tags: {tags}  mode: {m[\"trigger\"][\"mode\"]}  content: {len(m[\"content\"])} chars')
"
```

## 2. Audit

Two problems to find:

**Leaking globals** — Models with no `project:` tag that contain project-specific content. These inject into ALL sessions. **Must tag them.**

**Missing models** — Every project needs three standard models:

| ID Pattern | Purpose | Source Query Focus |
|---|---|---|
| `<project>-conventions` | Code style, build, test, workflow | "What are this project's stable and enforced conventions for code style, build, testing, and workflow?" |
| `<project>-decisions` | Architecture decisions with rationale | "What durable architectural or product decisions have been made for this project?" |
| `<project>-user-preferences` | Durable user preferences | "What does the user prefer when working on this project?" |

## 3. Scaffold

**Tag leaking globals** — never delete content, only add tags:

```bash
curl -s -X PATCH -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  "$API_URL/v1/default/banks/$BANK_ID/mental-models/$MODEL_ID" \
  -d '{"tags": ["project:'"$PROJECT"'"]}'
```

**Create missing models:**

```bash
curl -s -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  "$API_URL/v1/default/banks/$BANK_ID/mental-models" \
  -d '{
    "id": "'"$PROJECT"'-conventions",
    "name": "'"$PROJECT"' Conventions",
    "source_query": "What are the code style, build, testing, and workflow conventions for this project? Cover language-specific coding style, critical patterns, Docker/infrastructure commands, testing conventions, Git branching and PR conventions. Include only conventions that are stable and enforced; exclude transient preferences or task state.",
    "tags": ["project:'"$PROJECT"'"],
    "max_tokens": 1024,
    "trigger": {"mode": "full", "refresh_after_consolidation": true}
  }'
```

Rules:
- `id`: `<project>-<type>` (e.g., `p2-conventions`)
- `tags`: MUST include `project:$PROJECT`
- Start with `mode: full`, switch to `delta` after initial content populates
- Source query: name the project explicitly, cover style/build/test/infra/git, exclude transient state

## 4. Seed

New models start empty. Trigger refresh to populate from bank memories:

```bash
curl -s -X POST -H "Authorization: Bearer $TOKEN" \
  "$API_URL/v1/default/banks/$BANK_ID/mental-models/$MODEL_ID/refresh"
# Returns operation_id — poll until status=completed
```

After content generates, switch to delta mode:

```bash
curl -s -X PATCH -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  "$API_URL/v1/default/banks/$BANK_ID/mental-models/$MODEL_ID" \
  -d '{"trigger": {"mode": "delta", "refresh_after_consolidation": true}}'
```

## 5. Verify

```bash
curl -s -H "Authorization: Bearer $TOKEN" \
  "$API_URL/v1/default/banks/$BANK_ID/mental-models" | \
  python3 -c "
import json, sys
for m in json.load(sys.stdin).get('items', []):
    tags = ', '.join(m['tags']) if m['tags'] else '(GLOBAL — LEAK!)'
    ok = 'OK' if len(m['content']) > 100 else 'EMPTY'
    print(f'{m[\"id\"]:25s}  [{ok}]  tags: {tags}  content: {len(m[\"content\"])} chars')
"
```

Red flags:
- Untagged model with project-specific content → re-tag
- `project:$PROJECT` model still empty → re-trigger refresh
- Content from wrong project → adjust source query, re-refresh

## Common Mistakes

| Mistake | Fix |
|---|---|
| Leaving models untagged | Always tag with `project:$PROJECT`; global models leak everywhere |
| Deleting to "start fresh" | PATCH instead — existing content is valuable |
| Keeping `mode: full` permanently | Switch to `delta` after first generation |
| Not waiting for refresh | Poll operation status; content stays empty until complete |