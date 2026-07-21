---
name: vastai-lada-cloud-decensoring
description: Run Lada video mosaic restoration on vast.ai cloud GPUs using PyTorch CUDA image with onstart install (Lada Docker image lacks SSH)
---

## When to use
When you need to run Lada (ladaapp/lada) video mosaic restoration on a cloud GPU because local AMD ROCm is too slow (~5-6h on RX 9070 vs ~1.5-2h on RTX 4090).

## Prerequisites
- vast.ai account and API key (get from https://cloud.vast.ai/account/)
- vastai CLI installed: `pip install vastai`
- Input video file ready locally

## CRITICAL: Do NOT use ladaapp/lada:latest Docker image
The official Lada Docker image does NOT include SSH, making it unusable as a vast.ai on-demand instance. Vast.ai requires SSH for file transfer and remote commands.

## Correct approach: Standard PyTorch CUDA image + onstart install script

### 1. Configure API key
```bash
vastai set api-key <YOUR_API_KEY>
```

### 2. Search for cheapest GPU
```bash
vastai search offers 'gpu_name=RTX_4090' --order 'dph_total asc' --limit 5
vastai search offers 'gpu_name=RTX_3090' --order 'dph_total asc' --limit 5
```

### 3. Create onstart install script
Bash script that installs ffmpeg/git/wget/ssh, clones Lada from codeberg, creates venv with uv sync --extra nvidia, applies patches, downloads model weights, touches /tmp/lada_ready when done. See ~/.decensor-hentai/lada-onstart.sh

### 4. Create instance with PyTorch CUDA image
```bash
vastai create instance <OFFER_ID> --image pytorch/pytorch:2.6.0-cuda12.6-cudnn9-runtime --disk 80 --onstart /path/to/lada-onstart.sh
```

### 5. Wait for running + install complete
```bash
vastai show instances  # wait for "running"
ssh -p <PORT> root@<HOST> "test -f /tmp/lada_ready"  # wait for install
```

### 6. Upload, run, download, destroy
```bash
scp -P <PORT> input.mp4 root@<HOST>:/root/
ssh -p <PORT> root@<HOST> "cd /root/lada && source .venv/bin/activate && lada-cli --input /root/input.mp4 --output /root/output.mp4 --device cuda:0"
scp -P <PORT> root@<HOST>:/root/output.mp4 ./
vastai destroy instance <CONTRACT_ID>
```

## Cost estimates (2026-06)
- RTX 3090: ~$0.15/hr, ~3h, ~$0.45 total
- RTX 4090: ~$0.54/hr, ~1.5h, ~$1.00 total (best value)
- A100: ~$1.73/hr, ~0.8h, ~$1.40 total

## GPU speed ranking for Lada (BasicVSR++ inference)
- RTX 3090: ~71 TFLOPS, ~3h for 42k frames
- RTX 4090: ~165 TFLOPS, ~1.5h (best value)
- A100: ~312 TFLOPS, ~0.8h (fastest)

## Security
- Regenerate vast.ai API key after sharing or job completion
- Lada Docker image is CUDA-only, won't work on AMD/ROCm

## Files
- Fish automation script: ~/.decensor-hentai/vast-lada.fish
- Onstart install script: ~/.decensor-hentai/lada-onstart.sh
