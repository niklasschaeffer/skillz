---
name: dotfiles-sync-arch
description: "Sync an Arch/CachyOS dotfiles repo against the live system state — package lists, shell configs, install scripts"
---

# Dotfiles Sync — Arch/CachyOS

Sync a dotfiles/dev-env repo so its tracked files match the current live system.

## When to use
- User asks to "update the configuration," "sync dotfiles," or "update my setup"
- A dotfiles repo has drifted behind the live system (package lists stale, shell config changed)

## Procedure

### 1. Map the repo
Read the repo structure: package lists, shell configs, install scripts, dotfiles directory. Identify what's tracked vs what's live.

### 2. Split packages (Arch-specific)
Get the clean split of explicitly installed packages into official repos vs AUR:

```bash
# Explicit official = Qqe minus foreign (Qqm)
comm -23 <(pacman -Qqe | sort) <(pacman -Qqm | sort) > /tmp/pacman_official.txt
# Explicit AUR/foreign = Qqe intersect Qqm
comm -12 <(pacman -Qqe | sort) <(pacman -Qqm | sort) > /tmp/paru_explicit.txt
```

Key insight: `pacman -Qqe` lists explicitly installed. `pacman -Qqm` lists foreign (AUR/locally built). The intersection is explicit AUR; the difference is explicit official.

### 3. Compare configs
For each tracked file, diff the repo copy against the live copy at `$HOME`:
- `~/.config/fish/config.fish` vs `dotfiles/.config/fish/config.fish`
- `~/.config/fish/functions/custom_functions.fish` vs repo
- `~/.config/starship.toml` vs repo
- `git config --global --list` vs what the install script sets
- Tool versions (docker, docker-desktop) in install scripts vs live `--version`

### 4. Update files
Write the live content to the repo copies. Watch for:
- Trailing newlines (diff reports `\ Kein Zeilenumbruch am Dateiende`)
- Contradictory script settings (e.g., `pull.rebase false` then `pull.rebase true` in the same script — keep the one matching live `git config`)
- Version strings in install scripts (docker_version, docker_desktop_version)

### 5. Verify
Diff every updated repo file against its live counterpart. All must exit 0.

## Notes
- The repo's package lists are curated selections for a fresh install, NOT every package on the system. Check whether the list is meant to be exhaustive or curated before overwriting. If the repo has ~50 packages and the system has ~300, the list is likely curated additional packages — confirm intent.
- Secrets/API keys in shell configs: these are the user's live config. Copy as-is; the repo is private (intranet git host).
