---
name: melonloader-linux-crash-diagnosis
description: Diagnose MelonLoader crashes on Linux native Unity games — distinguishes ptrace_scope failures from Unity 6 Il2CppInterop Class::Init SIGSEGV crashes
---

# MelonLoader Linux Crash Diagnosis

## When to use
Debugging a MelonLoader-modded Unity game crashing on Linux (native, not Proton).

## Diagnostic procedure

### Step 1: Identify the crash from the log

Look for these two signature errors:

**Error A — ptrace snapshot failure (non-fatal):**
```
[ERROR] System.ArgumentException: Unable to create a snapshot of process XXXX.
  ---> Microsoft.Diagnostics.NETCore.Client.ServerErrorException: Write dump failed
  at Microsoft.Diagnostics.Runtime.LinuxSnapshotTarget.CreateSnapshotFromProcess(Int32 pid)
  at MelonLoader.CoreClrUtils.CoreClrDelegateFixer.SanityCheckDetour
```
Cause: `kernel.yama.ptrace_scope ≥ 1` blocks self-ptrace. Non-fatal (MelonLoader catches it) but the delegate sanity check is skipped.

**Error B — Class::Init SIGSEGV (the actual crash):**
```
[WARNING] [Il2CppInterop] Class::Init signatures have been exhausted, using a substitute!
<process terminated by signal SIGSEGV>
```
Cause: Il2CppInterop cannot find `Class::Init` method signatures in `GameAssembly.so` because Unity 6 (6000.x) changed the IL2CPP binary layout. The substitute signature has wrong memory layout → invalid pointer dereference → SIGSEGV.

### Step 2: Check the Unity version

In the log, find:
```
Unity Version: 6000.x.xf1
```
If it's 6000.x (Unity 6) and Game Type is Il2cpp → the Class::Init crash is an **upstream MelonLoader bug**, not a config problem.

### Step 3: Determine if fixable

| Unity version | Status |
|---|---|
| Unity 5.x–2021.x | Usually works; ptrace fix may help |
| Unity 2022.x | Mostly works |
| Unity 6000.x (Unity 6) | **Broken upstream** (GitHub issue #1159, open as of June 2026) |

### Fixes

**For ptrace failure (Error A):**
```bash
# Temporary
echo 0 | sudo tee /proc/sys/kernel/yama/ptrace_scope
# Permanent: /etc/sysctl.d/99-melonloader.conf
kernel.yama.ptrace_scope = 0
```

**For Unity 6 Class::Init crash (Error B):**
- No config fix exists. This is upstream.
- Workarounds:
  1. Wait for MelonLoader update (fix in progress on alpha-development branch)
  2. Try CI builds: https://nightly.link/LavaGang/MelonLoader/workflows/build/alpha-development
  3. Run the **Windows** game build through Proton with Windows MelonLoader installed (native Linux fails, Proton may work — issue #606)
  4. Check the specific mod's GitHub for version guidance

### Key log lines to grep
- `Unity Version:` → determines if Unity 6
- `Game Type:` → must be `Il2cpp` for Class::Init issue to apply
- `Class::Init signatures have been exhausted` → the crash trigger
- `Unable to create a snapshot of process` → ptrace issue
- `SIGSEGV` → confirms the crash

## Verified
2026-06-23 on CachyOS (kernel 7.1.1, ptrace_scope=1) with My Dystopian Robot Girlfriend 0.96.7 (Unity 6000.3.8f1, Il2cpp) + MelonLoader v0.7.3 + MoanMod v1.4.2-pre.
