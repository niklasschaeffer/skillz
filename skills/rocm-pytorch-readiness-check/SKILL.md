---
name: rocm-pytorch-readiness-check
description: "Set up ComfyUI + DiffusionCreamPy for hentai decensoring on AMD ROCm (Arch/CachyOS), including the ROCm PyTorch trap, TMPDIR fix, and torch-overwrite protection"
---

# ROCm PyTorch Readiness Check (AMD GPU, Arch/CachyOS)

Use before any local ML/GPU work on an AMD-Radeon Linux box, or when PyTorch reports `cuda.is_available() == False` despite a working GPU.

## The trap
AMD GPUs speak ROCm/HIP, but PyTorch's ROCm build still exposes the device through the `torch.cuda.*` API surface. If the installed wheel is a **CUDA** build (version string ends in `+cuNNN`), `torch.cuda.is_available()` returns `False` and the GPU silently goes unused — even when ROCm itself is healthy. This is the single most common reason "PyTorch won't use my AMD GPU."

## Diagnostic sequence
Run these in parallel where independent.

1. **Confirm the GPU is seen by ROCm** — `rocminfo | grep -E 'Marketing Name|Name:|Memory Size'`
   - Expect a `gfx####` agent (e.g. `gfx1201` for RX 9070). If absent → ROCm/driver problem, not PyTorch.

2. **Check installed ROCm packages** — `pacman -Q | grep -iE 'rocm-hip|amdgpu|mesa|vulkan-radeon|libdrm'`
   - Want `rocm-hip-runtime`/`rocm-hip-sdk` plus `mesa`, `vulkan-radeon`, `opencl-mesa`, `linux-firmware-amdgpu`.

3. **Check PyTorch build flavor** — `python -c "import torch; print(torch.__version__, 'rocm', getattr(torch.version,'hip',None), 'avail', torch.cuda.is_available())"`
   - **Bad:** version ends `+cu130` / `+cuNNN` (CUDA build). `hip` prints `None`, `avail` `False`.
   - **Good:** version ends `+rocm...` or has no CUDA suffix, `hip` prints a ROCm version, `avail` `True`.

4. **Check OpenGL/Vulkan renderer** — `glxinfo -B | grep -E 'renderer|OpenGL version'`
   - Confirms the AMD driver stack (`radeonsi, gfx####`) is live at the display layer.

## Fix when the CUDA wheel is installed
Install the ROCm wheel in a dedicated venv. Use Python **3.10–3.12** (NOT 3.13+, the ComfyUI/custom-node ecosystem and many wheels lag the latest CPython).

### Index URL
The AMD `pytorch-rolling` index is often empty. Use the official PyTorch nightly ROCm index:
```
https://download.pytorch.org/whl/nightly/rocm7.2
```
For versioned releases, AMD's `rocm-rel-7.2` index (https://repo.radeon.com/rocm/manylinux/rocm-rel-7.2/) has validated wheels (e.g. `torch-2.9.1+rocm7.2.0-cp312`).

### CRITICAL: TMPDIR
The ROCm torch wheel is ~6.2GB; with torchvision/torchaudio total ~13GB. If `/tmp` is tmpfs (RAM-backed, typically 16GB), pip will fail with `OSError: [Errno 28] No space left on device`. Set `TMPDIR` to a directory on a disk partition with >20GB free:
```bash
mkdir -p ~/project/tmp
TMPDIR=~/project/tmp pip install --pre torch torchvision torchaudio \
  --index-url https://download.pytorch.org/whl/nightly/rocm7.2
```

### Python via mise
If system Python is too new (3.14+), use mise to install 3.12:
```bash
mise install python@3.12
cd ~/project && mise use python@3.12  # pins to project via mise.toml
python -m venv venv
```

### CRITICAL: Protect ROCm wheels from ComfyUI requirements
ComfyUI's `requirements.txt` lists `torch`, `torchvision`, `torchaudio` without ROCm pins. Running `pip install -r requirements.txt` will overwrite the ROCm wheels with CUDA wheels from PyPI. Filter those lines out:
```python
with open(reqfile) as f:
    lines = [l.strip() for l in f if l.strip() and not l.startswith("#")]
filtered = [l for l in lines if not l.lower().startswith(("torch","torchvision","torchaudio"))]
```
Then install the filtered list. Same applies to custom node `requirements.txt` files. Install `torchsde` separately (pure-python, safe).

## Verify
```python
import torch
print(torch.__version__)  # should end with +rocm...
print(torch.cuda.is_available())  # True
print(torch.cuda.get_device_name(0))  # AMD Radeon RX 9070
```

## ComfyUI smoke test
```bash
cd ComfyUI && source venv/bin/activate
timeout 60 python main.py --listen 127.0.0.1 --port 8188 --quick-test-for-ci
```
Look for: `Device: cuda:0 AMD Radeon RX 9070 : native`, `AMD arch: gfx1201`, `ROCm version: (7, 2)`.

## What this does NOT verify
- Model loading, custom-node compatibility, or end-to-end pipeline throughput — only that PyTorch can address the GPU. Run a tiny tensor matmul on `torch.cuda` to confirm compute path.
- Vulkan/DirectML paths (alternative for AMD but slower for SDXL); prefer ROCm when available.
- gfx1201 (RX 9070) is natively supported by the nightly ROCm 7.2 wheel as of 2026-06. If a future wheel drops gfx12, set `HSA_OVERRIDE_GFX_VERSION=11.0.0` as fallback.
