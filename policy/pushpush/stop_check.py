"""Check the stop rule on recordings: free floor ahead, from the labels and the U-Net.

Per frame: in the corridor (the middle columns the car drives through), count how
many rows of drivable floor (floor or tape) lie in front of the car before
something else starts; the corridor's value is a low percentile over its columns,
so one noisy column can't decide. Plotted over time per recording, label vs model,
with the stop threshold. Rows, not cm, until the camera is calibrated.

    conda activate openbot
    python stop_check.py models/unet [recordings ...]   (default: the val recordings)
"""
import argparse
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import tensorflow as tf
from PIL import Image

import train_unet as tu

CORRIDOR = 0.4    # middle share of the columns the car drives through
PERCENTILE = 10   # of the corridor's columns, so a single noisy column is ignored
STOP_ROWS = 30    # stop if fewer free rows than this (first guess, of 96)
MIN_ROWS = 6      # an obstacle stands up: it must block this many rows in a column; flat specks don't
CONFIRM = 3       # frames in a row below STOP_ROWS before stopping (~0.17 s at the logger's ~18 fps)
RELEASE = 9       # frames in a row above it before driving on again (~0.5 s)


def load_in_order(rec):
    masks = sorted(rec.glob("*_mask.png"), key=lambda f: int(f.stem.split("_")[0]))
    x = np.stack([np.array(Image.open(str(m).replace("_mask.png", "_img.jpeg"))) for m in masks])
    y = np.stack([np.array(Image.open(m)) for m in masks])
    return x, y


def free_rows(masks):
    w = masks.shape[2]
    c0 = round(w * (1 - CORRIDOR) / 2)
    blocked = masks[:, ::-1, c0:w - c0] == 0  # bottom row first; floor and tape are drivable
    c = np.concatenate([np.zeros_like(blocked[:, :1], int), blocked.cumsum(1)], 1)
    tall = c[:, MIN_ROWS:] - c[:, :-MIN_ROWS] == MIN_ROWS  # a blocked run starts at this row
    free = np.where(tall.any(1), tall.argmax(1), tu.H)
    return np.percentile(free, PERCENTILE, axis=1)


def decide(free):
    """Stop after CONFIRM frames in a row below STOP_ROWS, drive on after RELEASE above."""
    stop, below, above, out = False, 0, 0, []
    for f in free:
        below, above = (below + 1, 0) if f < STOP_ROWS else (0, above + 1)
        if not stop and below >= CONFIRM:
            stop = True
        elif stop and above >= RELEASE:
            stop = False
        out.append(stop)
    return np.array(out)


def starts(stop):
    return np.flatnonzero(stop & ~np.r_[False, stop[:-1]]).tolist()


def main():
    p = argparse.ArgumentParser()
    p.add_argument("model_dir")
    p.add_argument("recordings", nargs="*")
    p.add_argument("--labels", default="labels")
    args = p.parse_args()

    recs = [Path(r) for r in args.recordings]
    if not recs:
        all_recs = sorted(r for r in Path(args.labels).iterdir() if r.is_dir() and not r.name.startswith("_"))
        recs = all_recs[::tu.VAL_EVERY]
    model = tf.keras.models.load_model(Path(args.model_dir) / "best.h5")
    out = Path(args.model_dir) / "stop_check"
    out.mkdir(exist_ok=True)
    for rec in recs:
        x, y = load_in_order(rec)
        pred = model.predict(x / 255, batch_size=64, verbose=0).argmax(-1)
        lab, mod = free_rows(y), free_rows(pred)
        lab_stop, mod_stop = decide(lab), decide(mod)
        missed = (lab_stop & ~mod_stop).sum()
        false = (~lab_stop & mod_stop).sum()
        fig, ax = plt.subplots(figsize=(10, 3))
        ax.plot(lab, label="label")
        ax.plot(mod, label="model")
        ax.axhline(STOP_ROWS, color="r", ls="--", label="stop threshold")
        ax.fill_between(np.arange(len(mod)), 0, tu.H, where=mod_stop, color="r", alpha=0.15,
                        label="model stops")
        ax.set(title=rec.name, xlabel="frame", ylabel="free rows ahead", ylim=(0, tu.H))
        ax.legend(loc="upper right")
        fig.tight_layout()
        fig.savefig(out / f"{rec.name}.png")
        plt.close(fig)
        print(f"{rec.name}: {len(x)} frames, missed stops {missed}, false stops {false}, "
              f"stop events label {starts(lab_stop)} model {starts(mod_stop)}")


if __name__ == "__main__":
    main()
