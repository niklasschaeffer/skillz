---
name: chronova-docs-update
description: Keep Chronova's documentation surfaces in sync — README.md, AGENTS.md, docs/ tree, and the in-app docs/api-reference/downloads/alternatives pages
---

# Update Chronova Documentation

## When to use
After shipping a feature, refactor, or config change in the Chronova monorepo that touches anything a user, contributor, or AI agent would look up — endpoints, pages, commands, packages, models, structure, plans, or competitive positioning. Use this to find every doc surface that must reflect the change and to verify they stay consistent.

## Documentation surfaces

Six surfaces, each with a different audience and update cadence:

| # | Surface | Path | Audience | What it documents |
|---|---------|------|----------|-------------------|
| 1 | **README.md** | `README.md` (repo root) | Developers, evaluators | Feature list, tech stack, project structure tree, setup, commands, core architecture, AI agent guidance, contributing, license |
| 2 | **AGENTS.md** | `AGENTS.md` (repo root) | AI coding assistants | Architecture & data flow, key directories, commands, code conventions, important files, DB models, runtime/tooling, testing, SG rules |
| 3 | **docs/ tree** | `docs/` (repo root) | Operators, contributors | Long-form guides: oauth-setup, security, deployment, migration, plans, business, API notes, onboarding |
| 4 | **in-app docs page** | `src/app/(app)/docs/page.tsx` | End users (logged in) | CLI install per platform, post-install config, troubleshooting, WakaTime migration, editor integrations, MCP tools, FAQ |
| 5 | **in-app api-reference page** | `src/app/(app)/api-reference/page.tsx` | API consumers | Endpoint catalog — 11 categories: users, analytics, summaries, organizations, goals, github, wakatime, compat, auth, public, onboarding |
| 6 | **in-app downloads page** | `src/app/(app)/downloads/page.tsx` | End users | Available clients: Android, iOS, CLI, MCP Server, PWA |
| 7 | **in-app alternatives page** | `src/app/(app)/alternatives/page.tsx` | Evaluators | Competitive comparison vs 11 competitors (WakaTime, Wakapi, Code::Stats, RescueTime, etc.) |

> Surfaces 4–7 are React `"use client"` pages with hand-maintained data arrays — there is no generator; the arrays are the source of truth for the rendered page.

## Procedure

### 1. Identify what changed
Determine from the diff/PR which of these dimensions shifted:
- **New/changed/removed API endpoint** → surfaces 1 (Core Architecture), 2 (Architecture & Data Flow), 5 (api-reference page)
- **New/changed/removed app page** → surface 1 (Project Structure tree), 2 (Key Directories table)
- **New/changed package, version, or tool** → surface 1 (Technology Stack), 2 (Runtime/Tooling table)
- **New/changed npm script** → surfaces 1 (Commands Reference), 2 (Development Commands)
- **New/changed Prisma model** → surfaces 1 (Core Architecture if user-facing), 2 (Database Model table)
- **New/changed SG/lint rule** → surfaces 1 (AI Agent Guidance), 2 (Custom SG Rules table)
- **New/changed CLI install command or platform** → surface 4 (docs page), 1 (Setup Instructions if fundamental)
- **New/changed downloadable client** → surface 6 (downloads page)
- **New feature that shifts competitive position** → surface 7 (alternatives page)
- **Security/deployment/migration guide** → surface 3 (docs/ tree)
- **New editor/plugin integration** → surface 4 (docs page Editor Integrations section)

### 2. Read before editing
- **Re-read the surface file first** — these files are large (README ~371 lines, AGENTS ~326 lines, docs page ~552 lines, api-reference ~1400 lines, downloads ~251 lines, alternatives ~773 lines). Use `read` with `offset/limit` or `search` to land on the exact section. Never edit from memory.
- **Match existing format** — every surface has a distinct style (README uses headings + trees; AGENTS uses tables; in-app pages use typed TS arrays like `competitors: Competitor[]`, `downloadSections`, `categories: Category[]`). Preserve the surrounding style exactly; a second convention beside an existing one is prohibited.
- **Count endpoints/categories** before and after — api-reference has exactly 11 categories; alternatives has exactly 11 competitors; downloads has exactly 5 sections. Know the baseline so you don't silently drop one.

### 3. Update each affected surface

#### README.md
- Feature list (`## Key Features`) — one bullet per capability; keep prose tight
- Technology stack (`## Technology Stack`) — exact version pins (`Prisma 6.19`, `DaisyUI 5.5`, etc.); verify against `package.json`
- Project structure tree — the ASCII tree under `## Project Structure`; directories must match `src/app/(app)/`, `src/lib/`, `src/components/` etc.
- Setup & commands — only change if a script is added/renamed in `package.json`
- Core architecture subsections — heartbeat detection, caching, SSE, auth, retention, subscription, security headers, SW
- AI Agent Guidance — summary pointer to AGENTS.md and SG rules
- Link targets at the bottom (CHANGELOG, docs/, AGENTS.md) must resolve

#### AGENTS.md
- Architecture & Data Flow bullets — the three-step pipeline summary
- Key Directories table — update row counts (`40+ pages, 90+ API endpoints`) to reflect reality
- Development Commands — mirror README
- Code Conventions sections — only if a convention genuinely changed
- Important Files table — add/remove files that are load-bearing
- Database Model table — add/remove Prisma models
- Runtime/Tooling table — version bumps, new tools
- Custom SG Rules table — add new rules from `sg/rules/`; verify names match `sgconfig.yml`

#### docs/ tree
- Guides are long-form markdown files — add a new file only for substantial topics (security hardening, migration, deployment). Small changes go into existing files.
- Add cross-links from README (`docs/oauth-setup.md`, `docs/api/`) if a new guide is referenced
- Update `docs/api/` notes when pagination, auth, or response shape changes
- Check `docs/security/`, `docs/deployment/`, `docs/migration/` for stale version references

#### In-app docs page (`src/app/(app)/docs/page.tsx`)
- Data arrays: `quickLinks`, `platformInstallation`, `postInstallSteps`, `troubleshootingItems`, `migrationSteps`, `editors`, `faq`
- Update `platformInstallation` when a new OS/arch is supported or install URL changes
- Update `editors` array when a new editor plugin ships
- Update `postInstallSteps` when config format changes (e.g. `~/.chronova.cfg`)
- `lastUpdated` is computed at render time — no manual date needed
- The page also has an MCP tools section rendered inline (not an array) — edit JSX directly for MCP changes

#### In-app api-reference page (`src/app/(app)/api-reference/page.tsx`)
- The `categories: Category[]` array is the source of truth — 11 categories, each with an `endpoints: Endpoint[]` array
- For each endpoint object: `method`, `path`, `summary`, `description?`, `notes?`, `codeSample?`, `responseSample?`
- **Ground every endpoint in a real route file** under `src/app/api/v1/` — search the route tree to confirm the path, method, and response shape before adding/editing an entry. The page must mirror reality, not aspirational design.
- `quickNav` array at the top must reflect the categories present
- Keep response samples valid JSON matching the actual Zod-derived response

#### In-app downloads page (`src/app/(app)/downloads/page.tsx`)
- `downloadSections` array — 5 sections: Android, iOS, Chronova CLI, MCP Server, PWA
- Update badge text/class (`badge-success` vs `badge-ghost`) when availability changes
- Update install commands (curl URLs) to match the real install scripts in `chronova-cli`
- The CLI section uses `useCliVersion()` hook + `<CliVersionBox>` — version is fetched dynamically; only change the static install commands
- `lastUpdated` is render-time — no manual edit

#### In-app alternatives page (`src/app/(app)/alternatives/page.tsx`)
- `competitors: Competitor[]` array — 11 competitors
- Each object: `name`, `slug`, `icon`, `tagline`, `description`, `limitations[]`, `chronovaAdvantage`
- Update when a Chronova feature changes the competitive landscape (e.g. new AI analytics, pricing change, new export format)
- Keep `chronovaAdvantage` factual — verify pricing claims against `src/lib/subscription-plans.ts`
- `icon` values must be valid names resolvable by `<DynamicIcon>`

### 4. Cross-surface consistency checks
After editing, verify these relationships hold:
- **Endpoint count**: README says "90+ endpoints", AGENTS says "90+ API endpoints" — both must agree with the actual count under `src/app/api/`
- **Page count**: README project tree, AGENTS Key Directories (`40+ pages`) — reconcile if pages added/removed
- **Command list**: README Commands Reference and AGENTS Development Commands must list the same scripts
- **SG rules**: README AI Agent Guidance and AGENTS Custom SG Rules must list the same rules
- **Tech stack versions**: README Technology Stack and AGENTS Runtime/Tooling must match, and both must match `package.json`
- **Links**: README footer links (CHANGELOG, docs/, AGENTS.md) must resolve to existing files
- **Plan list**: README subscription section and api-reference page must agree on available plans

### 5. Verify
- `read` each changed surface's edited region to confirm formatting survived
- Count array items where applicable (11 competitors, 11 api-ref categories, 5 download sections) — a missing comma or brace can silently truncate an array and drop rendered items
- If a route file was added/removed, `search` the api-reference page to confirm the endpoint entry exists or was removed
- Run `npm run lint` if TSX pages were touched — the in-app pages are type-checked by the project, not excluded
- Do NOT run `npm run type-check` or full test suite unless the change is broad — these surfaces are mostly prose/arrays and lint suffices

## Key insights
- **In-app pages are hand-maintained, not generated.** There is no OpenAPI generator feeding the api-reference page — it is a typed `Category[]` array in a `.tsx` file. Treat it like code.
- **Two root files, two audiences.** README is for humans evaluating the project; AGENTS.md is for AI assistants working in it. They overlap on commands and structure but differ in emphasis (README has setup + contributing; AGENTS has conventions + SG rules + DB models).
- **Ground claims in source.** Endpoint entries, pricing, install URLs, and SG rule names must be verified against their source (`src/app/api/`, `subscription-plans.ts`, `chronova-cli` repo, `sgconfig.yml`) before writing — stale docs erode trust faster than missing docs.
- **Minimal diffs.** These are large, high-churn files. Change only the lines that the actual feature change requires; resist "while I'm here" restructuring.