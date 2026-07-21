---
name: integrate-external-agent-with-omp-ci
description: "Integrate an external coding agent (Jules, Copilot, etc.) with OMP CI review workflows by adding event triggers, detection steps, env vars, and prompt updates"
---

# Integrate External Coding Agents with OMP CI Review Workflow

When a new external coding agent (Jules, GitHub Copilot, etc.) needs to interact with the OMP CI review pipeline, follow this procedure.

## 1. Identify Agent Signals

Determine how the agent identifies itself:
- **Bot login**: e.g. `google-labs-jules[bot]`, `copilot-pull-request-review[bot]`
- **PR body marker**: some agents create PRs on behalf of humans — check for body text like "created automatically by Jules"
- **Comment/review author**: the agent may post reviews or review comments

## 2. Add GitHub Actions Triggers

In `.github/workflows/omp-ci.yml`, add events the agent generates:

```yaml
on:
  pull_request_review:
    types: [ submitted ]
  pull_request_review_comment:
    types: [ created ]
```

## 3. Update Job `if` Condition

Extend the `review-pr` job's `if` to fire on the new events, filtering by the agent's login:

```yaml
if: >-
  ...existing conditions... ||
  (github.event_name == 'pull_request_review' && contains(github.event.review.user.login, 'agent-name')) ||
  (github.event_name == 'pull_request_review_comment' && contains(github.event.comment.user.login, 'agent-name'))
```

## 4. Add Detection Step

Add a step that detects the agent from multiple signals (author, PR body, review/comment author) and exports env vars:

```yaml
- name: Detect agent involvement
  id: agent-detect
  env:
    EVENT_NAME: ${{ github.event_name }}
    PR_AUTHOR: ${{ github.event.pull_request.user.login || '' }}
    PR_BODY: ${{ github.event.pull_request.body || '' }}
    REVIEW_AUTHOR: ${{ github.event.review.user.login || '' }}
    COMMENT_AUTHOR: ${{ github.event.comment.user.login || '' }}
  run: |
    is_agent="false"
    agent_context=""
    # Check PR author
    if [[ "$PR_AUTHOR" == *"agent-name"* ]]; then
      is_agent="true"; agent_context="agent-authored-pr"
    fi
    # Check PR body marker
    if [[ "$PR_BODY" == *"created automatically by Agent"* ]]; then
      is_agent="true"; agent_context="agent-authored-pr"
    fi
    # Check review/comment author
    if [[ "$EVENT_NAME" == "pull_request_review" ]] && [[ "$REVIEW_AUTHOR" == *"agent-name"* ]]; then
      is_agent="true"; agent_context="agent-review-submitted"
    fi
    if [[ "$EVENT_NAME" == "pull_request_review_comment" ]] && [[ "$COMMENT_AUTHOR" == *"agent-name"* ]]; then
      is_agent="true"; agent_context="agent-review-comment"
    fi
    echo "is_agent=${is_agent}" >> "$GITHUB_OUTPUT"
    echo "agent_context=${agent_context}" >> "$GITHUB_OUTPUT"
```

## 5. Pass Env Vars to OMP Command

In the "Review PR" step, add the detection outputs to `env:`:

```yaml
env:
  GH_REPO: ${{ github.repository }}
  IS_AGENT: ${{ steps.agent-detect.outputs.is_agent }}
  AGENT_CONTEXT: ${{ steps.agent-detect.outputs.agent_context }}
```

## 6. Update Review Prompt

In `.omp/commands/review-pr.md`:
- Add a detection step (Step 0.5) that reads the env vars
- Update Step 4 routing to check `IS_AGENT` before generic `[bot]` classification
- Add a new review path (e.g. Step 5d) with agent-specific instructions
- If the agent requires mention tags (like `@jules`), mandate that in the review body format and in the Rules section

## 7. Key Considerations

- **Jules** requires `@jules` mention on the first line of reviews/comments to detect and act on feedback
- **Order matters**: add agent-specific checks BEFORE generic `[bot]` detection in the review-type step
- **Body markers**: agents that create PRs on behalf of humans won't have a bot login as PR author — check the body
- **Dedup**: the existing dedup check in Step 1 still applies — the agent should not re-review if an existing bot review was already posted
