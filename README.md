# comfyui-runpod

Pre-baked RunPod inference image for `comfy-cloud-studio`, layered on top of `runpod/pytorch:1.0.2-cu1281-torch280-ubuntu2404` so RunPod hosts reuse the cached PyTorch/CUDA base layers and only pull the lightweight delta layer.

## What's pre-baked
- `rclone` and `zstd` for fast parallel Google Drive model/output sync
- `/opt/comfy_bundle/ComfyUI` (`Comfy-Org/ComfyUI`)
- `/opt/comfy_bundle/ComfyUI/custom_nodes/`:
  - `ComfyUI-KJNodes`
  - `ComfyUI-Image-Saver`
  - `dsh_resolution_presets.py`
  - `dsh_random_seed/`
- `/opt/comfy_bundle/pybase`: ComfyUI Python dependencies (pinned against the base image's `torch`/`torchvision`/`torchaudio`) + `simpleeval`, `piexif`, `color-matcher`, `mss`, `hf_transfer`

## Usage
Published to `ghcr.io/maerddaedbot/comfyui-runpod:cu128` (and `:latest`).

`colab_batch_worker.py` automatically detects `/opt/comfy_bundle/ComfyUI` and `/opt/comfy_bundle/pybase` on RunPod, skipping Google Drive environment download and extraction (`0s env setup`), while keeping models under `/workspace/models`.
