"""Turn recordings into training pairs for the floor/tape network.

For every frame: the floor mask of floor_mask_preview (Depth Anything V2 +
horizon rule + GrabCut), and tape = blue pixels on the floor. Both are cropped
and scaled like the phone's training input (LoggerFragment: top third dropped,
256x96) and saved as
    <out_dir>/<recording>/<frame>_img.jpeg   camera crop
    <out_dir>/<recording>/<frame>_mask.png   0 other, 1 floor, 2 tape
plus every 50th frame as a colour overlay in <out_dir>/_check/ to look at.
Recordings that only have the phone's crop (fwdbwd) are labeled from that.
Frames already labeled are skipped, so a stopped run can be continued.

    python make_labels.py test_obstacles/*/ [--every 2] [--out_dir labels]
"""
import argparse
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

import floor_mask_preview as fm

CROP_SIZE = (256, 96)
TAPE_LO, TAPE_HI = (100, 80, 30), (130, 255, 255)  # OpenCV HSV, measured on the blue tape
OTHER, FLOOR, TAPE = 0, 1, 2
COLOURS = np.array([[255, 0, 0], [0, 160, 0], [0, 0, 255]], np.uint8)  # other, floor, tape
CHECK_EVERY = 50
CROP_HORIZON = (fm.HORIZON - fm.CROP_TOP) / (1 - fm.CROP_TOP)  # in a crop the horizon lies above the top edge


def label(img, proc, model, horizon=fm.HORIZON):
    floor = fm.grabcut(img, fm.rough_floor(fm.inverse_depth(img, proc, model), horizon)[0])
    hsv = cv2.cvtColor(np.array(img), cv2.COLOR_RGB2HSV)
    blue = cv2.inRange(hsv, TAPE_LO, TAPE_HI) > 0
    mask = np.full(floor.shape, OTHER, np.uint8)
    mask[floor] = FLOOR
    mask[floor & blue] = TAPE  # tape lies on the floor; blue boxes and the tape roll don't
    return mask


def to_crop(a, interp):
    return cv2.resize(a[round(len(a) * fm.CROP_TOP):], CROP_SIZE, interpolation=interp)


def frame_num(f):
    return int(f.stem.split("_")[0])


def frames_of(rec):
    """Full preview frames; recordings with only the phone's crop (fwdbwd) give those."""
    previews = sorted((rec / "images").glob("*_preview.jpeg"), key=frame_num)
    return previews or sorted((rec / "images").glob("*_crop.jpeg"), key=frame_num)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("recordings", nargs="+", help="recording folders (with images/)")
    p.add_argument("--every", type=int, default=1, help="take every Nth frame")
    p.add_argument("--out_dir", default="labels")
    args = p.parse_args()

    proc, model = fm.load_model()
    out_dir = Path(args.out_dir)
    (out_dir / "_check").mkdir(parents=True, exist_ok=True)
    frames = [f for r in map(Path, args.recordings) if r.is_dir() for f in frames_of(r)[::args.every]]
    for i, f in enumerate(frames):
        rec, num = f.parent.parent.name, frame_num(f)
        dst = out_dir / rec
        if (dst / f"{num}_mask.png").exists():
            continue
        dst.mkdir(exist_ok=True)
        if f.name.endswith("_crop.jpeg"):
            crop = np.array(Image.open(f).convert("RGB"))
            img = Image.fromarray(crop).resize((fm.WIDTH, fm.WIDTH * CROP_SIZE[1] // CROP_SIZE[0]), Image.BICUBIC)
            mask = cv2.resize(label(img, proc, model, CROP_HORIZON), CROP_SIZE, interpolation=cv2.INTER_NEAREST)
        else:
            full = Image.open(f).convert("RGB")
            img = full.resize((fm.WIDTH, round(full.height * fm.WIDTH / full.width)))
            mask = to_crop(label(img, proc, model), cv2.INTER_NEAREST)
            crop = to_crop(np.array(full), cv2.INTER_AREA)
        Image.fromarray(crop).save(dst / f"{num}_img.jpeg", quality=95)
        Image.fromarray(mask).save(dst / f"{num}_mask.png")
        if i % CHECK_EVERY == 0:
            over = (0.5 * crop + 0.5 * COLOURS[mask]).astype(np.uint8)
            check = Image.fromarray(np.concatenate([crop, over], 0))
            check.resize((512, 384), Image.NEAREST).save(out_dir / "_check" / f"{rec}_{num}.png")
        print(f"{i + 1}/{len(frames)} {rec}/{num}")


if __name__ == "__main__":
    main()
