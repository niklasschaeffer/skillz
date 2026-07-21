---
name: hentai-decensor-comfyui-setup
description: "Set up ComfyUI + DiffusionCreamPy (images), DeepMosaics, and ProPainter (video inpainting) for hentai decensoring on AMD ROCm, including torch-overwrite protection, ancient-deps bypass, model download recipes, and GPU starvation fixes"
---

# Hentai Decensor Setup: ComfyUI + DeepMosaics + ProPainter

Full pipeline setup for decensoring hentai **images** (ComfyUI + DiffusionCreamPy SDXL) and **videos** (DeepMosaics and ProPainter). The three complement each other: DeepMosaics for fast full-video passes, ProPainter for higher-quality flow-based video inpainting, ComfyUI for high-quality per-frame refinement.

## Prerequisites
- Working PyTorch with GPU access (for AMD ROCm, see the `rocm-pytorch-readiness-check` skill)
- Python 3.10–3.12 venv (NOT 3.13+ — ComfyUI/custom-node ecosystem lags)
- ffmpeg installed system-wide
- ~30GB disk space (ComfyUI + models + DeepMosaics models)

## Part A: ComfyUI Image Pipeline

### 1. Clone repos
```bash
git clone https://github.com/comfyanonymous/ComfyUI.git
git clone https://github.com/Schwi-AI/DiffusionCreamPy.git
```

### 2. Install ComfyUI requirements (PROTECT torch)
ComfyUI's `requirements.txt` lists bare `torch`/`torchvision`/`torchaudio` — on a custom ROCm build these get silently overwritten with CUDA wheels. Filter them out:
```python
with open("ComfyUI/requirements.txt") as f:
    lines = [l.strip() for l in f if l.strip() and not l.startswith("#")]
filtered = [l for l in lines if not l.lower().startswith(("torch","torchvision","torchaudio"))]
```
Install `torchsde` separately (pure-python, safe).

### 3. Clone custom nodes
```bash
cd ComfyUI/custom_nodes
git clone https://github.com/ltdrdata/ComfyUI-Manager.git
git clone https://github.com/Kosinkadink/ComfyUI-Advanced-ControlNet.git
git clone https://github.com/Fannovel16/comfyui_controlnet_aux.git
git clone https://github.com/Acly/comfyui-inpaint-nodes.git
git clone https://github.com/CY-CHENYUE/ComfyUI-InpaintEasy.git
```
Install each node's `requirements.txt` the same filtered way (exclude torch lines).

### 4. Download models
**SDXL anime checkpoint** → `ComfyUI/models/checkpoints/`
- Animagine XL 4.0 Opt: `https://huggingface.co/cagliostrolab/animagine-xl-4.0/resolve/main/animagine-xl-4.0-opt.safetensors` (~6.5GB)

**ControlNet Union Promax for SDXL** → `ComfyUI/models/controlnet/`
- `https://huggingface.co/xinsir/controlnet-union-sdxl-1.0/resolve/main/diffusion_pytorch_model_promax.safetensors` (~2.4GB)
- Rename to `controlnet-union-sdxl-1.0.safetensors`

### 5. Copy workflows
```bash
cp DiffusionCreamPy/workflows/*.json ComfyUI/user/default/workflows/
```
Three workflows: Bar-CNet++ (bar removal), Mosaic-CNet++ (mosaic removal), Inpaint-CNet++ (refinement).

### 6. Smoke test
```bash
cd ComfyUI && source <venv>/bin/activate
timeout 60 python main.py --listen 127.0.0.1 --port 8188 --quick-test-for-ci
```

### Image usage
- **Bars:** paint censored areas solid green (#00FF00, pencil tool, AA off) in GIMP/Krita → load into Bar workflow → run
- **Mosaic:** load image → right-click Load Image node → MaskEditor → paint over mosaic → run Mosaic workflow
- **Refine:** use Inpaint workflow for seam cleanup / detail adjustment
- Tuning: `denoise` 0.5–1.0 (mosaic), `demosaic` 3–5, `mask_blur = mask_grow * 2`

## Part B: DeepMosaics Video Pipeline

### 1. Clone
```bash
git clone https://github.com/HypoX64/DeepMosaics.git
```

### 2. Install deps (DO NOT use pinned versions)
DeepMosaics `requirements.txt` pins ancient versions (torch 1.7.1, numpy 1.19.3, opencv 4.5.1.48) that won't build on Python 3.12. Install modern unpinned versions, skipping torch/torchvision/numpy:
```bash
pip install opencv-python matplotlib tensorboardX scikit-image
```

### 3. Download models
The models are on Google Drive (folder ID: `1LTERcN33McoiztYEwBxMuRjjgxh4DEPs`). Use `gdown`:
```bash
pip install gdown
gdown --folder 1LTERcN33McoiztYEwBxMuRjjgxh4DEPs
```
This downloads everything (including old versions and style models). If it times out, download only the two needed files individually:
```bash
gdown 11uUaHPVq5zubGP9_xAOb5O1vPu9GK0XR -O pretrained_models/mosaic/mosaic_position.pth
gdown 1ulct4RhRxQp1v5xwEmUH7xz7AK42Oqlw -O pretrained_models/clean_youknow_video.pth
gdown 1O0_wjcl4o_NcjCMhFNsHgbBg7AlvQFAp -O pretrained_models/clean_youknow_resnet_9blocks.pth
```
**Required models:**
- `mosaic_position.pth` (48MB) → `pretrained_models/mosaic/mosaic_position.pth` (detects mosaic location)
- `clean_youknow_video.pth` (102MB) → `pretrained_models/` (video mosaic removal, BVDNet architecture)
- `clean_youknow_resnet_9blocks.pth` (44MB) → `pretrained_models/` (image mosaic removal)

### 4. CRITICAL: mosaic_position_model_path
The code looks for `mosaic_position.pth` in the same directory as `--model_path`. If your models are in different dirs, pass `--mosaic_position_model_path` explicitly:
```bash
python deepmosaic.py --media_path "input.mp4" \
  --model_path ./pretrained_models/clean_youknow_video.pth \
  --mosaic_position_model_path ./pretrained_models/mosaic/mosaic_position.pth \
  --gpu_id 0
```

### Video usage
```bash
python deepmosaic.py --media_path "input.mp4" \
  --model_path ./pretrained_models/clean_youknow_video.pth \
  --mosaic_position_model_path ./pretrained_models/mosaic/mosaic_position.pth \
  --gpu_id 0
```
- Process specific time range: `--start_time "00:01:30" --last_time "00:05:00"`
- Adjust detection sensitivity: `--mask_threshold 30` (lower = more sensitive)
- Output saved to `./result/`

### Why DeepMosaics not DeepMosaicsPlus
DeepMosaicsPlus (the optimized fork) requires Windows + DirectML (`torch-directml` doesn't exist on Linux). The original DeepMosaics uses standard `torch.cuda` API, which works on ROCm since ROCm exposes the GPU through the CUDA API surface.

## Part C: ProPainter Video Inpainting Pipeline

ProPainter (daniabib/ComfyUI_ProPainter_Nodes) uses 2023 flow-based propagation with a spatiotemporal transformer for video inpainting. Better quality than DeepMosaics with native temporal consistency, ~6-8GB VRAM, fast (non-diffusion). Models auto-download from GitHub releases.

### 1. Install custom nodes
```bash
cd ComfyUI/custom_nodes
git clone https://github.com/daniabib/ComfyUI_ProPainter_Nodes.git
git clone https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite.git
pip install imageio-ffmpeg
```

### 2. ROCm version regex fix
ProPainter's `model/misc.py` line 64 uses `re.match` to parse torch version, which fails on ROCm version strings like `2.14.0.dev20260624+rocm7.2`. Replace with `re.findall`:
```python
# In model/misc.py, replace the re.match pattern with:
version = re.findall(r'(\d+\.)(\d+\.)?(\d+\.)?', torch.__version__)
```

### 3. Mask generation
ProPainter needs a mask video where white = censored areas, black = keep areas. Generate with DeepMosaics' `mosaic_position.pth`:
```bash
python DeepMosaics/generate_mask.py --media_path input.mp4 \
  --model_path ./DeepMosaics/pretrained_models/clean_youknow_video.pth \
  --mosaic_position_model_path ./DeepMosaics/pretrained_models/mosaic/mosaic_position.pth
```

### 4. Workflow structure
- `VHS_LoadVideoPath` (input video, absolute path) → `ProPainterInpaint` → `VHS_VideoCombine`
- `VHS_LoadVideoPath` (mask video) → `ImageToMask` (channel=red) → `ProPainterInpaint`
- ProPainterInpaint params: width/height (process size, must be div by 8), `fp16=enable` for speed

### 5. CRITICAL: GPU starvation fix
The upstream ProPainter node code has **7 `torch.cuda.empty_cache()` calls** in `propainter_inference.py` that force full GPU synchronization after every processing chunk. On ROCm this starves the GPU to 4-10% utilization. To fix:

1. **Remove all `torch.cuda.empty_cache()` calls** from `propainter_inference.py` (in `compute_flow`, `complete_flow`, `image_propagation`, `feature_propagation`). The PyTorch caching allocator handles fragmentation fine for typical batch sizes on 16GB VRAM.

2. **Pre-transfer `masks_dilated` to CPU once** before the `feature_propagation` hot loop, instead of calling `.cpu()` on the same tensor every iteration:
   ```python
   # Before the loop:
   masks_dilated_cpu = masks_dilated[0].cpu().permute(0, 2, 3, 1).numpy().astype(np.uint8)
   # Inside the loop, replace the per-iteration .cpu() call with:
   binary_masks = masks_dilated_cpu[neighbor_ids]
   ```

3. **Vectorize `convert_image_to_frames` and `convert_mask_to_frames`** in `utils/image_utils.py` to batch the `.detach().cpu()` transfer for all frames at once instead of looping per-frame.

**Result:** GPU utilization jumps from 4-10% to 94% on an AMD RX 9070.

## Key gotchas
- **TMPDIR:** ROCm torch wheel is ~6.2GB; on tmpfs `/tmp` (16GB RAM-backed) pip fails with ENOSPC. Set `TMPDIR` to a disk partition.
- **torch overwrite:** Any `requirements.txt` listing bare `torch` will replace your ROCm build with CUDA. Always filter.
- **Python version:** System Python 3.14+ is too new. Use mise (`mise install python@3.12 && mise use python@3.12`).
- **DeepMosaics deps:** Never `pip install -r requirements.txt` — the pinned ancient versions (torch 1.7.1, opencv 4.5.1.48) won't build on Python 3.12. Install modern unpinned versions instead.
- **GLSLShader:** In DiffusionCreamPy Bar workflow — is a built-in ComfyUI node, not a custom pack.
- **Temporal consistency:** DeepMosaics (deterministic pix2pix) is temporally stable; ProPainter (flow-based propagation) is temporally stable; ComfyUI SDXL per-frame inpainting flickers. Use DeepMosaics/ProPainter for video, ComfyUI for images or key-frame refinement.
- **VHS_LoadVideoPath paths:** When scripting ComfyUI API workflows that use VHS_LoadVideoPath (ComfyUI-VideoHelperSuite), pass an **absolute path** in the `video` field — it validates existence and does NOT auto-resolve bare filenames against `ComfyUI/input/`. Copy the file into `ComfyUI/input/` first, then reference it as an absolute path like `$COMFYUI/input/<filename>` (ensure `$COMFYUI` resolves to an absolute directory).
- **ProPainter empty_cache:** Never leave `torch.cuda.empty_cache()` in inference hot loops on ROCm — each call forces a full device sync, starving the GPU. Remove them; the caching allocator self-regulates.
