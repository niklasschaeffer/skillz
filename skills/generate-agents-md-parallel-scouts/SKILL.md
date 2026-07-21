---
name: generate-agents-md-parallel-scouts
description: "Generate AGENTS.md by dispatching 4 read-only scout subagents in parallel, then synthesizing into a single file"
---

# Generate AGENTS.md via Parallel Scouts

Use when asked to "generate AGENTS.md" by launching parallel `scout` agents via the `task` tool.

## Procedure

1. **Read project root** (`read .`) and **glob manifests/configs** (`package.json`, `tsconfig*.json`, `Cargo.toml`, `pyproject.toml`, `go.mod`, etc.) to establish baseline facts before spawning.

2. **Dispatch 4 read-only `scout` subagents** in ONE `task` batch:
   - **CoreSrc** — all source files in `src/`: entrypoints, server construction, tool-registration pattern, client/HTTP layer, config, types, error handling, naming conventions, SDK imports.
   - **TestsQa** — test framework (glob `tests/**`), naming, harness/helpers, mocking pattern, run commands, coverage, assertion patterns, conventions for adding tests.
   - **ConfigsBuild** — `package.json` scripts/deps/engines/bin/publish, tsconfig, eslint, test config, Dockerfile, release config (semantic-release/releaserc), `.env.example`, CI workflows (glob `.github/workflows/*.yml`), renovate.
   - **ScriptsDocs** — README, CHANGELOG, `.wiki/` (glob architecture/tools/domain), quickstart, configuration, operations, testing docs.

   Each scout: READ-ONLY (no edits), concise, source-grounded, returns compressed findings + per-file descriptions.

3. **Pass known facts into scout context** so they don't re-discover: package name, scripts, deps, tsconfig essentials, top-level layout. This saves round-trips.

4. **Wait for all 4** via `hub` op:"wait" (may need multiple waits with `timeoutMs`).

5. **Read full outputs** — `agent://<id>` for any truncated scout preview.

6. **Synthesize into AGENTS.md** with Markdown headings:
   - Project Overview
   - Architecture & Data Flow (include ASCII diagram)
   - Key Directories (table)
   - Development Commands (code block)
   - Code Conventions & Common Patterns
   - Important Files
   - Runtime/Tooling Preferences
   - Testing & QA
   - CI/CD (if applicable)

   Title the document "Repository Guidelines". Be concise and practical. Ground every claim in scout findings; mark inferences. Include file paths and short code/command examples.

## Anti-patterns to avoid
- Do NOT do serial direct exploration yourself — the user asked for parallel scouts; spawn them.
- Do NOT spawn a generic "plan"/"design" subagent as step one — you scope the split yourself; scouts execute slices.
- Do NOT re-discover facts already in your context — pass them to scouts.
- Do NOT fabricate paths/commands — every claim must trace to a scout report that read the actual file.
