"""尺寸预设（6档）+ 质量档按抽卡图自动 2x —— 本机 ComfyUI 小组件。

六档：竖屏 720×1280 / 竖屏2x 1440×2560 / 横屏 1024×768 / 横屏2x 2048×1536 /
      正方 1024×1024 / 正方2x 2048×2048。
"""
from comfy_api.latest import ComfyExtension, io

PRESETS = {
    "竖屏 720×1280": (720, 1280),
    "竖屏2x 1440×2560": (1440, 2560),
    "横屏 1024×768": (1024, 768),
    "横屏2x 2048×1536": (2048, 1536),
    "正方 1024×1024": (1024, 1024),
    "正方2x 2048×2048": (2048, 2048),
}
PRESET_NAMES = list(PRESETS.keys())

BASE_TO_2X = {
    (720, 1280): (1440, 2560),
    (1024, 768): (2048, 1536),
    (1024, 1024): (2048, 2048),
    (1440, 2560): (1440, 2560),
    (2048, 1536): (2048, 1536),
    (2048, 1535): (2048, 1536),
    (2048, 2048): (2048, 2048),
}


def _round16(v):
    return max(16, int(round(v / 16.0)) * 16)


class ResolutionPreset6(io.ComfyNode):
    @classmethod
    def define_schema(cls):
        return io.Schema(
            node_id="ResolutionPreset6",
            display_name="尺寸预设 (6档)",
            category="utilities",
            description="竖屏/竖屏2x/横屏/横屏2x/正方/正方2x 六档分辨率。",
            inputs=[io.Combo.Input("preset", options=PRESET_NAMES, default=PRESET_NAMES[0])],
            outputs=[io.Int.Output("width"), io.Int.Output("height")],
        )

    @classmethod
    def execute(cls, preset):
        w, h = PRESETS[preset]
        return io.NodeOutput(w, h)


class QualitySizeFromImage(io.ComfyNode):
    @classmethod
    def define_schema(cls):
        return io.Schema(
            node_id="QualitySizeFromImage",
            display_name="质量档尺寸 (按抽卡图自动 2x)",
            category="utilities",
            description="按抽卡图尺寸自动选对应 2x 档；非预设比例按长边等比放大。",
            inputs=[io.Image.Input("image")],
            outputs=[
                io.Int.Output("width"),
                io.Int.Output("height"),
                io.String.Output("label"),
            ],
        )

    @classmethod
    def execute(cls, image):
        h = int(image.shape[1])
        w = int(image.shape[2])
        if (w, h) in BASE_TO_2X:
            nw, nh = BASE_TO_2X[(w, h)]
            label = "%d×%d" % (nw, nh)
        else:
            long_side = 2560 if h > w else 2048
            if w >= h:
                nw = long_side
                nh = _round16(h * long_side / w)
            else:
                nh = long_side
                nw = _round16(w * long_side / h)
            label = "自动 %d×%d" % (nw, nh)
        return io.NodeOutput(nw, nh, label)


class DshResolutionPresets(ComfyExtension):
    async def get_node_list(self):
        return [ResolutionPreset6, QualitySizeFromImage]


async def comfy_entrypoint():
    return DshResolutionPresets()
