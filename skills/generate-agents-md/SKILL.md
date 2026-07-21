---
name: generate-agents-md
description: Generate a codebase AGENTS.md by parallelizing exploration across subagents then synthesizing with targeted reads
---

# Generate AGENTS.md via Parallel Explore Agents

## When to use
You need to generate or regenerate a comprehensive codebase guide (AGENTS.md, onboarding doc, repository guidelines) for a repo too large to scan manually in one pass.

## Procedure

### 1. Quick recon (inline, parallel)
- List root directory structure (`ls`, `find -maxdepth 2`)
- Read README, existing AGENTS.md (if regenerating), top-level configs
- Identify the major areas to scan (typically: backend source, config/build, tests/QA, frontend/docs)

### 2. Write shared context file
- Write a `local://` markdown file with the project overview, top-level layout, stack, app list, and existing docs
- This prevents subagents from duplicating initial recon and gives them a common starting point

### 3. Dispatch parallel `explore` agents
- One per major area (4 is typical: backend Core, config/build/CI, tests/QA, frontend/docs)
- Each assignment specifies: exact paths to scan, what to report (architecture, conventions, commands, important files), and output format (structured markdown)
- Give each a descriptive `role` (e.g. "Backend Core BC architecture scout")
- Use the shared context file as the shared `context` parameter

### 4. Wait for all agents
- `job poll` on all agent IDs
- May need 2-3 polls if agents take 3+ minutes

### 5. Supplement with targeted reads (CRITICAL)
- Explore agents run minimal-effort models — they return high-level JSON summaries, not the detailed structured markdown you requested
- The summaries tell you WHAT exists and WHERE, but lack exact commands, code patterns, and file paths
- Do your own targeted reads of actual source files:
  - Configs: Makefile, composer.json/package.json, phpunit.xml.dist, phpstan.neon, rector.php, .php-cs-fixer.dist.php
  - DI registrations: config/services.php (read sections, not the whole file)
  - Representative domain models: read a small POPO/enum and a service interface
  - Frontend: package.json, src/ structure, one representative hook/component
  - Scripts: bin/dev/init, setup-database
  - Project configs: config/products/*/projects/*.php
- Ground every section in observed evidence

### 6. Synthesize into final document
- Write the AGENTS.md with all sections grounded in the supplemented reads
- Structure: Project Overview, Architecture & Data Flow, Key Directories, Development Commands, Code Conventions & Common Patterns, Important Files, Runtime/Tooling Preferences, Testing & QA
- Include exact commands, code examples, and file paths
- Be concise but practical — focus on what an AI assistant needs

## Key insight
The explore agents discover the landscape; your targeted reads provide the detail. Don't expect explore agents to produce final-quality structured markdown — plan to supplement.

## Verification
- `wc -l` and `grep '^## '` to confirm structure
- Spot-check a few sections against actual source files
