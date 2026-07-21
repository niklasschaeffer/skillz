---
name: port-claude-hook-to-omp-rule
description: Port a Claude Code PreToolUse/PostToolUse bash hook to an omp alwaysApply rule at .omp/rules/*.md
---

# Port Claude Hook to omp Rule

When moving a Claude Code hook (`.claude/scripts/*.sh` wired via `.claude/settings.json` hooks) to omp, the rules system is usually the right mechanism — lighter than writing a TS extension/hook, and broader than a bash-grep guard.

## When to use a rule vs an extension/hook

- **Rule** (`alwaysApply: true`): advisory policy that shapes model behavior every turn (e.g. "prefer wiki before grep"). No code execution — just injected text.
- **Extension/hook** (`ExtensionAPI` / `HookAPI`): when you need to actually block a tool call, redact output, or mutate context programmatically.

Most Claude `PreToolUse` reminder hooks that inject `additionalContext` map cleanly to an `alwaysApply: true` rule.

## Steps

1. **Read the Claude hook** (`.claude/scripts/<name>.sh`) and `.claude/settings.json` to understand what it fires on and what it injects.
2. **Create `.omp/rules/`** if it doesn't exist (native provider requires `<cwd>/.omp/` to be non-empty).
3. **Write `.omp/rules/<name>.md`** with frontmatter:
   ```yaml
   ---
   name: <rule-name>
   description: <one-line summary — shown in rulebook listing>
   alwaysApply: true
   ---
   ```
   The body is the policy text injected into every system prompt.
4. **Broaden the scope**: Claude bash hooks only fire on specific tool calls (e.g. grep/rg). omp's model uses the built-in `search` tool and multi-file `read` more than bash grep — the rule should cover all exploration surfaces, not just bash.
5. **Add graceful fallback**: if the Claude hook depends on an external service (e.g. wiki-mcp container), include startup instructions in the rule body so the model can self-heal.
6. **Commit** the rule file.
7. **Verify** by launching `omp` from the repo root (native provider only loads from `<cwd>/.omp/rules/`, not ancestors). Interactive TTY is required — `--print` mode may not reliably introspect loaded rules.

## omp rule discovery path

- Project: `<cwd>/.omp/rules/*.{md,mdc}` (native provider, priority 100)
- User: `~/.omp/agent/rules/*.{md,mdc}`
- Sticky: `~/.omp/agent/RULES.md` and nearest ancestor `.omp/RULES.md`
- `alwaysApply: true` → full content auto-injected into system prompt (always-apply bucket)
- `description` without `alwaysApply` → listed in rulebook, read on demand via `rule://<name>`
- Both → always-apply wins (description is for rulebook listing only)

## Key difference from Claude hooks

Claude hooks are event-driven interceptors (PreToolUse fires before a specific tool). omp rules are prompt-level policy — they don't intercept specific tools, they shape behavior across all tools. This is usually an improvement: a grep-only guard misses `search` and `read`, but a rule covers all three.
