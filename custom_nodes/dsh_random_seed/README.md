# dsh_random_seed — 每次运行都重掷的随机 seed 节点

- 用途：B 抽卡 / B4 极速 工作流的 KSampler.seed 来源，解决前端"运行次数"模式不 randomize 的问题
- 原理：`IS_CHANGED` 返回 NaN，ComfyUI 视为输入每次都变，强制重算
- 位置：容器内 `/root/ComfyUI/custom_nodes/dsh_random_seed/`（容器层，重建会丢）
- 容器重建后恢复：
  `docker cp /mnt/d/ai/custom_nodes-persist/dsh_random_seed comfyui:/root/ComfyUI/custom_nodes/ && docker restart comfyui`
- 创建：2026-12-26
