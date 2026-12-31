# Custom RunPod inference image for ComfyUI (Qwen-Image 2.1 + custom nodes + rclone/zstd)
# Reuses RunPod's official PyTorch 2.8 + CUDA 12.8.1 base layer so RunPod nodes
# already cache the heavy base image and only pull our lightweight delta layer.
FROM runpod/pytorch:1.0.2-cu1281-torch280-ubuntu2404

LABEL org.opencontainers.image.source="https://github.com/MaerdDaedBot/comfyui-runpod" \
      org.opencontainers.image.description="Pre-baked ComfyUI + KJNodes + Image-Saver + dsh custom nodes + rclone/zstd on RunPod PyTorch 2.8 CUDA 12.8"

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONUNBUFFERED=1 \
    HF_XET_HIGH_PERFORMANCE=1 \
    PYTORCH_CUDA_ALLOC_CONF=expandable_segments:True \
    COMFY_BUNDLE_DIR=/opt/comfy_bundle

# 1. System tools + static rclone (for high-speed parallel Google Drive sync)
RUN apt-get update && apt-get install -y --no-install-recommends \
      zstd git unzip curl ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && curl -fsSL https://downloads.rclone.org/rclone-current-linux-amd64.zip -o /tmp/rc.zip \
    && unzip -qo /tmp/rc.zip -d /tmp/rc \
    && install -m 755 /tmp/rc/rclone-*/rclone /usr/local/bin/rclone \
    && rm -rf /tmp/rc /tmp/rc.zip

# 2. Clone ComfyUI + community custom nodes into /opt/comfy_bundle/ComfyUI
RUN mkdir -p "${COMFY_BUNDLE_DIR}/pybase" \
    && git clone --depth 1 https://github.com/Comfy-Org/ComfyUI.git "${COMFY_BUNDLE_DIR}/ComfyUI" \
    && git clone --depth 1 https://github.com/kijai/ComfyUI-KJNodes.git "${COMFY_BUNDLE_DIR}/ComfyUI/custom_nodes/ComfyUI-KJNodes" \
    && git clone --depth 1 https://github.com/alexopus/ComfyUI-Image-Saver.git "${COMFY_BUNDLE_DIR}/ComfyUI/custom_nodes/ComfyUI-Image-Saver"

# 3. Copy local custom nodes
COPY custom_nodes/ /opt/comfy_bundle/ComfyUI/custom_nodes/

# 4. Install ComfyUI dependencies into /opt/comfy_bundle/pybase while pinning
#    the container's native CUDA 12.8 PyTorch 2.8 stack, then trim metadata.
RUN python3 -c "import importlib.metadata as m; \
print('\n'.join(f'{p}=={m.version(p)}' for p in ('torch','torchvision','torchaudio') if p in {d.metadata['Name'].lower() for d in m.distributions()}))" > /tmp/torch_constraints.txt \
    && awk '{line=$0; sub(/#.*/, "", line); gsub(/^[ \t]+|[ \t]+$/, "", line); if (line == "") next; pkg=line; sub(/(==|>=|<=|<|>|\[).*/, "", pkg); lpkg=tolower(pkg); if (lpkg=="torch" || lpkg=="torchvision" || lpkg=="torchaudio" || lpkg=="comfyui-workflow-templates") next; print $0}' "${COMFY_BUNDLE_DIR}/ComfyUI/requirements.txt" > /tmp/comfy_reqs.txt \
    && printf '\nsimpleeval\npiexif\ncolor-matcher\nmss\nhf_transfer\n' >> /tmp/comfy_reqs.txt \
    && PYTHONUSERBASE="${COMFY_BUNDLE_DIR}/pybase" python3 -m pip install --no-cache-dir -q --break-system-packages --user -c /tmp/torch_constraints.txt -r /tmp/comfy_reqs.txt \
    && find "${COMFY_BUNDLE_DIR}/ComfyUI" -name .git -type d -prune -exec rm -rf {} + \
    && find "${COMFY_BUNDLE_DIR}" -name __pycache__ -type d -prune -exec rm -rf {} + \
    && rm -f /tmp/torch_constraints.txt /tmp/comfy_reqs.txt

# 5. Build-time self-check (CPU-only runner friendly)
RUN rclone --version | head -n 1 \
    && zstd --version \
    && PYTHONUSERBASE="${COMFY_BUNDLE_DIR}/pybase" python3 -c "\
import sys, py_compile, torch, safetensors, einops, transformers, tokenizers, sentencepiece, aiohttp, PIL, scipy, kornia, spandrel, simpleeval, piexif, color_matcher, mss, hf_transfer; \
sys.path.insert(0, '${COMFY_BUNDLE_DIR}/ComfyUI'); \
import comfy_api.latest; \
py_compile.compile('${COMFY_BUNDLE_DIR}/ComfyUI/main.py', doraise=True); \
py_compile.compile('${COMFY_BUNDLE_DIR}/ComfyUI/custom_nodes/dsh_resolution_presets.py', doraise=True); \
py_compile.compile('${COMFY_BUNDLE_DIR}/ComfyUI/custom_nodes/dsh_random_seed/__init__.py', doraise=True); \
print('BUILD_CHECK_OK torch=' + torch.__version__)"

WORKDIR /workspace
