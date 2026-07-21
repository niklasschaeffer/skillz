---
name: openwiki-update-project-family
description: "Run openwiki --update across all repos in a project family via GitHub Actions or locally, and sync the openwiki-update workflow to new repos"
---

# Run OpenWiki Update Across a Project Family

Use when you need to run `openwiki --update` across all projects in a family to refresh their `/openwiki` documentation, either locally or via GitHub Actions. Ask the user for the org name and repo list if not known.

## Target repos

The project-family repos (all under `<org>`, at `~/.projects/<name>` locally). Ask the user for the org and repo list, or discover them via `gh repo list <org>`. Example structure:

| Repo | Path | Notes |
|---|---|---|
| `<main-repo>` | `~/.projects/<main-repo>` | Main repo — source of truth for the workflow |
| `<client-repo>` | `~/.projects/<client-repo>` | Client |
| `<cli-repo>` | `~/.projects/<cli-repo>` | CLI tool |
| `<mcp-repo>` | `~/.projects/<mcp-repo>` | MCP server |

**Exclude:** any non-git directories (just metadata files).

## Option A: Trigger via GitHub Actions (recommended)

All repos now have the `openwiki-update.yml` workflow. Trigger it remotely:

```bash
for repo in <repo1> <repo2> <repo3>; do
  gh workflow run openwiki-update.yml -R "<org>/$repo"
done
```

This creates a PR (branch `openwiki/update`) on each repo. Watch the runs:

```bash
for repo in <repo1> <repo2> <repo3>; do
  echo "=== $repo ==="
  gh run list -R "<org>/$repo" --workflow=openwiki-update.yml --limit 1
done
```

Check for created PRs:

```bash
for repo in <repo1> <repo2> <repo3>; do
  echo "=== $repo ==="
  gh pr list -R "<org>/$repo" --head openwiki/update
done
```

## Option B: Run locally

```bash
OPENWIKI=~/.projects/openwiki/dist/cli.js

for repo in <repo1> <repo2> <repo3>; do
  echo "=== Updating $repo ==="
  cd ~/.projects/$repo
  node $OPENWIKI --update --print 2>&1 | tail -20
  echo
done
```

Requires `OPENWIKI_PROVIDER=ollama`, `OLLAMA_API_KEY`, `OPENWIKI_MODEL_ID` set in `~/.openwiki/.env` or exported.

Review and commit changes:

```bash
for repo in <repo1> <repo2> <repo3>; do
  cd ~/.projects/$repo
  if [[ -n $(git status --short openwiki/) ]]; then
    echo "=== $repo has openwiki changes ==="
    git diff --stat openwiki/
  fi
done
```

## CI workflow details

The `openwiki-update.yml` workflow (synced from the main repo):

- **Triggers:** push to main, daily schedule (08:00 UTC), manual dispatch
- **Auth:** `actions/create-github-app-token@v3` with `APP_CLIENT_ID`/`APP_PRIVATE_KEY` org-level secrets
- **Builds:** clones the openwiki repo, runs `pnpm install && pnpm run build`
- **Runs:** `node dist/cli.js --update --print` with `OPENWIKI_PROVIDER=ollama`, `OPENWIKI_MODEL_ID=<model>`
- **PR:** uses `peter-evans/create-pull-request@v8` with app token, `add-paths: openwiki`, `branch: openwiki/update`
- **Permissions:** `contents: write`, `pull-requests: write`
- **Action versions:** checkout@v7, setup-node@v6, node 25, create-pull-request@v8
- **Secrets:** `OLLAMA_API_KEY` and `APP_CLIENT_ID`/`APP_PRIVATE_KEY` are org-level (visibility:all — available to all repos). `LANGSMITH_API_KEY` is optional — tracing disabled when empty.

## Syncing the workflow to a new repo

To add the openwiki-update workflow to a new project-family repo:

1. Fetch the live version from the main repo (not the local working tree — it may be stale):
   ```bash
   gh api repos/<org>/<main-repo>/contents/.github/workflows/openwiki-update.yml --jq '.content' | base64 -d > /tmp/openwiki-update.yml
   ```

2. Copy it to the target repo, commit, and push:
   ```bash
   cp /tmp/openwiki-update.yml ~/.projects/<target>/.github/workflows/openwiki-update.yml
   git -C ~/.projects/<target> add .github/workflows/openwiki-update.yml
   git -C ~/.projects/<target> commit -m "ci: add OpenWiki update workflow"
   git -C ~/.projects/<target> push origin main
   ```

**IMPORTANT:** Always fetch from the remote, not the local working tree. The local working tree may be out of sync with the live remote version.

## Gotchas

1. **Fetch from remote, not local.** The local main working tree may have a stale version of the workflow. Always fetch the live version via `gh api ... /contents/...` before copying.
2. **Pull before push.** Some repos may have remote commits ahead of local. Run `git pull --rebase origin main` before pushing if the local branch is behind.
3. **Model choice matters.** Use a tool-capable model. Some models double-encode nested tool arguments — avoid them for OpenWiki agent runs.
4. **`--print` flag** runs non-interactively — required for scripts/CI.
5. **Interactive TUI fails without a real TTY.** Use `--print` or run under `script -q -c` for pseudo-TTY.
6. **Org-level secrets.** `APP_CLIENT_ID`, `APP_PRIVATE_KEY`, and `OLLAMA_API_KEY` are org-level with visibility:all — no need to add them per-repo.