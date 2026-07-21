---
name: hindsight-bank-transfer
description: "Transfer memories matching a tag from one Hindsight bank to another, with keyword fallback when the exact tag is absent"
---

## Fallback: exact tag not found

If `hindsight tag list <source> -q "<exact-tag>"` returns 0 results but a broader tag exists (e.g. `project:<name>` when `project:<name>-subcomponent` was requested):

1. Extract all memories under the broader tag via the graph endpoint (`tags=<broader-tag>&tags_match=all_strict&limit=5000`).
2. Filter the `table_rows` array in Python for rows where `r['text'].lower()` contains the specific keyword (e.g. `'<subcomponent-name>'`).
3. Deduplicate the filtered set by text (prefer entries with real context over `N/A`, then by higher `proof_count`).
4. Retain the deduped set into the target bank as normal.

This avoids over-transferring unrelated memories while still capturing the project-specific ones.

## Refresh mental models after transfer

After retain completes and consolidation has run (fact count has climbed), refresh the target bank's mental models so they re-run their source queries over the newly transferred memories. The OMP agent auto-creates three mental models per bank — `project-conventions`, `project-decisions`, `user-preferences` — each with `trigger.refresh_after_consolidation: true`. They will auto-refresh eventually, but a manual refresh forces it immediately so the `<mental_models>` block injected into the next session reflects the transfer.

List the bank's mental models, then refresh each by ID:

```bash
# Get mental model IDs
hindsight mental-model list <target-bank-id> -o json | python3 -c "
import sys, json
d = json.load(sys.stdin)
for mm in d['items']:
    print(mm['id'])
"

# Refresh each (async — returns immediately, content updates ~15-20s later)
for mm_id in project-conventions project-decisions user-preferences; do
  hindsight mental-model refresh <target-bank-id> "$mm_id"
done
```

The refresh is asynchronous: `hindsight mental-model refresh` returns an empty body immediately. Wait ~20 seconds, then verify the `content` field is no longer a "No durable..." placeholder:

```bash
sleep 20
hindsight mental-model list <target-bank-id> -o json | python3 -c "
import sys, json
d = json.load(sys.stdin)
for mm in d['items']:
    print(f'{mm[\"id\"]}: {mm.get(\"content\",\"\")[:120]}')
"
```

If a model still shows the placeholder, wait longer — the refresh depends on the server's LLM pipeline and may take up to a minute under load.

## Gotchas

- `curl /v1/default/banks` returns `{"banks": [...]}`, not a top-level array — parse with `d['banks']`.
- `~/.hindsight/config` `api_url` and `HINDSIGHT_API_URL` may point at the same backend; verify with a `/v1/default/banks` call listing the expected bank IDs.
- `hindsight tag list` JSON output wraps items in `{"items": [...]}` — parse with `d['items']`.
- `hindsight mental-model list` JSON output also wraps items in `{"items": [...]}`.
- `hindsight mental-model refresh` returns an empty body immediately (async); check `last_refreshed_at` and `content` after ~20s to confirm it took effect.
- The `gh` MCP wrapper tool has no `pr_merge` op; merge via `gh pr merge N --squash --delete-branch` in bash.
