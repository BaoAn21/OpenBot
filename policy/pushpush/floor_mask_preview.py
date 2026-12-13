"""Auto-label the floor of camera frames the OpenBot-Fleet way and save a preview.

Depth Anything V2 gives relative inverse depth. On a flat floor it grows evenly
from the horizon down, so gradient / depth at a row is fixed by how far below
the horizon the row is; on anything standing up the gradient is about 0. Pixels
close to the flat-floor value are floor; GrabCut then snaps the border to the
image.

    python floor_mask_preview.py <image or folder> [...] [--every 20]
"""
import argparse
from pathlib import Path

import cv2
import matplotlib
import numpy as np
import torch
from PIL import Image
from transformers import AutoImageProcessor, AutoModelForDepthEstimation

MODEL = "depth-anything/Depth-Anything-V2-Large-hf"
WIDTH = 640    # frames are labeled at 640 px wide
STEP = 4       # rows between the two depth values of the gradient
HORIZON = 70 / 360  # horizon row as share of frame height, measured on test_obstacles
ALPHA = 0.5    # floor if gradient > ALPHA * what a flat floor gives at that row
BAND = 6       # px either side of the rough border that GrabCut may move
CROP_TOP = 1 / 3  # the phone's training crop drops the top third (LoggerFragment cropRect)


def load_model():
    proc = AutoImageProcessor.from_pretrained(MODEL)
    model = AutoModelForDepthEstimation.from_pretrained(MODEL).to("cuda").eval()
    return proc, model


@torch.no_grad()
def inverse_depth(img, proc, model):
    inputs = proc(images=img, return_tensors="pt").to("cuda")
    d = model(**inputs).predicted_depth[None]
    d = torch.nn.functional.interpolate(d, size=img.size[::-1], mode="bilinear")
    return d[0, 0].cpu().numpy()


def rough_floor(d, horizon=HORIZON):
    """On a flat floor inverse depth is proportional to the rows below the
    horizon, so gradient / depth = STEP / (row - horizon), whatever the scale
    of the frame. Upright surfaces give about 0."""
    d = cv2.GaussianBlur(d, (5, 5), 0)
    g = np.zeros_like(d)
    g[STEP:] = d[STEP:] - d[:-STEP]  # grows downwards on the floor
    v = np.arange(len(d))[:, None]
    vh = horizon * len(d)
    floor_like = np.where(v > vh + 1, STEP / np.maximum(v - vh, 1), np.inf)
    ratio = g / np.maximum(d, 1e-6) / floor_like
    return ratio > ALPHA, ratio


def grabcut(img, rough):
    if not 0.01 < rough.mean() < 0.99:  # GrabCut needs both floor and non-floor
        return rough
    k = np.ones((2 * BAND + 1, 2 * BAND + 1), np.uint8)
    r = rough.astype(np.uint8)
    mask = np.full(rough.shape, cv2.GC_BGD, np.uint8)
    mask[cv2.dilate(r, k) > 0] = cv2.GC_PR_BGD
    mask[rough] = cv2.GC_PR_FGD
    mask[cv2.erode(r, k) > 0] = cv2.GC_FGD
    bgd, fgd = np.zeros((1, 65)), np.zeros((1, 65))
    bgr = cv2.cvtColor(np.array(img), cv2.COLOR_RGB2BGR)
    cv2.grabCut(bgr, mask, None, bgd, fgd, 3, cv2.GC_INIT_WITH_MASK)
    return (mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD)


def boundary(floor):
    """Per column, the row where the floor seen from the car ends."""
    h = len(floor)
    rows = np.zeros(floor.shape[1], int)
    for x in range(floor.shape[1]):
        not_floor = np.flatnonzero(~floor[::-1, x])
        rows[x] = h - not_floor[0] if len(not_floor) else 0
    return rows


def preview(img, d, ratio, floor):
    rgb = np.array(img)
    depth = matplotlib.colormaps["inferno"]((d - d.min()) / (d.max() - d.min()))[..., :3]
    grad = matplotlib.colormaps["viridis"](np.clip(ratio / 1.5, 0, 1))[..., :3]
    over = rgb.copy()
    over[floor] = (0.6 * over[floor] + [0, 100, 0]).astype(np.uint8)
    for x, y in enumerate(boundary(floor)):
        over[max(y - 2, 0):y + 1, x] = [255, 0, 0]
    over[int(len(rgb) * CROP_TOP)] = 255
    top = np.concatenate([rgb, (depth * 255).astype(np.uint8)], 1)
    bottom = np.concatenate([(grad * 255).astype(np.uint8), over], 1)
    return Image.fromarray(np.concatenate([top, bottom], 0))


def frames(paths, every):
    for p in map(Path, paths):
        if p.is_dir():
            yield from sorted(p.rglob("*_preview.jpeg"))[::every]
        else:
            yield p


def main():
    p = argparse.ArgumentParser()
    p.add_argument("paths", nargs="+")
    p.add_argument("--every", type=int, default=20, help="in folders, take every Nth frame")
    p.add_argument("--out_dir", default="floor_preview")
    args = p.parse_args()

    proc, model = load_model()
    out_dir = Path(args.out_dir)
    out_dir.mkdir(exist_ok=True)
    for path in frames(args.paths, args.every):
        img = Image.open(path).convert("RGB")
        img = img.resize((WIDTH, round(img.height * WIDTH / img.width)))
        d = inverse_depth(img, proc, model)
        rough, ratio = rough_floor(d)
        floor = grabcut(img, rough)
        out = out_dir / f"{path.parent.parent.name}_{path.stem}.png"
        preview(img, d, ratio, floor).save(out)
        print(path, "->", out)


if __name__ == "__main__":
    main()
