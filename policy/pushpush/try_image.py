"""Run the floor/tape U-Net on single images and show what it sees.

Takes any photo or folder of photos. A full camera frame is cropped and scaled
like the phone's input (top third dropped, 256x96); a 256x96 crop is used as is.
Saves image | prediction side by side (green floor, blue tape, red other, white
lines = the stop corridor) and prints the free floor ahead and the stop decision.

    conda activate openbot
    python try_image.py models/unet photo.jpg [more images or folders] [--out_dir tried]
"""
import argparse
from pathlib import Path

import numpy as np
import tensorflow as tf
from PIL import Image

import stop_check as sc
import train_unet as tu

CROP_TOP = 1 / 3  # the phone's training crop drops the top third (as in floor_mask_preview)


def to_input(img):
    if img.size != (tu.W, tu.H):
        img = img.crop((0, round(img.height * CROP_TOP), img.width, img.height))
        img = img.resize((tu.W, tu.H), Image.BOX)
    return np.array(img)


def images(paths):
    for p in map(Path, paths):
        if p.is_dir():
            yield from sorted(f for f in p.rglob("*") if f.suffix.lower() in (".jpg", ".jpeg", ".png"))
        else:
            yield p


def main():
    p = argparse.ArgumentParser()
    p.add_argument("model_dir")
    p.add_argument("images", nargs="+")
    p.add_argument("--out_dir", default="tried")
    args = p.parse_args()

    model = tf.keras.models.load_model(Path(args.model_dir) / "best.h5")
    out_dir = Path(args.out_dir)
    out_dir.mkdir(exist_ok=True)
    c0 = round(tu.W * (1 - sc.CORRIDOR) / 2)
    for path in images(args.images):
        x = to_input(Image.open(path).convert("RGB"))
        pred = model.predict(x[None] / 255, verbose=0)[0].argmax(-1)
        free = sc.free_rows(pred[None])[0]
        over = (0.5 * x + 0.5 * tu.COLOURS[pred]).astype(np.uint8)
        over[:, [c0, tu.W - c0]] = 255
        both = Image.fromarray(np.concatenate([x, over], 1))
        both.resize((4 * tu.W, 2 * tu.H), Image.NEAREST).save(out_dir / f"{path.stem}.png")
        print(f"{path.name}: free rows ahead {free:.0f} of {tu.H} -> {'STOP' if free < sc.STOP_ROWS else 'go'}")


if __name__ == "__main__":
    main()
