"""Run Depth Anything V2 on images and save input | depth side by side.

    python depth_preview.py <image> [<image> ...] [--model small|base|large]
"""
import argparse
import time
from pathlib import Path

import matplotlib
import numpy as np
import torch
from PIL import Image
from transformers import pipeline

MODELS = {
    "small": "depth-anything/Depth-Anything-V2-Small-hf",
    "base": "depth-anything/Depth-Anything-V2-Base-hf",
    "large": "depth-anything/Depth-Anything-V2-Large-hf",
}
SCALE = 3  # frames are 256x96, enlarge the preview


def main():
    p = argparse.ArgumentParser()
    p.add_argument("images", nargs="+")
    p.add_argument("--model", choices=MODELS, default="base")
    p.add_argument("--out_dir", default="depth_preview")
    args = p.parse_args()

    device = 0 if torch.cuda.is_available() else -1
    pipe = pipeline("depth-estimation", model=MODELS[args.model], device=device)
    out_dir = Path(args.out_dir)
    out_dir.mkdir(exist_ok=True)

    for path in map(Path, args.images):
        img = Image.open(path).convert("RGB")
        t0 = time.time()
        # Relative inverse depth at the input size, 0-255: bright = near.
        depth = np.array(pipe(img)["depth"], dtype=np.float32) / 255
        dt = time.time() - t0
        coloured = (matplotlib.colormaps["inferno"](depth)[..., :3] * 255).astype(np.uint8)
        both = np.concatenate([np.array(img), coloured], axis=1)
        out = Image.fromarray(both).resize((both.shape[1] * SCALE, both.shape[0] * SCALE), Image.NEAREST)
        out_path = out_dir / f"{path.stem}_{args.model}.png"
        out.save(out_path)
        print(f"{path} -> {out_path}  ({dt * 1000:.0f} ms)")


if __name__ == "__main__":
    main()
