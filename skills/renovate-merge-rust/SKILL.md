---
name: renovate-merge-rust
description: "Adapt the renovate-merge skill for Rust/Cargo projects — classifies 0.N→0.(N+1) as MAJOR (breaking), only merges lockfile-only or within-compatible-range patch/minor updates, and verifies CI failures against the main branch to distinguish pre-existing flaky tests from regressions."
---

# Renovate Merge for Rust/Cargo Projects

Adapts the npm-centric `renovate-merge` skill for Rust projects where Cargo semver rules differ: **any minor bump in a `0.x` version is a breaking change** (`0.30→0.40` is MAJOR, not `0.3→0.4`).

## When to Use

- User asks to merge/process Renovate PRs in a Rust project (any Cargo-based repo)
- The base `renovate-merge` skill is npm-centric and its title regex (`to v[0-9]+\.0\.0`) does NOT catch Rust `0.x` major bumps
- Use INSTEAD of the base skill when the repo has a `Cargo.toml` / `Cargo.lock`

## Workflow

### 1. Fetch latest and identify PRs

```bash
git checkout main && git pull origin main
gh pr list --state open --json number,title,headRefName,mergeStateStatus,labels,url --limit 50
```

Filter for Renovate-authored PRs (author `app/renovate`) or branches matching `renovate/*`.

### 2. Classify each PR using Rust semver rules

For each PR, get the Cargo.toml diff:
```bash
git diff origin/main...origin/<branch> -- Cargo.toml | grep -E '^[-+]' | grep -vE '^(\+\+\+|---)'
```

**Classification rules:**

| Change | Classification | Example |
|--------|--------------|---------|
| Patch within same minor (`0.N.M → 0.N.M+1`) | ✅ SAFE | `0.4.40 → 0.4.45` |
| Minor within `1.x+` (`1.2 → 1.3`) | ✅ SAFE | `1.0 → 1.2` |
| Lockfile-only (no Cargo.toml change, only `Cargo.lock`) | ✅ SAFE | chrono lockfile update |
| `0.N → 0.(N+1)` | ⚠️ MAJOR (manual review) | `0.30 → 0.40`, `0.8 → 0.10` |
| `1.x → 2.x` | ⚠️ MAJOR | `1.0 → 2.0` |
| Feature string changes (e.g. `rustls-tls` → `rustls`) | ⚠️ MAJOR | requires API review |

### 3. Verify scope — only Cargo files

```bash
git diff --stat origin/main...origin/<branch>
```

Acceptable changed files: `Cargo.toml`, `Cargo.lock` only. Any source file changes → skip (manual review).

### 4. Check CI — compare failures against main

```bash
gh pr checks <PR_NUMBER>
```

If a check fails, determine whether the SAME test also fails on main-branch runs:

```bash
# Get recent main branch Test workflow runs
gh run list --branch main --limit 10 --json databaseId,conclusion,workflowName -q '.[] | select(.workflowName=="Test") | "\(.databaseId) \(.conclusion)"'

# Check if the failing test also fails on main
gh run view <main_run_id> --log-failed 2>&1 | grep -iE '<test_name>|FAILED|test result'
```

**Key rule:** If the failing test also fails on main, it is a pre-existing flaky test, NOT a regression caused by the dependency update. The PR is still safe to merge.

### 5. Merge safe PRs

```bash
gh pr merge <PR_NUMBER> --squash --delete-branch
```

### 6. Skip MAJOR/DIRTY PRs

- **MAJOR** (`0.N→0.(N+1)`): requires manual code-level review for breaking API changes
- **DIRTY** (merge conflicts): Renovate will auto-rebase once main changes; or rebase manually
- Report these to the user with a clear table of what needs review and why

## Known Flaky Tests

Some projects have tests that fail intermittently on main-branch CI. Before treating a CI failure as a regression, verify by checking if the same test fails on recent main-branch runs. Keep a per-project list of known flaky tests and their characteristics.

## Summary Report Format

After processing, report:
- Total Renovate PRs found
- Merged: list each with crate + version + why safe
- Skipped (MAJOR): list each with crate + version + why it needs review
- Skipped (DIRTY): list each with conflict note
