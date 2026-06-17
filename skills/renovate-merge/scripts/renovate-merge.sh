#!/bin/bash
# renovate-merge.sh - Automated Renovate PR merging for minor and security patches
# Usage: renovate-merge.sh [--dry-run] [--main-branch=main]

set -euo pipefail

# Configuration
MAIN_BRANCH="main"
DRY_RUN=false
AUTO_MODE=false

# Parse arguments
for arg in "$@"; do
  case $arg in
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    --main-branch=*)
      MAIN_BRANCH="${arg#*=}"
      shift
      ;;
    --auto)
      AUTO_MODE=true
      shift
      ;;
    --help)
      echo "Usage: renovate-merge.sh [OPTIONS]"
      echo ""
      echo "Options:"
      echo "  --dry-run              Show what would be merged without actually merging"
      echo "  --main-branch=BRANCH   Specify main branch name (default: main)"
      echo "  --auto                 Use GitHub auto-merge (merge when checks pass)"
      echo "  --help                 Show this help message"
      exit 0
      ;;
  esac
done

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() { echo -e "${BLUE}ℹ${NC} $1"; }
log_success() { echo -e "${GREEN}✓${NC} $1"; }
log_warn() { echo -e "${YELLOW}⚠${NC} $1"; }
log_error() { echo -e "${RED}✗${NC} $1"; }

# Check prerequisites
check_prerequisites() {
  log_info "Checking prerequisites..."
  
  if ! command -v git &> /dev/null; then
    log_error "git is not installed"
    exit 1
  fi
  
  if ! command -v gh &> /dev/null; then
    log_error "GitHub CLI (gh) is not installed"
    log_info "Install with: brew install gh"
    exit 1
  fi
  
  # Check gh authentication
  if ! gh auth status &> /dev/null; then
    log_error "GitHub CLI not authenticated"
    log_info "Run: gh auth login"
    exit 1
  fi
  
  log_success "Prerequisites check passed"
}

# Check if in a git repository
check_git_repo() {
  if ! git rev-parse --git-dir > /dev/null 2>&1; then
    log_error "Not in a git repository"
    exit 1
  fi
}

# Fetch latest changes and switch to main
prepare_main_branch() {
  log_info "Preparing main branch ($MAIN_BRANCH)..."
  
  # Stash any local changes
  if ! git diff-index --quiet HEAD --; then
    log_warn "Local changes detected, stashing..."
    git stash push -m "renovate-merge-autostash"
  fi
  
  # Checkout main and pull
  git checkout "$MAIN_BRANCH" || {
    log_error "Failed to checkout $MAIN_BRANCH"
    exit 1
  }
  
  git fetch origin
  git pull origin "$MAIN_BRANCH" || {
    log_error "Failed to pull latest changes"
    exit 1
  }
  
  log_success "Main branch ready"
}

# Get list of Renovate branches
get_renovate_branches() {
  git branch -r | grep -E 'origin/renovate' | sed 's/origin\///' | tr -d ' ' | sort || true
}

# Extract version information from PR title
# Returns: major, minor, patch, or unknown
get_update_type() {
  local title="$1"
  
  # Extract version numbers
  local versions=$(echo "$title" | grep -oE 'v?[0-9]+\.[0-9]+(\.[0-9]+)?' | sed 's/^v//' || true)
  
  if [ -z "$versions" ]; then
    echo "unknown"
    return
  fi
  
  # Get first two version numbers
  local old_version=$(echo "$versions" | head -n1)
  local new_version=$(echo "$versions" | tail -n1)
  
  if [ "$old_version" = "$new_version" ]; then
    echo "unknown"
    return
  fi
  
  # Parse version components
  local old_major=$(echo "$old_version" | cut -d. -f1)
  local old_minor=$(echo "$old_version" | cut -d. -f2)
  local old_patch=$(echo "$old_version" | cut -d. -f3)
  
  local new_major=$(echo "$new_version" | cut -d. -f1)
  local new_minor=$(echo "$new_version" | cut -d. -f2)
  local new_patch=$(echo "$new_version" | cut -d. -f3)
  
  # Determine update type
  if [ "$old_major" != "$new_major" ]; then
    echo "major"
  elif [ "$old_minor" != "$new_minor" ]; then
    echo "minor"
  elif [ "$old_patch" != "$new_patch" ]; then
    echo "patch"
  else
    echo "unknown"
  fi
}

# Check if PR is safe to merge automatically
is_safe_to_merge() {
  local pr_number="$1"
  local pr_title="$2"
  local branch="$3"
  
  # Get labels
  local labels=$(gh pr view "$pr_number" --json labels -q '.labels[].name' 2>/dev/null || true)
  
  # Check for security label (always safe)
  if echo "$labels" | grep -qiE 'security|critical'; then
    echo "security"
    return 0
  fi
  
  # Check update type
  local update_type=$(get_update_type "$pr_title")
  
  case "$update_type" in
    patch|minor)
      echo "$update_type"
      return 0
      ;;
    major)
      echo "major"
      return 1
      ;;
    *)
      # Check if lockfile maintenance
      if echo "$branch" | grep -qE 'lockfile|maintenance'; then
        echo "lockfile"
        return 0
      fi
      echo "unknown"
      return 1
      ;;
  esac
}

# Validate changed files are only package-related
validate_changed_files() {
  local branch="$1"
  
  local changed_files=$(git diff --name-only "origin/$MAIN_BRANCH..origin/$branch" 2>/dev/null || true)
  
  # Check for non-package files
  local non_package_files=$(echo "$changed_files" | grep -vE '^(package\.json|package-lock\.json|yarn\.lock|pnpm-lock\.yaml|bun\.lockb|\.npmrc|\.yarnrc|\.nvmrc|composer\.json|composer\.lock|poetry\.lock|Pipfile\.lock|requirements.*\.txt|Cargo\.toml|Cargo\.lock|go\.mod|go\.sum|Gemfile|Gemfile\.lock|build\.gradle|gradle\.lockfile|pom\.xml|packages\.lock\.json|packages\.config|Project\.swift\.resolved|Package\.resolved|Cartfile\.resolved)$' || true)
  
  if [ -n "$non_package_files" ]; then
    return 1
  fi
  
  return 0
}

# Process a single Renovate branch
process_branch() {
  local branch="$1"
  local merged_count_ref="$2"
  local skipped_count_ref="$3"
  local security_count_ref="$4"
  
  echo ""
  log_info "Processing: $branch"
  
  # Get PR info
  local pr_info=$(gh pr list --head "$branch" --json number,title,state,mergeStateStatus,baseRefName -q '.[0]' 2>/dev/null || echo "null")
  
  if [ "$pr_info" = "null" ] || [ -z "$pr_info" ]; then
    log_warn "No open PR found for branch: $branch"
    eval "$skipped_count_ref=$(( $skipped_count_ref + 1 ))"
    return
  fi
  
  local pr_number=$(echo "$pr_info" | jq -r '.number // empty')
  local pr_title=$(echo "$pr_info" | jq -r '.title // empty')
  local merge_status=$(echo "$pr_info" | jq -r '.mergeStateStatus // empty')
  local base_ref=$(echo "$pr_info" | jq -r '.baseRefName // empty')
  
  if [ -z "$pr_number" ]; then
    log_warn "Could not parse PR info for: $branch"
    eval "$skipped_count_ref=$(( $skipped_count_ref + 1 ))"
    return
  fi
  
  echo "  PR #$pr_number: $pr_title"
  echo "  Base branch: $base_ref"
  echo "  Merge status: $merge_status"
  
  # Check if targeting correct branch
  if [ "$base_ref" != "$MAIN_BRANCH" ]; then
    log_warn "PR targets $base_ref, not $MAIN_BRANCH - skipping"
    eval "$skipped_count_ref=$(( $skipped_count_ref + 1 ))"
    return
  fi
  
  # Check merge status
  if [ "$merge_status" != "CLEAN" ]; then
    log_warn "PR not in CLEAN state (status: $merge_status) - skipping"
    if [ "$merge_status" = "BLOCKED" ]; then
      echo "    → May need reviews or have failed checks"
    elif [ "$merge_status" = "DIRTY" ]; then
      echo "    → Has merge conflicts, Renovate will auto-rebase"
    fi
    eval "$skipped_count_ref=$(( $skipped_count_ref + 1 ))"
    return
  fi
  
  # Validate changed files
  if ! validate_changed_files "$branch"; then
    log_warn "Changes outside package files detected - requires manual review"
    local bad_files=$(git diff --name-only "origin/$MAIN_BRANCH..origin/$branch" | grep -vE '^(package\.json|package-lock\.json|yarn\.lock|pnpm-lock\.yaml|bun\.lockb)' || true)
    echo "    → Extra files: $bad_files"
    eval "$skipped_count_ref=$(( $skipped_count_ref + 1 ))"
    return
  fi
  
  # Check if safe to merge
  local safety_result=$(is_safe_to_merge "$pr_number" "$pr_title" "$branch")
  local is_safe=$?
  
  if [ "$is_safe" -ne 0 ] || [ "$safety_result" = "major" ]; then
    log_warn "Major version update or unknown type - skipping (manual review required)"
    echo "    → Update type: ${safety_result}"
    eval "$skipped_count_ref=$(( $skipped_count_ref + 1 ))"
    return
  fi
  
  # Show what files changed
  local file_changes=$(git diff --stat "origin/$MAIN_BRANCH..origin/$branch" 2>/dev/null | tail -1 || echo "")
  if [ -n "$file_changes" ]; then
    echo "  Changes: $file_changes"
  fi
  
  log_success "Safe to merge (type: $safety_result)"
  
  if [ "$DRY_RUN" = true ]; then
    log_info "[DRY RUN] Would merge PR #$pr_number"
  else
    # Merge the PR
    local merge_flags="--squash --delete-branch"
    if [ "$AUTO_MODE" = true ]; then
      merge_flags="--auto"
      log_info "Enabling auto-merge for PR #$pr_number"
    fi
    
    if gh pr merge "$pr_number" $merge_flags; then
      log_success "Merged PR #$pr_number ($safety_result)"
      
      if [ "$safety_result" = "security" ]; then
        eval "$security_count_ref=$(( $security_count_ref + 1 ))"
      fi
      eval "$merged_count_ref=$(( $merged_count_ref + 1 ))"
    else
      log_error "Failed to merge PR #$pr_number"
      eval "$skipped_count_ref=$(( $skipped_count_ref + 1 ))"
    fi
  fi
}

# Main execution
main() {
  echo "=========================================="
  echo "    Renovate Merge Automation"
  echo "=========================================="
  echo "Main branch: $MAIN_BRANCH"
  echo "Dry run: $DRY_RUN"
  echo "Auto mode: $AUTO_MODE"
  echo "=========================================="
  echo ""
  
  check_prerequisites
  check_git_repo
  prepare_main_branch
  
  # Get Renovate branches
  log_info "Discovering Renovate branches..."
  local branches=$(get_renovate_branches)
  
  if [ -z "$branches" ]; then
    log_info "No Renovate branches found"
    exit 0
  fi
  
  local branch_count=$(echo "$branches" | wc -l | tr -d ' ')
  log_info "Found $branch_count Renovate branch(es)"
  echo ""
  
  # Counters
  local merged=0
  local skipped=0
  local security=0
  
  # Process each branch
  while IFS= read -r branch; do
    [ -n "$branch" ] && process_branch "$branch" merged skipped security
  done <<< "$branches"
  
  # Summary
  echo ""
  echo "=========================================="
  echo "              Summary"
  echo "=========================================="
  log_success "Merged: $merged"
  [ "$security" -gt 0 ] && log_success "  (Security patches: $security)"
  log_warn "Skipped: $skipped"
  echo "=========================================="
  
  if [ "$DRY_RUN" = true ]; then
    echo ""
    log_info "This was a dry run. No actual merges occurred."
    echo "Run without --dry-run to merge."
  fi
  
  # Final verification
  if [ "$merged" -gt 0 ] && [ "$DRY_RUN" = false ]; then
    echo ""
    log_info "Verifying repository state..."
    
    # Check for lockfile validity
    if [ -f "package-lock.json" ]; then
      if npm ci --dry-run &>/dev/null; then
        log_success "package-lock.json is valid"
      else
        log_warn "package-lock.json validation failed - may need manual fix"
      fi
    elif [ -f "yarn.lock" ]; then
      if yarn install --frozen-lockfile --check-files &>/dev/null; then
        log_success "yarn.lock is valid"
      else
        log_warn "yarn.lock validation failed - may need manual fix"
      fi
    elif [ -f "pnpm-lock.yaml" ]; then
      if pnpm install --frozen-lockfile &>/dev/null; then
        log_success "pnpm-lock.yaml is valid"
      else
        log_warn "pnpm-lock.yaml validation failed - may need manual fix"
      fi
    fi
  fi
  
  echo ""
  log_info "Done!"
}

# Run main function
main "$@"