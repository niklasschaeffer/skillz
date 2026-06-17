---
name: renovate-merge
description: Analyze and merge Renovate-created dependency updates that are minor or security patches. Use this skill when the user asks to merge Renovate PRs, process dependency updates, validate renovate branches, or handle automated dependency updates. This skill handles pulling latest changes, identifying Renovate branches, validating they're safe (minor/security patches only), and merging them safely.
compatibility: Requires git, GitHub CLI (gh), and npm/yarn/pnpm (for lockfile validation).
---

# Renovate Merge Skill

This skill automates the safe merging of Renovate dependency update PRs that are limited to minor versions and security patches.

## When to Use This Skill

- User asks to "merge renovate PRs" or "process renovate updates"
- User wants to "validate and merge dependency updates"
- Automated dependency management workflows
- Before/after pulling latest changes when Renovate is configured
- Security patch management from Renovate

## Workflow

### Step 1: Fetch Latest Changes

First, ensure you're on the main branch and have the latest changes:

```bash
# Check current branch
git branch --show-current

# If not on main/master, switch to it
git checkout main  # or master, depending on repo

# Pull latest changes
git pull origin main
```

### Step 2: Identify Renovate Branches

List all remote branches created by Renovate:

```bash
# Fetch all remote branches
git fetch origin

# List Renovate branches (various naming patterns)
git branch -r | grep -E 'renovate|depfu|dependabot' || echo "No Renovate/Dependabot branches found"
```

Common Renovate branch patterns:
- `renovate/*`
- `renovate-/*`
- `renovate/configure` (initial setup)
- `renovate/lockfile-maintenance`

### Step 3: Analyze Each Renovate Branch

For each Renovate branch found, analyze the changes to determine if it's safe to merge:

```bash
# Get the list of Renovate branches (remote)
 renovate_branches=$(git branch -r | grep 'renovate' | sed 's/origin\///' | tr -d ' ')

# Loop through each branch
for branch in $renovate_branches; do
  echo "=== Analyzing branch: $branch ==="
  
  # Get the PR info using gh CLI
  pr_info=$(gh pr list --head "$branch" --json number,title,labels,url 2>/dev/null)
  
  if [ -n "$pr_info" ]; then
    echo "PR found: $pr_info"
  fi
  
  # Show what files changed
  git log --oneline origin/main..origin/$branch
  git diff --stat origin/main..origin/$branch
done
```

### Step 4: Validate Update Type

Check if the update is a minor or security patch (SAFE) vs major (REQUIRES REVIEW):

```bash
# Check the PR title for version indicators
# Safe patterns:
# - "Update dependency X to v1.2.3" (minor/patch)
# - "Update dependency X to v1.2.4" (patch)
# - "Update dependency X to v1.3.0" (minor)
# - Security patches often have "security" in title or labels

# Risky patterns (require manual review):
# - Major version bumps (v1.x to v2.x)
# - Breaking changes mentioned
# - Multiple dependencies at once (lockfile maintenance excepted)
# - Node version updates
# - TypeScript major version updates

# Check labels for security patches
gh pr view <PR_NUMBER> --json labels | jq '.labels[] | select(.name | contains("security"))'
```

### Step 5: Safety Validation Checklist

Before merging, verify ALL of these:

1. **Scope Check**: Only one dependency updated per PR (except lockfile maintenance)
2. **Version Check**: 
   - Patch: `1.2.3` → `1.2.4` ✓
   - Minor: `1.2.3` → `1.3.0` ✓  
   - Major: `1.2.3` → `2.0.0` ✗ (skip)
3. **CI Status**: PR checks must be passing
4. **Lockfile**: Only `package-lock.json`, `yarn.lock`, or `pnpm-lock.yaml` changes are acceptable alongside `package.json`
5. **No Breaking Changes**: PR title/description doesn't mention breaking changes
6. **Security Label**: If present, these are high priority

### Step 6: Merge Safe Updates

For each validated safe update:

```bash
# Get PR number from branch
pr_number=$(gh pr list --head "$branch" --json number -q '.[0].number')

if [ -n "$pr_number" ]; then
  echo "Merging PR #$pr_number (branch: $branch)"
  
  # Merge using squash (cleaner history)
  gh pr merge "$pr_number" --squash --delete-branch
  
  echo "✓ Merged PR #$pr_number"
else
  echo "✗ No PR found for branch: $branch"
fi
```

### Step 7: Verify Lockfile (if applicable)

After merging, ensure lockfile integrity:

```bash
# Check if lockfile is valid
if [ -f "package-lock.json" ]; then
  npm ci --dry-run 2>/dev/null || echo "⚠️ Lockfile may be corrupted"
elif [ -f "yarn.lock" ]; then
  yarn install --frozen-lockfile --check-files 2>/dev/null || echo "⚠️ Lockfile may be corrupted"
elif [ -f "pnpm-lock.yaml" ]; then
  pnpm install --frozen-lockfile 2>/dev/null || echo "⚠️ Lockfile may be corrupted"
fi
```

## Automated Script

For convenience, here's a complete script that automates this workflow:

```bash
#!/bin/bash
# renovate-merge.sh - Automated Renovate PR merging

set -e

MAIN_BRANCH="${MAIN_BRANCH:-main}"
DRY_RUN="${DRY_RUN:-false}"

echo "=== Renovate Merge Automation ==="
echo "Main branch: $MAIN_BRANCH"
echo "Dry run: $DRY_RUN"
echo ""

# Ensure we're on main with latest changes
git checkout "$MAIN_BRANCH"
git pull origin "$MAIN_BRANCH"

# Get Renovate branches
branches=$(git branch -r | grep -E 'origin/renovate' | sed 's/origin\///' | tr -d ' ')

merged_count=0
skipped_count=0

for branch in $branches; do
  echo ""
  echo "=== Processing: $branch ==="
  
  # Get PR info
  pr_info=$(gh pr list --head "$branch" --json number,title,state,mergeStateStatus -q '.[0]')
  
  if [ -z "$pr_info" ] || [ "$pr_info" = "null" ]; then
    echo "  ✗ No open PR found"
    continue
  fi
  
  pr_number=$(echo "$pr_info" | jq -r '.number')
  pr_title=$(echo "$pr_info" | jq -r '.title')
  merge_status=$(echo "$pr_info" | jq -r '.mergeStateStatus')
  
  echo "  PR #$pr_number: $pr_title"
  echo "  Merge status: $merge_status"
  
  # Check if mergeable
  if [ "$merge_status" != "CLEAN" ]; then
    echo "  ⚠️ PR not in CLEAN state (status: $merge_status)"
    ((skipped_count++))
    continue
  fi
  
  # Check for major version bumps (skip these)
  if echo "$pr_title" | grep -qiE 'to v[0-9]+\.0\.0|major|breaking|bump.*major'; then
    echo "  ⚠️ Major version bump detected - skipping (manual review required)"
    ((skipped_count++))
    continue
  fi
  
  # Check for security label
  labels=$(gh pr view "$pr_number" --json labels -q '.labels[].name')
  is_security=$(echo "$labels" | grep -i security || true)
  
  if [ -n "$is_security" ]; then
    echo "  🔒 Security patch detected - high priority"
  fi
  
  # Validate changes
  changed_files=$(git diff --name-only "origin/$MAIN_BRANCH..origin/$branch")
  
  # Only allow package.json and lockfile changes
  non_package_files=$(echo "$changed_files" | grep -vE 'package\.json|package-lock\.json|yarn\.lock|pnpm-lock\.yaml|bun\.lockb' || true)
  
  if [ -n "$non_package_files" ]; then
    echo "  ⚠️ Changes outside package files detected - skipping"
    echo "    Files: $non_package_files"
    ((skipped_count++))
    continue
  fi
  
  echo "  ✓ Safe to merge"
  
  if [ "$DRY_RUN" = "true" ]; then
    echo "  [DRY RUN] Would merge PR #$pr_number"
  else
    gh pr merge "$pr_number" --squash --delete-branch
    echo "  ✓ Merged PR #$pr_number"
  fi
  
  ((merged_count++))
done

echo ""
echo "=== Summary ==="
echo "Merged: $merged_count"
echo "Skipped: $skipped_count"
```

## Safety Rules

###  Always Merge
- Single dependency patch updates
- Single dependency minor updates  
- Security patches (labeled as security)
- Lockfile maintenance PRs (renovate/lockfile-maintenance)

###  Never Merge (Require Manual Review)
- Major version updates
- Multiple dependencies in one PR (except lockfile maintenance)
- Breaking changes mentioned
- CI checks failing
- Merge conflicts present
- Changes outside package.json/lockfiles
- Node.js version updates
- TypeScript major updates

###  Special Cases
- **Pin PRs**: Renovate may pin dependencies to exact versions - review carefully
- **Replacement PRs**: When Renovate replaces a deprecated package - manual review required
- **Group PRs**: Multiple related deps grouped - review each change
- **Node Engine Updates**: May require infrastructure changes

## Edge Cases

1. **No Renovate branches found**: Check if Renovate is configured or if you're looking at the wrong repository
2. **gh CLI not authenticated**: Run `gh auth login` first
3. **Merge conflicts**: Skip and notify user - Renovate will rebase automatically
4. **Required reviews**: If branch protection requires reviews, this automation won't work without admin privileges
5. **CI required but slow**: Consider adding `--auto` flag to let GitHub merge when checks pass

## Example Usage

**User request:** "Merge all the renovate PRs that are safe"

**Your response:**
1. Run the automated script (or manual steps)
2. Report back:
   - "Found 5 Renovate PRs"
   - "Merged 3 minor/patch updates: lodash, axios, uuid"
   - "Skipped 2 major updates: eslint (v8→v9), typescript (v4→v5) - these need manual review"
   - "1 security patch merged with priority"

## Testing After Merge

After merging, always verify:

```bash
# Install dependencies with new versions
npm ci  # or yarn install --frozen-lockfile

# Run tests to ensure nothing broke
npm test

# Type check if using TypeScript
npm run type-check

# Lint to ensure no rule changes broke anything
npm run lint
```

## Troubleshooting

| Issue | Solution |
|-------|----------|
| "gh command not found" | Install GitHub CLI: `brew install gh` |
| "not authorized" | Run `gh auth login` |
| "merge conflict" | Renovate will auto-rebase; wait or manually rebase |
| "required status check" | Wait for CI or use admin privileges |
| "branch protection" | May need to disable protection temporarily or use admin merge |
