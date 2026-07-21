---
name: port-semantic-release-bun
description: Port a semantic-release GitHub Actions workflow from an npm-based repo to a Bun-based repo
---

# Port semantic-release from npm to Bun repo

Adapt a semantic-release GitHub Actions workflow from an npm-based repo to a Bun-based repo.

## Key adaptations

1. **Replace `npm ci` with `bun install`** in all workflow steps.
2. **Drop `npm audit signatures`** — npm-only, irrelevant for Bun.
3. **Replace `npm run type-check`/`npm run lint`** with the actual scripts in the target repo (e.g. `bun run build` + `bun run test`). Don't copy scripts that don't exist.
4. **Harden `npx semantic-release` to `npx --yes semantic-release`** to avoid non-TTY hangs in CI.
5. **Drop `package-lock.json` from `@semantic-release/git` assets** in `.releaserc.json` — Bun uses `bun.lock`. Only commit `CHANGELOG.md` and `package.json`. If `bun.lock` is gitignored, omit the lockfile entirely; if committed, include it.
6. **Add to `package.json`**: `prepublishOnly: npm run build` (or `bun run build`), `semantic-release: semantic-release` script, `repository` field, `license`, `publishConfig: { access: "public" }`.
7. **Add devDependencies**: `@semantic-release/changelog`, `@semantic-release/commit-analyzer`, `@semantic-release/git`, `@semantic-release/github`, `@semantic-release/npm`, `@semantic-release/release-notes-generator`, `semantic-release`.
8. **Run `npm pkg fix`** before committing — normalizes `bin` paths (`./dist/cli.js` → `dist/cli.js`) and `repository.url` (`https://` → `git+https://`), preventing npm publish warnings.
9. **Check npm name availability** before first publish — unscoped names may be taken. Use a scoped name (`@org/package-name`) if the unscoped is unavailable.
10. **Org-level secrets with `ALL` visibility** may not inject into every repo. If a secret resolves empty in CI, add it as a repo-level secret instead.

## Required secrets
- `APP_CLIENT_ID` + `APP_PRIVATE_KEY` — GitHub App token for semantic-release git operations
- `NPM_TOKEN` — must be a **granular** or **automation** token, NOT a classic auth token on a 2FA-enabled account (classic tokens fail with EOTP in CI)

## Workflow structure
```yaml
name: Release
on:
  push:
    branches: [main]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: oven-sh/setup-bun@v2
      - uses: actions/setup-node@v7
        with: { node-version: "25" }
      - run: bun install
      - run: bun run build
      - run: bun run test
  release:
    needs: test
    runs-on: ubuntu-latest
    permissions:
      contents: write
      issues: write
      pull-requests: write
    steps:
      - uses: actions/checkout@v7
        with: { fetch-depth: 0, persist-credentials: false }
      - uses: actions/create-github-app-token@v3
        id: app-token
        with:
          client-id: ${{ secrets.APP_CLIENT_ID }}
          private-key: ${{ secrets.APP_PRIVATE_KEY }}
      - uses: oven-sh/setup-bun@v2
      - uses: actions/setup-node@v7
        with: { node-version: "25" }
      - run: bun install
      - env:
          GITHUB_TOKEN: ${{ steps.app-token.outputs.token }}
          NPM_TOKEN: ${{ secrets.NPM_TOKEN }}
        run: npx --yes semantic-release
```

## Verification before first release
1. `bun install` resolves all packages
2. `bun run build` compiles clean
3. `bun run test` passes
4. `python3 -c "import yaml; yaml.safe_load(open('.github/workflows/release.yml'))"` — valid YAML
5. `python3 -c "import json; json.load(open('.releaserc.json'))"` — valid JSON
6. `npx --yes semantic-release --dry-run --no-ci` — loads all 14 plugin hooks; fails at verifyConditions for @semantic-release/npm with EINVALIDNPMTOKEN (expected, NPM_TOKEN not set locally)
7. `npm view @org/package-name version` — 404 if available, existing version if taken
8. `npm publish --dry-run --pack-destination /tmp` — no warnings after `npm pkg fix`
9. Generate the workflow template (if the repo ships one) and validate it as YAML too

## Common pitfalls
- **EOTP error**: NPM_TOKEN is a classic token on a 2FA account. Must use granular or automation token. This is the #1 blocker — the token must be a granular access token (npmjs.com → Access Tokens → Granular Access Tokens, Read and write, scoped to the package) or a legacy automation token (`npm token create --read-only=false --automation`). Both bypass 2FA for CI publishes.
- **Empty NPM_TOKEN in CI**: Org-level `ALL` secrets not injecting. Add as repo-level secret.
- **Orphan tags**: semantic-release creates git tags even when npm publish fails. Delete orphan tags + release commits before retrying, or let next publish go forward as a new version.
- **bin warning**: `npm pkg fix` normalizes the path format.
- **Push rejected (remote moved)**: semantic-release commits + wiki-update workflow create commits. `git pull --rebase` before pushing.
- **"Successful" runs that publish nothing**: semantic-release reports success when commits since last tag are all merges/automated changes — no qualifying `feat:`/`fix:`/`perf:` commit means no release. Make a real `fix:`/`feat:` commit to trigger an actual release.
