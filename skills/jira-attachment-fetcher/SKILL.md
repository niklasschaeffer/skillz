---
name: jira-attachment-fetcher
description: "Download and inspect file attachments (screenshots, images, documents) from Jira tickets using the Jira MCP tools and Atlassian REST API with API token auth"
---

# Jira Attachment Fetcher

Download and inspect file attachments (screenshots, documents, images) from Jira tickets using the Jira MCP tools and Atlassian REST API.

## When to Use

- User asks to "look at images/screenshots from a Jira ticket"
- User references a Jira ticket URL and asks to "read the ticket and look at the images"
- User says "download attachments from Jira" or "get the files from <PROJECT>-XXXXX"
- You need to inspect screenshots attached to a ticket to understand visual bugs or design feedback

## Prerequisites

### 1. Get the Cloud ID

The Jira MCP tools require a `cloudId`. Find it from the site URL:

| Site URL | cloudId Source |
|---------|---------------|
| `https://<your-site>.atlassian.net` | Use the site hostname as cloudId, OR extract the UUID from `self` URLs in the API response (e.g., `https://api.atlassian.com/ex/jira/{UUID}/rest/api/3/...`). Ask the user for their Atlassian site if not known. |

### 2. Read the Ticket

Use the Jira MCP tool to read the issue with all fields (including attachments):

```
mcp__jira_getjiraissue(
  cloudId: "<cloudId>",
  issueIdOrKey: "PRO-XXXXX",
  fields: ["*all"]
)
```

The response includes an `attachment` array with:
- `id` — attachment ID (e.g., `69964`)
- `filename` — original filename
- `mimeType` — `image/png`, `application/pdf`, etc.
- `content` — download URL: `https://api.atlassian.com/ex/jira/{cloudId}/rest/api/3/attachment/content/{id}`
- `size` — file size in bytes

### 3. Get the API Token

The Atlassian API token may be stored as an environment variable (e.g. `ATLASSIAN_CLOUD_API_TOKEN`). Source it from the user's shell config:

```bash
TOKEN="$ATLASSIAN_CLOUD_API_TOKEN"
# or if it's in a shell config file, source it:
# TOKEN=$(grep -oP 'ATLASSIAN_CLOUD_API_TOKEN\s*\K.*' ~/.config/fish/config.fish ~/.bashrc 2>/dev/null | head -1)
```

The assignee email for basic auth can be found in the ticket response under `fields.assignee.emailAddress`.

## Downloading Attachments

### Method 1: Atlassian API Token (verified working)
```bash
TOKEN="$ATLASSIAN_CLOUD_API_TOKEN"  # or source from shell config as above
CLOUD_ID="<UUID from ticket response>"
EMAIL="<assignee email from ticket response>"
mkdir -p /tmp/jira-attachments

for id in <attachment_id_1> <attachment_id_2> ...; do
  curl -s -L -u "${EMAIL}:${TOKEN}" \
    "https://api.atlassian.com/ex/jira/${CLOUD_ID}/rest/api/3/attachment/content/${id}" \
    -o "/tmp/jira-attachments/attachment_${id}.png"
  echo "ID ${id}: $(file /tmp/jira-attachments/attachment_${id}.png | cut -d: -f2)"
done
```

**Critical:** Always verify downloaded files are real binaries:
```bash
file /tmp/jira-attachments/attachment_*.png
# Should show "PNG image data" — if it shows "JSON text data", auth failed
```

### Method 2: User Provides Files (fallback)

If the API token is unavailable:
1. Ask the user to download attachments from Jira and provide as ZIP or individual files
2. Unpack: `unzip -o attachments.zip -d /tmp/jira-attachments/`
3. Inspect with `inspect_image` or `read`

## Inspecting Attachments

### Images (screenshots)

Use `inspect_image` with a specific question. Call multiple in parallel for efficiency:

```
inspect_image(
  path: "/tmp/jira-attachments/attachment_69964.png",
  question: "Describe the email template screenshot. Focus on: 1) What font is used? 2) Layout issues? 3) Specific problems visible?"
)
```

### PDFs and Documents

```
read(path: "/tmp/jira-attachments/document.pdf")
```

## Common Patterns

### Map Screenshots to Ticket Items

Screenshots may not map 1:1 to ticket items — they can be in a different order or cover multiple items. After inspecting all images, map them to the ticket description before starting fixes.

### Screenshot May Show Wrong Template

Sometimes a screenshot attached to a ticket item doesn't match the template mentioned in that item. Always verify the screenshot content (headline text, visible sections) matches the template you're about to edit.

## Troubleshooting

| Problem | Cause | Fix |
|---------|-------|-----|
| `file` shows "JSON text data" | Auth failed | Check token validity, use Method 2 |
| Empty file after download | Redirect not followed | Add `-L` flag to `curl` |
| `inspect_image` returns ENOENT | Wrong path or download failed | Re-download and verify |
| MCP returns login page | OAuth not configured | Check `~/.omp/agent/mcp.json` jira section |

## Workflow Summary

```
1. Read ticket with mcp__jira_getjiraissue(fields: ["*all"]) → get attachment metadata
3. Get API token from env var or shell config
4. Download all attachments via curl -s -L -u "email:token"
5. Verify files with `file` command (must be real binaries, not JSON)
6. Inspect images with inspect_image in parallel (batch all calls together)
7. Map screenshot findings to ticket description items
8. Apply fixes based on both ticket text AND screenshot evidence
```
