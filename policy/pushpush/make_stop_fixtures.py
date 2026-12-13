"""Write the fixtures of android_pilot's ObstacleStopTest and LaneDepartureTest from the real labels.

The phone's ObstacleStop is a port of stop_check.py and its LaneDeparture one of lane_check.py. This
saves label masks with the free rows stop_check.free_rows gives them, stop_check.decide over whole
recordings (their free rows with frame times at the recordings' FPS), and masks with tape in the
lane zone with lane_check.tape_in_zone's counts, so the Kotlin tests check the ports against the
Python on the same data. Run it again after changing a constant in stop_check.py or lane_check.py;
the tests fail until then.

    conda activate openbot
    python make_stop_fixtures.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

import lane_check as lc
import stop_check as sc
import train_unet as tu

OUT = Path(__file__).resolve().parents[2] / "android_pilot/app/src/test/resources/obstacle_stop"
FPS = 18      # the Logger's preview rate in test_obstacles (~17.5 measured)
N_MASKS = 16  # spread over the range of free rows
N_LANE_MASKS = 8  # two without tape in the lane zone, the rest spread over how much tape is in it
SEQUENCES = ["20261210_203237", "20261210_204012"]  # tape roll, heater: several stop events each


def main():
    (OUT / "masks").mkdir(parents=True, exist_ok=True)
    recs = sorted(r for r in Path("labels").iterdir() if r.is_dir() and not r.name.startswith("_"))
    masks = sorted(m for r in recs[::tu.VAL_EVERY] for m in r.glob("*_mask.png"))
    y = np.stack([np.array(Image.open(m)) for m in masks])
    free = sc.free_rows(y)
    order = np.argsort(free, kind="stable")
    with open(OUT / "free_rows.csv", "w") as f:
        f.write("file,free_rows\n")
        for i in order[np.linspace(0, len(order) - 1, N_MASKS).astype(int)]:
            name = f"{masks[i].parent.name}_{masks[i].name}"
            Image.fromarray(y[i]).save(OUT / "masks" / name)
            f.write(f"{name},{float(free[i])}\n")
    left, right = lc.tape_in_zone(y)
    tape = np.flatnonzero(left + right > 0)
    tape = tape[np.argsort((left + right)[tape], kind="stable")]
    picks = np.r_[np.flatnonzero(left + right == 0)[:2], tape[np.linspace(0, len(tape) - 1, N_LANE_MASKS - 2).astype(int)]]
    with open(OUT / "lane.csv", "w") as f:
        f.write("file,left,right\n")
        for i in picks:
            name = f"{masks[i].parent.name}_{masks[i].name}"
            Image.fromarray(y[i]).save(OUT / "masks" / name)
            f.write(f"{name},{int(left[i])},{int(right[i])}\n")
    for rec in SEQUENCES:
        _, y = sc.load_in_order(Path("labels") / rec)
        free = sc.free_rows(y)
        with open(OUT / f"decide_{rec}.csv", "w") as f:
            f.write("t_ms,free_rows,stop\n")
            for i, (v, s) in enumerate(zip(free, sc.decide(free))):
                f.write(f"{int(i * 1000 / FPS)},{float(v)},{int(s)}\n")
    params = {"CORRIDOR": sc.CORRIDOR, "PERCENTILE": sc.PERCENTILE, "STOP_ROWS": sc.STOP_ROWS,
              "MIN_ROWS": sc.MIN_ROWS, "CONFIRM": sc.CONFIRM, "RELEASE": sc.RELEASE, "FPS": FPS,
              "SEQUENCES": ",".join(SEQUENCES), "ZONE_ROWS": lc.ZONE_ROWS, "ZONE_WIDTH": lc.ZONE_WIDTH,
              "MIN_TAPE_PX": lc.MIN_TAPE_PX, "HOLD_S": lc.HOLD_S}
    (OUT / "params.txt").write_text("".join(f"{k}={v}\n" for k, v in params.items()))
    print("wrote", OUT)


if __name__ == "__main__":
    main()
