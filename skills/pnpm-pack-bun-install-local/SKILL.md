---
name: pnpm-pack-bun-install-local
description: Pack a project with pnpm and install the local tarball via bun for end-to-end testing of CLI binaries
---

# Pack with pnpm, Install with Bun

Use when you need to build a local package and test it as an installed CLI binary, validating that the packed tarball reflects current source.

## Steps

1. **Build** the project (if not already built by `prepack`):
   ```bash
   pnpm run build
   ```
   Note: `prepack` script runs `pnpm run build` automatically during `pnpm pack`, so an explicit build is redundant if `prepack` exists.

2. **Pack** with pnpm:
   ```bash
   pnpm pack
   ```
   Produces `<name>-<version>.tgz` in the project root.

3. **Install** via bun:

   **Local (test dir)** — bun's global add with relative tarball paths is unreliable, so use a temp dir:
   ```bash
   mkdir -p /tmp/<project>-test && cd /tmp/<project>-test
   bun init -y
   bun add /absolute/path/to/project/<name>-<version>.tgz
   ```
   Bun installs the tarball with its declared binaries into `node_modules/.bin/`.

   **Global** — use an absolute tarball path:
   ```bash
   bun add -g /absolute/path/to/project/<name>-<version>.tgz
   ```

4. **Verify** the binary runs:
   ```bash
   # local
   ./node_modules/.bin/<binary> --help
   # global
   <binary> --help
   ```

## Verification tips

- To confirm a specific feature is in the installed package, grep the installed dist:
  ```bash
  grep -c <feature> node_modules/<name>/dist/<file>.js
   ```
- To test provider/endpoint wiring end-to-end without real credentials, use non-interactive print mode with dummy env vars:
  ```bash
  OPENWIKI_PROVIDER=<provider> <PROVIDER>_API_KEY=dummy ./node_modules/.bin/<binary> -p "test"
  ```
  A `Unauthorized` response proves the client was constructed and hit the real endpoint. An "unknown provider" error means the provider isn't wired in.
- Interactive TUI CLIs (e.g. Ink-based) need a real TTY; they cannot be smoke-tested in a non-interactive shell. Use `script -q -c` for a pseudo-TTY if needed.

## Gotchas

- **Self-dependency in `package.json`**: A leftover `"openwiki": "./openwiki-0.2.0.tgz"` entry in `dependencies` creates a `DependencyLoop` error during `bun add`. This often happens after a previous local install wrote it back. Remove the self-referencing line before packing.
- **Stale global install**: `bun add -g` can fail with `DependencyLoop` referencing an *older* version's tarball (e.g. `openwiki-0.0.1.tgz`) even after fixing `package.json`. Bun's global store retains the old package metadata. Fix by removing the stale global first:
  ```bash
  bun remove -g <package-name>
  bun add -g /absolute/path/to/<name>-<version>.tgz
  ```
- `bun add -g ./local.tgz` (global, relative path) fails with `ENOENT extracting tarball`. Use an absolute tarball path.
- After merging branches that update `package.json` with new dependencies, run `pnpm install` before rebuilding — the merge doesn't touch `node_modules`.
- After rebuilding, remove the old `.tgz` before re-packing to avoid confusion.
