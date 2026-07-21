---
name: aur-package-from-python-source
description: "Build an AUR package from a Python-source GitHub project (no prebuilt binaries) — dependency mapping, FHS layout, byte-compile hygiene, AUR submission via SSH with master branch"
---

# Build an AUR Package from a Python-Source GitHub Project

Use when the user asks to "build an AUR package" for a GitHub project that ships Python source (not prebuilt binaries), especially KDE/Desktop integration tools.

## 1. Recon the upstream

- Clone the repo (default branch may be `master`, not `main` — `git branch --show-current` after clone).
- Read: `requirements.txt`, `Makefile`, any `packaging/` dir (`.service`, `.desktop`, rpm spec), `check_deps.sh`.
- Collect all `import` / `from` statements across the `.py` files (including dynamically-imported heavy deps like `gi`, `PySide6`, `PyQt6`, `PIL`, `dbus`, `gst`).
- Check for `try: import X ... except ImportError: import Y` fallback patterns — these let you pick the lighter/available binding.

## 2. Check latest release

```bash
curl -s https://api.github.com/repos/<owner>/<repo>/releases/latest | grep -E '"tag_name"|"tarball_url"|"browser_download_url"'
```

Download the tag tarball and compute sha256:
```bash
curl -sL -o <pkgname>-<pkgver>.tar.gz "https://github.com/<owner>/<repo>/archive/refs/tags/<tag>.tar.gz"
sha256sum <pkgname>-<pkgver>.tar.gz
```
Verify the tarball's top-level dir name (`tar -tzf` | head -1) — it's usually `<repo>-<tag>/`.

## 3. Map dependencies to Arch packages

| Upstream (Fedora/Ubuntu) | Arch package |
|---|---|
| `python3-dbus` | `python-dbus` |
| `python3-gi` / `python3-gobject` | `python-gobject` |
| `python3-pillow` | `python-pillow` |
| `python3-pyside6` | **NO official/AUR package** — use `python-pyqt6` if source has PyQt6 fallback |
| `gstreamer1` | `gstreamer` |
| `gstreamer1-plugins-base` | `gst-plugins-base` |
| `pipewire-gstreamer` | `gst-plugin-pipewire` |
| `pipewire` | `pipewire` |
| `fontconfig` (`fc-match`) | `fontconfig` |

- `at-spi2-core` (AT-SPI typelib) → `optdepends` if only used in try/except wrapped code.
- `xdg-desktop-portal` → `optdepends` (backend choice is the user's).
- `python` as an explicit hard dep is redundant (pulled transitively by python-* deps) — namcap flags it. Drop it.

## 4. PKGBUILD structure

- `arch=('any')` for pure Python.
- `license=('GPL-2.0-or-later')` etc. — use SPDX identifiers.
- Install scripts to `/usr/share/<pkgname>/` (FHS-idiomatic), NOT `/opt/` even if upstream's Makefile defaults to `/opt`.
- `.py` files: `install -m644` (not 755 — they're launched via interpreter).
- `check_deps.sh` and any shell scripts: `install -m755`.
- Add a `/usr/bin/<pkgname>` shim:
  ```sh
  #!/bin/sh
  exec /usr/bin/python3 /usr/share/<pkgname>/<main>.py "$@"
  ```
  This lets the systemd unit and .desktop file both reference `/usr/bin/<pkgname>` uniformly, and the script's `os.path.dirname(__file__)` still resolves helper scripts correctly.
- systemd user unit: `sed` the `ExecStart=` to point at `/usr/bin/<pkgname>`.
- .desktop file: `sed` `Exec=EXEC_PATH` → `Exec=/usr/bin/<pkgname>`; drop `Icon=` if no icon ships (the file has `NoDisplay=true` anyway).
- Install LICENSE to `/usr/share/licenses/<pkgname>/`.

## 5. Byte-compile (critical — avoids makepkg $pkgdir warning)

```bash
python -m compileall -q -d "$_appdir" "$pkgdir$_appdir"
```
The `-d` flag sets the root-relative path baked into `.pyc` files. WITHOUT it, `compileall` bakes the absolute `$pkgdir` build path, triggering `makepkg`'s "Paket enthält einen Verweis auf $pkgdir" warning and shipping non-reproducible `.pyc` files.

## 6. Build, verify, generate .SRCINFO

```bash
makepkg -sf                        # build — watch for $pkgdir reference warnings
makepkg --printsrcinfo > .SRCINFO  # mandatory for AUR upload
```

Verify:
- Extract the `.pkg.tar.zst` to a temp root and run `python3 -c "import importlib.util; ..."` on each script to confirm imports resolve.
- Run `python3 <script> --help` to confirm argparse works.
- `desktop-file-validate` on the .desktop file.
- Check `.pyc` `co_filename` is clean (root-relative, not build path):
  ```python
  import marshal
  with open('<path>.pyc','rb') as f:
      f.read(16); code=marshal.load(f); print(code.co_filename)
  ```
- `namcap PKGBUILD` and `namcap *.pkg.tar.zst` if available (often not installable without sudo — manual lint is the fallback).

## 7. AUR submission

AUR's canonical default branch is **`master`**, not `main`. If your local repo was initialized with `main`, rename it: `git branch -M main master`.

```bash
git clone ssh://aur@aur.archlinux.org/<pkgname>.git
cp PKGBUILD .SRCINFO <pkgname>/
cd <pkgname>
git add PKGBUILD .SRCINFO
git commit -m "Initial import"
git push --set-upstream aur master
```

**Prerequisite**: Your SSH public key must be registered at https://aur.archlinux.org/account/ → "SSH Public Key". Without it, push fails with `Permission denied (publickey)`.

**Do NOT push build artifacts** (`.pkg.tar.*`, source tarballs, `src/`, `pkg/`) — add a `.gitignore`:
```
*.pkg.tar.*
*.tar.gz
*.tar.xz
src/
pkg/
```

## Common pitfalls

- **`/opt` install path**: upstream Makefiles often default to `/opt/<pkg>`. Override to `/usr/share/<pkg>` for AUR.
- **PySide6 unavailable**: no `python-pyside6` in official repos or AUR. Use `python-pyqt6` if the source has a fallback.
- **`compileall` without `-d`**: bakes `$pkgdir` into `.pyc` → makepkg warning + non-reproducible build.
- **`.py` files with 755 mode**: style nit; use 644 — the shim/interpreter is the entry point.
- **`python` as explicit hard dep**: redundant; namcap flags it.
- **User systemd units**: AUR packages cannot auto-enable user services. Document `systemctl --user enable --now <svc>` in post-install or README.
- **Branch name `main` vs `master`**: AUR expects `master`. `git push --set-upstream aur main` fails with "Src-Refspec main entspricht keiner Referenz" if the branch was renamed; use `master`.
- **SSH key not registered**: `Permission denied (publickey)` on push — register key at AUR account page first.
- **Build artifacts in repo**: AUR repos should only contain `PKGBUILD`, `.SRCINFO`, and ancillary files (`.gitignore`, patches, `.install`). Never push `.pkg.tar.*` or source tarballs.
