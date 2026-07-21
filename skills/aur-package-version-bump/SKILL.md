---
name: aur-package-version-bump
description: "Bump an AUR -bin package to a new upstream release version by updating PKGBUILD, .SRCINFO, and building with makepkg"
---

## When to Use

When you need to update an AUR binary package (`*-bin` or `*-appimage`) to a new upstream version.

## Steps

1. **Fetch current PKGBUILD and .SRCINFO** from the AUR git repo:
   - `https://aur.archlinux.org/cgit/aur.git/plain/PKGBUILD?h=<pkgname>`
   - `https://aur.archlinux.org/cgit/aur.git/plain/.SRCINFO?h=<pkgname>`

2. **Find the new upstream release**:
   - **GitHub-hosted releases**: check the API for exact asset filenames and sha256 digests:
     `https://api.github.com/repos/<owner>/<repo>/releases/tags/<tag>`
   - **Custom release servers** (no directory listing): probe candidate version URLs with `curl -sI` and check for HTTP 200 vs 404:
     ```bash
     for v in 2.4.0 2.5.0 3.0.0; do
       curl -sI "https://releases.example.com/linux-x64/App-${v}.AppImage" | head -1
     done
     ```
   - The AUR package page itself shows the current version — increment from there.

3. **Clone and update**:
   ```bash
   git clone https://aur.archlinux.org/<pkgname>.git
   cd <pkgname>
   ```
   - Edit `PKGBUILD`: change `pkgver`, and `source` URL / `sha256sums` if applicable.
   - **Prefer `makepkg --printsrcinfo > .SRCINFO`** to regenerate `.SRCINFO` from the edited PKGBUILD rather than hand-editing it — avoids alignment errors.

4. **Compute sha256** (if the PKGBUILD pins hashes instead of `SKIP`):
   - Set `sha256sums=('SKIP')` temporarily, run `makepkg -o` to download sources, then:
     ```bash
     sha256sum src/<downloaded-file>
     ```
   - Paste the hash back into PKGBUILD and regenerate `.SRCINFO`.

5. **Build**:
   ```bash
   makepkg -sf
   ```

6. **Verify**:
   - `pacman -Qp <pkg>.pkg.tar.zst` — check package metadata
   - `pacman -Qlp <pkg>.pkg.tar.zst` — list file contents

7. **Install**:
   - `sudo pacman -U <pkg>.pkg.tar.zst`

## Notes
- For `-bin`/`-appimage` packages, usually only `pkgver`, `source` URL, `sha256sums`, and `noextract` change.
- If the upstream naming convention changed (e.g., `v0.44.0.1` → `v0.46.0`), update the tag format in the URL accordingly.
- `sha256sums=('SKIP')` is common in AUR `-bin` PKGBUILDs; leave as-is unless you want to pin the hash.
- Always regenerate `.SRCINFO` with `makepkg --printsrcinfo > .SRCINFO` after editing the PKGBUILD — manual edits to `.SRCINFO` are error-prone.
