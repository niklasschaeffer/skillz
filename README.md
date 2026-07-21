# skillz

[![skills.sh](https://skills.sh/b/niklasschaeffer/skillz)](https://skills.sh/niklasschaeffer/skillz)

A collection of **65** agent skills for [skills.sh](https://skills.sh) — covering AUR package management, infrastructure diagnostics, CI/CD automation, browser automation, Jira/Personio workflows, code review, Suno music generation, ComfyUI image processing, and more.

## Skills

### AUR & Arch Linux

| Skill | Description |
|---|---|
| [`aur-bulk-update`](skills/aur-bulk-update/) | Check all maintained AUR packages for upstream updates and bump the ones that are outdated, in one batch |
| [`aur-malware-check-scan`](skills/aur-malware-check-scan/) | Scan an Arch/CachyOS system for the June 2026 AUR atomic-lockfile supply-chain attack using lenucksi/aur-malware-check |
| [`aur-package-from-python-source`](skills/aur-package-from-python-source/) | Build an AUR package from a Python-source GitHub project (no prebuilt binaries) — dependency mapping, FHS layout, byte-compile hygiene, AUR submission via SSH with master branch |
| [`aur-package-version-bump`](skills/aur-package-version-bump/) | Bump an AUR -bin package to a new upstream release version by updating PKGBUILD, .SRCINFO, and building with makepkg |
| [`dotfiles-sync-arch`](skills/dotfiles-sync-arch/) | Sync an Arch/CachyOS dotfiles repo against the live system state — package lists, shell configs, install scripts |

### Infrastructure & DevOps

| Skill | Description |
|---|---|
| [`audit-docker-db-usage`](skills/audit-docker-db-usage/) | Audit which Docker containers on a host are configured to use or are actively connected to a specific PostgreSQL/database container. |
| [`chronova-prisma-migration-docker`](skills/chronova-prisma-migration-docker/) | Apply Prisma schema changes when Docker Compose uses sync+restart (not volume mounts) for the prisma directory |
| [`coolify-docker-volume-migration`](skills/coolify-docker-volume-migration/) | Move Docker AND containerd data-root plus service volumes to a mounted cloud volume on a Coolify-managed server |
| [`nas-resource-saturation-diagnosis`](skills/nas-resource-saturation-diagnosis/) | Diagnose what is saturating an Unraid NAS — load, iowait, disk contention, Sonarr/Radarr *arr activity, parity-check state |
| [`platform-dev-init`](skills/platform-dev-init/) | Run the platform /init action (./bin/dev/init) — start Docker Desktop first, then build/deps/DB |
| [`system-resource-diagnostic`](skills/system-resource-diagnostic/) | Use when diagnosing performance issues, high resource usage, or bottlenecks in Docker containers and containerized applications |

### CI/CD & GitHub

| Skill | Description |
|---|---|
| [`branch-cleaner`](skills/branch-cleaner/) | Identify and clean up stale git branches locally and on remotes with safe, reversible steps. Use when asked to prune, list, or delete merged/old branches or audit branch hygiene. |
| [`generate-agents-md`](skills/generate-agents-md/) | Generate a codebase AGENTS.md by parallelizing exploration across subagents then synthesizing with targeted reads |
| [`generate-agents-md-parallel-scouts`](skills/generate-agents-md-parallel-scouts/) | Generate AGENTS.md by dispatching 4 read-only scout subagents in parallel, then synthesizing into a single file |
| [`github-issues`](skills/github-issues/) | Create, update, and manage GitHub issues using MCP tools. Use this skill when users want to create bug reports, feature requests, or task issues, update existing issues, add labels/assignees/milestones, set issue fields, manage issue workflows, link issues, add dependencies, or track blocked-by/blocking relationships. |
| [`github-wiki-publish-via-git`](skills/github-wiki-publish-via-git/) | Publish content to a GitHub repository's Wiki tab by cloning repo.wiki.git, flattening files, and pushing to master — no API exists for wiki pages. |
| [`integrate-external-agent-with-omp-ci`](skills/integrate-external-agent-with-omp-ci/) | Integrate an external coding agent (Jules, Copilot, etc.) with OMP CI review workflows by adding event triggers, detection steps, env vars, and prompt updates |
| [`openwiki-update-chronova-family`](skills/openwiki-update-chronova-family/) | Run openwiki --update across all repos in a project family via GitHub Actions or locally, and sync the openwiki-update workflow to new repos |
| [`port-semantic-release-bun`](skills/port-semantic-release-bun/) | Port a semantic-release GitHub Actions workflow from an npm-based repo to a Bun-based repo |
| [`renovate-merge`](skills/renovate-merge/) | Analyze and merge Renovate-created dependency updates that are minor or security patches. Use this skill when the user asks to merge Renovate PRs, process dependency updates, validate renovate branches, or handle automated dependency updates. |
| [`renovate-merge-rust`](skills/renovate-merge-rust/) | Adapt the renovate-merge skill for Rust/Cargo projects — classifies 0.N→0.(N+1) as MAJOR (breaking), only merges lockfile-only or within-compatible-range patch/minor updates, and verifies CI failures against the main branch to distinguish pre-existing flaky tests from regressions. |
| [`sync-omp-workflows`](skills/sync-omp-workflows/) | Sync OMP CI workflows, .omp config, and SG-equivalent lint rules from a main repo to another repo in the same family. |

### Browser Automation

| Skill | Description |
|---|---|
| [`agent-browser`](skills/agent-browser/) | Browser automation CLI for AI agents. Use when the user needs to interact with websites, including navigating pages, filling forms, clicking buttons, taking screenshots, extracting data, testing web apps, or automating any browser task. |

### Jira & Project Management

| Skill | Description |
|---|---|
| [`jira-attachment-fetcher`](skills/jira-attachment-fetcher/) | Download and inspect file attachments (screenshots, images, documents) from Jira tickets using the Jira MCP tools and Atlassian REST API with API token auth |
| [`jira-translation-label-subticket`](skills/jira-translation-label-subticket/) | Use when a feature adds translation labels (textdomain + label pairs) that need a translation sub-ticket in a Jira project — creates the sub-ticket, registers labels on an i18n backend, and assigns to the translator. |
| [`personio-attendance`](skills/personio-attendance/) | Automate Personio attendance tracking — clock in/out, edit daily work hours and breaks, view monthly summaries, filter the day grid, and export timesheets. |
| [`personio-cdp-time-entry`](skills/personio-cdp-time-entry/) | Type into Personio's React-controlled contenteditable spinbutton time fields using CDP Input.dispatchMouseEvent/dispatchKeyEvent instead of browseros act/fill/type which fail on these widgets |

### Code Quality & Review

| Skill | Description |
|---|---|
| [`code-simplifier`](skills/code-simplifier/) | Simplifies and refines code for clarity, consistency, and maintainability while preserving all functionality. Focuses on recently modified code unless instructed otherwise. |
| [`code-structure`](skills/code-structure/) | Use when multiple workflows duplicate the same operational logic, when deciding what belongs in actions vs shared services, or when refactoring repeated operational blocks across domain flows. Use when adding new features that share mechanics with existing ones. |
| [`comment-checker-repo-editing`](skills/comment-checker-repo-editing/) | How to edit files in repos where the omp-comment-checker plugin is actively enforcing |
| [`receiving-code-review`](skills/receiving-code-review/) | Processes and addresses code review comments from claude[bot] (and other automated reviewers) on GitHub Pull Requests using gh-cli. Only fetches latest, non-outdated comments and verifies code alignment before acting. |

### OMP & Agent Tooling

| Skill | Description |
|---|---|
| [`constrained-agent-tool-design`](skills/constrained-agent-tool-design/) | Pattern for restricting an AI agent's shell access to a safe allowlist-based tool instead of general execute |
| [`edit-elided-range-hazard`](skills/edit-elided-range-hazard/) | Avoid corrupting files when editing near structurally-elided ranges from read summaries |
| [`edit-tool-body-hidden-pitfall`](skills/edit-tool-body-hidden-pitfall/) | Workaround for the edit tool rejecting hunks against line numbers hidden inside a structural-summary read (collapsed bodies with a fresh tag still won't display them). |
| [`find-skills`](skills/find-skills/) | Helps users discover and install agent skills when they ask questions like "how do I do X", "find a skill for X", "is there a skill that can...", or express interest in extending capabilities. |
| [`omp-built-in-extension`](skills/omp-built-in-extension/) | Add a built-in feature extension to oh-my-pi (can1357/oh-my-pi) gated on a TUI setting |
| [`port-claude-hook-to-omp-rule`](skills/port-claude-hook-to-omp-rule/) | Port a Claude Code PreToolUse/PostToolUse bash hook to an omp alwaysApply rule at .omp/rules/*.md |
| [`scaffolding-mental-models`](skills/scaffolding-mental-models/) | Use when entering a new project folder for the first time, switching between projects, or when mental models are missing, untagged, or leaking cross-project content. Triggers include starting work in an unfamiliar directory, noticing wrong-project conventions in the system prompt, or after a major refactoring that invalidated existing models. |
| [`subagent-spec-redirect`](skills/subagent-spec-redirect/) | How to correct a spec for a running task subagent after dispatch (and when to respawn vs. fix in place). |

### Memory & Knowledge

| Skill | Description |
|---|---|
| [`hindsight-bank-transfer`](skills/hindsight-bank-transfer/) | Transfer memories matching a tag from one Hindsight bank to another, with keyword fallback when the exact tag is absent |
| [`hindsight-self-hosted`](skills/hindsight-self-hosted/) | Store team knowledge, project conventions, and learnings from tasks. Use to remember what works and recall context before new tasks. Connects to a self-hosted Hindsight server. |

### Music & Creative (Suno)

| Skill | Description |
|---|---|
| [`lyria-3-song-creator`](skills/lyria-3-song-creator/) | Create music with Google Lyria 3 AI via the Lyria Delux API — prompt engineering, genre/mood mapping, and project organization |
| [`songwriting-and-ai-music`](skills/songwriting-and-ai-music/) | Songwriting craft and Suno AI music prompts. |
| [`suno-album-overture`](skills/suno-album-overture/) | Create a short instrumental album intro/overture for Suno that uses Inspire by Song to inherit chords from existing album tracks |
| [`suno-song-creator`](skills/suno-song-creator/) | This skill should be used when the user asks to "create a Suno prompt", "write a Suno song", "generate music with Suno", "help me with Suno", "make a song prompt", "create lyrics for Suno", "build a music prompt", or mentions Suno AI music generation. |
| [`suno-style-clash`](skills/suno-style-clash/) | Create a new Suno song by deliberately clashing two existing songs' styles from the user's library — merge their genres, instrumentation, exclusions, and vocal approaches into a rare genre pairing |
| [`suno-upload`](skills/suno-upload/) | Upload a Suno prompt.md file to suno.com using Chrome automation with NO human intervention required. Parses the prompt file, navigates to Suno's Create interface, fills all form fields including sliders, and submits for song generation. |
| [`suno-upload-browseros`](skills/suno-upload-browseros/) | Upload a Suno prompt.md to suno.com/create via browseros MCP tools — fills all form fields including React sliders using coordinate-based dragging, with German UI label mapping, language switching guidance, auto-trash prevention, and slider failure handling |
| [`suno-upload-browseros-v2`](skills/suno-upload-browseros-v2/) | Upload a prompt.md to Suno Create using Browseros MCP tools instead of Chrome puppeteer |

### AI Image & Video

| Skill | Description |
|---|---|
| [`extract-comfyui-workflow-from-media`](skills/extract-comfyui-workflow-from-media/) | Extract ComfyUI workflows embedded in PNG/MP4 example files and convert to API format for programmatic use |
| [`hentai-decensor-comfyui-setup`](skills/hentai-decensor-comfyui-setup/) | Set up ComfyUI + DiffusionCreamPy (images), DeepMosaics, and ProPainter (video inpainting) for hentai decensoring on AMD ROCm, including torch-overwrite protection, ancient-deps bypass, model download recipes, and GPU starvation fixes |
| [`rocm-pytorch-readiness-check`](skills/rocm-pytorch-readiness-check/) | Set up ComfyUI + DiffusionCreamPy for hentai decensoring on AMD ROCm (Arch/CachyOS), including the ROCm PyTorch trap, TMPDIR fix, and torch-overwrite protection |
| [`vastai-lada-cloud-decensoring`](skills/vastai-lada-cloud-decensoring/) | Run Lada video mosaic restoration on vast.ai cloud GPUs using PyTorch CUDA image with onstart install (Lada Docker image lacks SSH) |

### Frontend & Web

| Skill | Description |
|---|---|
| [`frontend-performance`](skills/frontend-performance/) | This skill should be used when the user wants to optimize Next.js frontend performance using Lighthouse, bundle analysis, and animation best practices. Use when diagnosing slow pages, optimizing bundle size, or improving Core Web Vitals (LCP, TBT, CLS). |
| [`react-strict-mode-effect-guard`](skills/react-strict-mode-effect-guard/) | Fix React effects that silently skip execution because a useRef 'run once' guard survives Strict Mode's double mount. |
| [`tour-centered-fallback-target`](skills/tour-centered-fallback-target/) | Keep tour tooltips in the viewport for welcome/completion steps that have no specific DOM element to highlight. |

### Office & Documents

| Skill | Description |
|---|---|
| [`officecli`](skills/officecli/) | Create, analyze, proofread, and modify Office documents (.docx, .xlsx, .pptx) using the officecli CLI tool. Use when the user wants to create, inspect, check formatting, find issues, add charts, or modify Office documents. |

### Gaming

| Skill | Description |
|---|---|
| [`melonloader-linux-crash-diagnosis`](skills/melonloader-linux-crash-diagnosis/) | Diagnose MelonLoader crashes on Linux native Unity games — distinguishes ptrace_scope failures from Unity 6 Il2CppInterop Class::Init SIGSEGV crashes |
| [`unity-game-save-location-linux`](skills/unity-game-save-location-linux/) | Find where a Unity (Il2Cpp or Mono) game stores its savegames on Linux — persistentDataPath lives outside the game directory |

### Misc

| Skill | Description |
|---|---|
| [`ascii-banner-replace`](skills/ascii-banner-replace/) | Replace or trim ASCII art banners in source code (e.g. figlet banners in help text) |
| [`chronova-docs-update`](skills/chronova-docs-update/) | Keep Chronova's documentation surfaces in sync — README.md, AGENTS.md, docs/ tree, and the in-app docs/api-reference/downloads/alternatives pages |
| [`clone-lfs-repo-without-git-lfs`](skills/clone-lfs-repo-without-git-lfs/) | Clone a GitHub repo that uses git-lfs when git-lfs is not installed, by temporarily removing the global filter.lfs config |
| [`p2-email-template-finetuning`](skills/p2-email-template-finetuning/) | Apply wave design finetuning to P2 email templates in the correct default/ variant folder, not standard/ |
| [`pnpm-pack-bun-install-local`](skills/pnpm-pack-bun-install-local/) | Pack a project with pnpm and install the local tarball via bun for end-to-end testing of CLI binaries |
| [`zero-budget-devtool-marketing`](skills/zero-budget-devtool-marketing/) | Market a developer-tool SaaS at zero budget — grounded audit plus prioritized community/SEO/launch tactics |

## License

See [LICENSE](LICENSE) for details.