"""Random seed that re-rolls on every queue execution.

ComfyUI caches node outputs while inputs are unchanged; IS_CHANGED returning
NaN forces this node to re-execute every run, so each queued prompt gets a
fresh seed. Outputs INT for KSampler.seed. Install: copy this folder into
ComfyUI/custom_nodes/ and restart.
"""
import random


class RandomSeedEveryRun:
    @classmethod
    def INPUT_TYPES(cls):
        return {"required": {
            "minimum": ("INT", {"default": 1, "min": 0, "max": 1125899906842624}),
            "maximum": ("INT", {"default": 1125899906842624, "min": 1, "max": 1125899906842624}),
        }}

    RETURN_TYPES = ("INT",)
    RETURN_NAMES = ("seed",)
    FUNCTION = "run"
    CATEGORY = "utils/seed"

    def run(self, minimum, maximum):
        return (random.randint(minimum, maximum),)

    @classmethod
    def IS_CHANGED(cls, **kwargs):
        return float("nan")


NODE_CLASS_MAPPINGS = {"RandomSeedEveryRun": RandomSeedEveryRun}
NODE_DISPLAY_NAME_MAPPINGS = {"RandomSeedEveryRun": "Random Seed (every run)"}
