---
name: github-wiki-publish-via-git
description: "Publish content to a GitHub repository's Wiki tab by cloning repo.wiki.git, flattening files, and pushing to master — no API exists for wiki pages."
---

# Publish to GitHub Wiki Tab via Git

GitHub has **no REST/GraphQL API** for wiki page CRUD. Wikis are backed by a hidden Git remote at `https://github.com/<owner>/<repo>.wiki.git`. The only programmatic publish path is clone → write → commit → push.

## Prerequisites

1. **Wiki must be initialized once via the UI.** Open the Wiki tab in the repo, create the first page (any content). Until then, `git ls-remote` on the wiki remote returns empty. There is no API to initialize it.
2. **Token with `contents: write`.** A GitHub App token minted for `<owner>/<repo>` also authorizes the wiki repo (shares the parent's installation). Fallback: a PAT with `repo` scope as `WIKI_PUSH_TOKEN`.

## Structure rules

- **`Home.md`** is the default landing page — without it, visitors see a flat page list.
- **Filenames = page titles.** `GitHub-Actions.md` renders as "GitHub Actions".
- **No subdirectories.** GitHub Wiki flattens them, so `dir1/index.md` and `dir2/index.md` both become pages named "index". Use dash-separated flat names: `Architecture-Overview.md`.
- **`_Sidebar.md`** renders as a navigation sidebar on every page.
- **Internal links** use `[Text](Page-Name)` (no `.md`, no directory path) or `[[Text|Page-Name]]` (MediaWiki syntax).
- **Forbidden filename chars:** `\ / : * ? " < > |`
- **Default branch is `master`** (not configurable on github.com).

## Publish workflow (GitHub Actions)

```yaml
- name: Detect wiki initialization
  id: wiki-init
  env:
    TOKEN: ${{ secrets.WIKI_PUSH_TOKEN || steps.token.outputs.token || secrets.GITHUB_TOKEN }}
  run: |
    REMOTE="https://x-access-token:${TOKEN}@github.com/${{ steps.coords.outputs.owner_repo }}.wiki.git"
    if git ls-remote --exit-code "$REMOTE" HEAD >/dev/null 2>&1; then
      echo "initialized=true" >> $GITHUB_OUTPUT
    else
      echo "initialized=false" >> $GITHUB_OUTPUT
      echo "::warning::Wiki is not initialized. Create the first page in the GitHub UI." >> $GITHUB_OUTPUT
    fi

- name: Publish to wiki repo
  if: steps.report.outputs.has_changes == 'true' && steps.wiki-init.outputs.initialized == 'true'
  env:
    TOKEN: ${{ secrets.WIKI_PUSH_TOKEN || steps.token.outputs.token || secrets.GITHUB_TOKEN }}
  run: |
    WIKI_URL="https://x-access-token:${TOKEN}@github.com/${{ steps.coords.outputs.owner_repo }}.wiki.git"
    git clone "$WIKI_URL" /tmp/wiki
    cd /tmp/wiki
    # rsync flattened content — ALWAYS exclude .git from --delete
    rsync -a --delete --exclude='.git' /tmp/wiki-flat/ ./
    git add -A
    git -c user.name='bot' -c user.email='bot@example' commit -m "docs: update wiki"
    git push origin master
```

## Critical pitfalls

- **`rsync --delete` without `--exclude='.git'`** removes the clone's `.git/` directory, breaking all subsequent git commands.
- **`gh pr create --repo <owner>/<repo>.wiki`** fails — wiki repos are not API-accessible repositories. Direct push to `master` is the only path.
- **No `--base main`** — wiki repos default to `master`, not `main`. Hardcode `master`.
