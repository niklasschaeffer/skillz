---
name: constrained-agent-tool-design
description: "Pattern for restricting an AI agent's shell access to a safe allowlist-based tool instead of general execute"
---

## When to use

When building or hardening an AI agent that needs repository inspection capabilities but must not have arbitrary shell execution.

## Pattern: Allowlist-based git tool replacing general execute

Replace a general-purpose `execute` shell tool with a constrained tool that:

1. **Whitelists read-only subcommands** using a `Record<string, true>` lookup table (not a `Set` — static string-keyed tables should use `Record` per lint conventions).
   ```typescript
   const ALLOWED: Record<string, true> = {
     log: true, diff: true, show: true, "ls-files": true, blame: true,
     status: true, remote: true, describe: true, "rev-parse": true,
     shortlog: true, "name-rev": true, "ls-tree": true, "cat-file": true,
     reflog: true,
   };
   ```
2. **Excludes mutating subcommands**: no `commit`, `push`, `rm`, `branch -D`, `tag -d`, `stash`, `add`, `reset`, `checkout`, `merge`, `rebase`.
3. **Blocks shell metacharacters** (`; & | $ () <>`) before passing to `exec`, to prevent command chaining/injection. Git flags beginning with `-` are permitted.
4. **Returns error strings** (not throws) so the agent loop sees the rejection as a tool result.

## Pattern: AST search tools

Two complementary tools backed by `@ast-grep/cli`:
- `ast_grep` — simple structural pattern search (`ast-grep run --json=compact --lang <lang> --pattern <pattern> <path>`). Requires explicit `lang`. Use `$NAME` for single-node metavariables, `$$$ARGS` for zero-or-more.
- `ast_search` — complex YAML rule search (`ast-grep scan --json=compact --inline-rules <yaml> <path>`). Supports relational/inside/has constraints and multiple rules separated by `---`.

Keep descriptions distinct so models don't confuse them: "simple AST pattern" vs "complex structural YAML rule query".

## Pattern: Verbose output gating

Default agent output to assistant-prose-only. Gate all tool call/result display behind a `--verbose` flag:
- Headless: skip tool output entirely unless `verbose`.
- TUI: don't create display events for tool calls unless `verbose`.
- CI workflows: pass `--verbose` so logs keep full diagnostic information.

## Checklist
- Add `@ast-grep/cli` as a runtime dependency in `package.json`
- Update system prompt to state limited capabilities explicitly
- Update tests: replace old execute tests with allowlist-rejection + metacharacter-rejection tests
- Update help text and CI workflow template + live workflow
