---
name: clone-lfs-repo-without-git-lfs
description: "Clone a GitHub repo that uses git-lfs when git-lfs is not installed, by temporarily removing the global filter.lfs config"
---

# Clone an LFS-enabled repo without git-lfs installed

## When to use
You need to clone a GitHub repo that has git-lfs files but `git-lfs` is not installed on the machine. The global git config has `filter.lfs.process = git-lfs filter-process` which causes clone/checkout to fail with `smudge-Filter 'lfs' fehlgeschlagen` or `git-lfs: Kommando nicht gefunden`.

## Procedure

1. **Save the current LFS config** (so you can restore it):
   ```bash
   git config --global --get filter.lfs.process
   git config --global --get filter.lfs.smudge
   git config --global --get filter.lfs.clean
   git config --global --get filter.lfs.required
   ```

2. **Temporarily remove all LFS filter config**:
   ```bash
   git config --global --unset filter.lfs.process
   git config --global --unset filter.lfs.smudge
   git config --global --unset filter.lfs.clean
   git config --global --unset filter.lfs.required
   # If the section won't go away:
   git config --global --remove-section filter.lfs
   ```

3. **Clone normally** — LFS pointer files will be checked out as plain text pointers (not the real binary content), which is fine for source code work:
   ```bash
   git clone --depth 1 https://github.com/owner/repo.git
   ```

4. **Restore the LFS config immediately**:
   ```bash
   git config --global filter.lfs.process "git-lfs filter-process"
   git config --global filter.lfs.smudge "git-lfs smudge -- %f"
   git config --global filter.lfs.clean "git-lfs clean -- %f"
   git config --global filter.lfs.required true
   ```

## Notes
- `git -c filter.lfs.process= clone ...` does **not** work reliably — the global config's `required = true` and the `smudge`/`clean` filters are still picked up from the global scope. You must actually unset them globally.
- LFS-tracked files (images, videos, binaries) will be text pointer stubs, not real content. This is fine for code changes; install git-lfs if you need the actual binaries.
- For `git diff` / `git commit` after editing, the same LFS filter issue can recur if the config is restored. Either keep LFS unset while working, or only restore it after you're done with git operations.
