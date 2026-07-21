---
name: aur-bulk-update
description: "Check all maintained AUR packages for upstream updates and bump the ones that are outdated, in one batch"
---

# AUR Bulk Update

Update all maintained AUR packages in a single batch. Each package is checked for a new upstream release; only outdated ones are bumped.

## AUR Identity

Before starting, ask the user for (or determine from an existing `PKGBUILD`):

- **AUR username** — used to discover maintained packages via the AUR RPC `msearch` endpoint.
- **SSH remote pattern:** `aur@aur.archlinux.org:<pkgname>.git`
- **Maintainer email in PKGBUILD:** ask the user for the email to use in the `# Maintainer:` header, or read it from an existing cloned PKGBUILD.
- AUR default branch is `master` (not `main`).

## Step 1 — Discover all maintained packages
```
curl -s "https://aur.archlinux.org/rpc/?v=5&type=msearch&arg=<AUR_USERNAME>" | \
  python3 -c "import json,sys; [print(f\"{r['Name']}\t{r['Version']}\t{r.get('URL','')}\") for r in json.load(sys.stdin).get('results',[])]"
```

This returns all packages with their current AUR version and upstream URL.

## Step 2 — Determine upstream source type per package

Each package has a different upstream release mechanism. Identify which pattern applies:

| Pattern | How to check latest version | Example packages |
|---|---|---|
| **GitHub Releases** | `curl -s "https://api.github.com/repos/<owner>/<repo>/releases/latest" \| grep tag_name` | Any package using GitHub release assets (`.deb`, `.AppImage`, etc.) |
| **electron-builder `latest-linux.yml`** | `curl -sL "https://<releases-host>/linux-x64/latest-linux.yml"` — contains `version:`, file URLs, sha512, releaseDate | Electron apps with a self-hosted releases page |
| **GitHub tags (no releases)** | `curl -s "https://api.github.com/repos/<owner>/<repo>/tags" \| grep name` | — |

Extract the version number (strip leading `v` if present) and compare with the AUR `pkgver`.

## Step 3 — For each outdated package, perform the bump

For each package that has a newer upstream version:

### 3a. Download the new release artifact and compute checksum

- Download the source artifact(s) listed in the PKGBUILD `source=()` array (replace `${pkgver}` with the new version).
- Compute `sha256sum` for each artifact that has a non-`SKIP` checksum in the PKGBUILD.
- For `LICENSE` files fetched from raw GitHub URLs, the checksum is typically `SKIP`.

### 3b. Clone the AUR repo

```
git clone "aur@aur.archlinux.org:<pkgname>.git" /tmp/aur-<pkgname>
```

### 3c. Edit PKGBUILD

- Update `pkgver` to the new version.
- Update `sha256sums=()` (or `sha256sums_x86_64=()` for arch-specific) with the new checksum(s).
- Keep `pkgrel=1` for a new upstream version (reset if it was bumped for a rebuild).

### 3d. Edit .SRCINFO

Update these fields in `.SRCINFO`:
- `pkgver = <new>`
- `source = <new URL>` (and `source_x86_64 = ...` for arch-specific)
- `sha256sums = <new>` (and `sha256sums_x86_64 = ...` for arch-specific)
- `noextract = <new filename>` (if the package uses `noextract`)

Alternatively, regenerate `.SRCINFO` after editing PKGBUILD:
```
cd /tmp/aur-<pkgname> && makepkg --printsrcinfo > .SRCINFO
```

### 3e. Build and verify

```
cd /tmp/aur-<pkgname> && makepkg -sf
```

Verify:
- Build succeeds without errors.
- `pacman -Qp <pkg>-<ver>-<arch>.pkg.tar.zst` shows correct name/version.
- `pacman -Qlp <pkg>-<ver>-<arch>.pkg.tar.zst` shows expected file layout.

### 3f. Commit and push

```
cd /tmp/aur-<pkgname>
git add PKGBUILD .SRCINFO
git commit -m "upgpkg: <pkgname> <newver>-1"
git push origin master
```

### 3g. Verify push

Fresh clone or `git log` to confirm the commit landed:
```
git clone "aur@aur.archlinux.org:<pkgname>.git" /tmp/verify && cd /tmp/verify && git log --oneline -2 && rm -rf /tmp/verify
```

### 3h. Clean up

```
rm -rf /tmp/aur-<pkgname> /tmp/<downloaded-artifacts>
```

## Step 4 — Report

Summarize which packages were updated and which were already current. For each updated package, report:
- Package name
- Old version → new version
- Commit hash

## Package-specific notes

When you discover maintained packages, inspect each PKGBUILD to determine the
upstream source type, checksum style, and any special handling. Common patterns:

### electron-builder AppImage packages
- **Upstream:** `latest-linux.yml` manifest at the releases host (contains `version:`, file URLs, sha512, releaseDate)
- **Source artifact:** `<App Name>-<ver>-x86_64.AppImage` (URL-encode spaces as `%20`)
- **Checksum type in PKGBUILD:** `sha256sums_x86_64` (arch-specific) — the manifest provides `sha512` but PKGBUILD may use `sha256`, so download and `sha256sum` manually
- **noextract:** Yes — the AppImage filename

### GitHub release .deb packages
- **Upstream:** GitHub `<owner>/<repo>` releases
- **Source artifact:** `.deb` archive (extracted with `bsdtar`)
- **Second source:** `LICENSE` from raw GitHub URL (checksum = `SKIP`)
- **Checksum type in PKGBUILD:** `sha256sums` (not arch-specific)

### GitHub tag tarball packages
- **Upstream:** GitHub `<owner>/<repo>` — uses tag tarballs, not release assets
- **Source artifact:** `$pkgname-$pkgver.tar.gz` from `https://github.com/<owner>/$pkgname/archive/refs/tags/$pkgver.tar.gz`
- **Checksum type in PKGBUILD:** `sha256sums` (not arch-specific, `arch=('any')`)
- Inspect `depends`/`optdepends` for Python Qt binding requirements (PySide6/PyQt6 patterns)

## Parallel execution

When multiple packages need updates, the discovery (Step 1-2) and the per-package work (Step 3a-3b) are independent. Run them in parallel using `task` subagents — one subagent per outdated package. Each subagent clones, edits, builds, commits, and pushes its package independently. The build step (`makepkg -sf`) is CPU-bound but the packages are small enough that parallel builds are fine.
