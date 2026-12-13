"""Lane departure warning on recordings, the simple way: warn when tape lies right in front of the car.

The zone is the bottom ZONE_ROWS rows of the U-Net's mask in the middle ZONE_WIDTH of its columns.
With at least MIN_TAPE_PX tape pixels in it a lane line is under the car: warn, on the side of the
zone with more of them, unless the indicator is on (a branch, or reversing). A warning holds HOLD_S.
Per recording a plot (tape in the zone, the indicator, the warnings) and the frames where warnings
start. android_pilot's LaneDeparture is a port of this (checked by make_stop_fixtures.py's fixtures).

    conda activate openbot
    python lane_check.py models/unet_fwdbwd <recording folders> [--out_dir lane_check]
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
from try_image import to_input

TAPE = 2
ZONE_ROWS = 16      # the zone: the bottom rows of the mask, right in front of the car...
ZONE_WIDTH = 0.25   # ...and the middle share of its columns
MIN_TAPE_PX = 30    # this much tape in the zone = a lane line under the car
HOLD_S = 0.5        # a warning stays on at least this long
MAX_EVENT_FRAMES = 8


def zone_cols():
    c0 = round(tu.W * (1 - ZONE_WIDTH) / 2)
    return c0, tu.W - c0


def tape_in_zone(masks):
    """Tape pixels in the zone's left and right half, per frame."""
    c0, c1 = zone_cols()
    z = masks[:, -ZONE_ROWS:] == TAPE
    return z[:, :, c0:tu.W // 2].sum((1, 2)), z[:, :, tu.W // 2:c1].sum((1, 2))


def warnings(t, left, right, indicator):
    """Per frame the warned side: -1 left, 1 right, 0 none."""
    raw = np.where((left + right >= MIN_TAPE_PX) & (indicator == 0), np.where(left >= right, -1, 1), 0)
    out = np.zeros(len(t), int)
    last_t, last_side = -np.inf, 0
    for i in range(len(t)):
        if raw[i]:
            last_t, last_side = t[i], raw[i]
        out[i] = last_side if t[i] - last_t < HOLD_S else 0
    return out


def load(rec):
    """The recording's frames as model input, their times (s from the start) and the indicator then."""
    stamps = {}
    for line in (rec / "sensor_data/rgbFrames.txt").read_text().splitlines()[1:]:
        t, f = line.split(",")
        stamps[int(f)] = int(t)
    files = sorted((rec / "images").glob("*_preview.jpeg")) or sorted((rec / "images").glob("*_crop.jpeg"))
    files = sorted((f for f in files if int(f.stem.split("_")[0]) in stamps), key=lambda f: int(f.stem.split("_")[0]))
    t_ns = np.array([stamps[int(f.stem.split("_")[0])] for f in files])
    ind = np.loadtxt(rec / "sensor_data/indicatorLog.txt", delimiter=",", skiprows=1, ndmin=2)
    if len(ind):
        k = np.searchsorted(ind[:, 0], t_ns, side="right") - 1
        indicator = np.where(k >= 0, ind[np.maximum(k, 0), 1], 0).astype(int)
    else:
        indicator = np.zeros(len(files), int)
    x = np.stack([to_input(Image.open(f).convert("RGB")) for f in files])
    return x, (t_ns - t_ns[0]) / 1e9, indicator


def event_frame(x, mask):
    """Camera crop | mask with the zone outlined in cyan."""
    over = tu.COLOURS[mask].copy()
    c0, c1 = zone_cols()
    top = tu.H - ZONE_ROWS
    over[top, c0:c1] = over[top:, c0] = over[top:, c1 - 1] = (0, 230, 255)
    return np.concatenate([x, over], 1)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("model_dir")
    p.add_argument("recordings", nargs="+")
    p.add_argument("--out_dir", default="lane_check")
    args = p.parse_args()

    model = tf.keras.models.load_model(Path(args.model_dir) / "best.h5")
    out = Path(args.out_dir)
    out.mkdir(exist_ok=True)
    total_s = total_warnings = 0
    for rec in map(Path, args.recordings):
        x, t, indicator = load(rec)
        masks = model.predict(x / 255, batch_size=64, verbose=0).argmax(-1)
        left, right = tape_in_zone(masks)
        warn = warnings(t, left, right, indicator)
        starts = np.flatnonzero((warn != 0) & (np.r_[0, warn[:-1]] != warn))

        fig, ax = plt.subplots(2, 1, figsize=(11, 5), sharex=True)
        ax[0].plot(t, left, label="tape in zone, left half")
        ax[0].plot(t, right, label="tape in zone, right half")
        ax[0].axhline(MIN_TAPE_PX, color="r", ls="--", label="warn (sum)")
        ax[0].set(ylabel="tape pixels", title=rec.name)
        ax[0].legend(loc="upper right")
        ax[1].step(t, indicator, where="post", color="k", label="indicator")
        ax[1].fill_between(t, -1, 2, where=warn == -1, color="tab:blue", alpha=0.3, step="post", label="warn left")
        ax[1].fill_between(t, -1, 2, where=warn == 1, color="tab:orange", alpha=0.3, step="post", label="warn right")
        ax[1].set(xlabel="time (s)", ylabel="indicator", ylim=(-1.2, 2.2))
        ax[1].legend(loc="upper right")
        fig.tight_layout()
        fig.savefig(out / f"{rec.name}.png")
        plt.close(fig)
        if len(starts):
            rows = [event_frame(x[i], masks[i]) for i in starts[:MAX_EVENT_FRAMES]]
            Image.fromarray(np.concatenate(rows, 0)).save(out / f"{rec.name}_events.png")

        dt = np.diff(t, append=t[-1])
        sides = "".join("L" if warn[i] < 0 else "R" for i in starts)
        print(f"{rec.name}: {t[-1]:.0f} s, warnings {len(starts)} {sides}, warned {dt[warn != 0].sum():.1f} s")
        total_s += t[-1]
        total_warnings += len(starts)
    print(f"total: {total_warnings} warnings in {total_s / 60:.1f} min ({total_warnings / max(total_s / 60, 1e-9):.1f} per min)")


if __name__ == "__main__":
    main()
