"""OpenBot Pilot run logs: inference time and fps per model and backend, side by side.

The Pilot app's Logging switch (or the gamepad's x) writes Documents/OpenBot/pilot_<date>.csv:
`#` lines with the phone and the models (each with the engine it really loaded on - a GPU or
NPU pick that fell back to the CPU says so), then a row per inferred frame, autopilot on or off:

    t_ms           camera frame arrival, from the start of the log
    cam_frames     camera frames since the previous row (1 = none dropped while inference was busy)
    crop_ms        camera thread: the frame's crops
    prep_ms        floats / stack packing for the driving model
    predict_ms     input write + run + output read
    run_ms         run + output read (the screen's number)
    floor_ms       the floor U-Net, if loaded
    total_ms       camera frame arrival to the command handed to the vehicle
    thermal        PowerManager thermal status, 0 none .. 6 shutdown (once a second)
    battery_c      battery temperature

plus who drove, the model, the backend, prediction and command, the ADAS state, and the floor
U-Net with the engine it runs on (floor_model, floor_backend; older logs have it only in the header).

    adb pull /sdcard/Documents/OpenBot/ /tmp/openbot && cp /tmp/openbot/pilot_*.csv dataset/pilot_logs/

Usage (from policy/):
    python pilot_log.py                          # every log in dataset/pilot_logs/
    python pilot_log.py dataset/pilot_logs/pilot_20261212_140322.csv --plot
    python pilot_log.py --out summary.csv        # the table as CSV too, e.g. for the report

One table line per log, model and backend, and a second table for the floor U-Net: one line per
log, floor model and floor backend, with its time per frame and how often the obstacle stop started
(obstacle 0 -> 1) and a lane warning started (lane 0 -> +-1). The U-Net can be logged on its own,
without a driving model. The first --skip_s seconds of each stretch are left out
(clocks ramping up after a load or a backend change). Compare backends on the same model, phone on
the stand, about a minute each, and watch thermal: a hot phone throttles and slows every backend.
"""

import argparse
import csv
import glob
import os

import numpy as np

LOG_DIR = os.path.join("dataset", "pilot_logs")
# A row counts for the time to the next one, but no longer than this (a stall, a model reload).
MAX_ROW_MS = 500.0
TIMES = ["predict_ms", "run_ms", "prep_ms", "crop_ms", "floor_ms", "total_ms"]


def read_log(path):
    """The `#` header lines and the rows, numbers as floats (NaN where empty)."""
    header = []
    with open(path, newline="") as f:
        lines = []
        for line in f:
            if line.startswith("#"):
                header.append(line[1:].strip())
            else:
                lines.append(line)
    rows = list(csv.DictReader(lines))
    for r in rows:
        for k, v in r.items():
            if k not in ("source", "direction", "model", "backend", "floor_model", "floor_backend"):
                r[k] = float(v) if v != "" else float("nan")
    return header, rows


def stretches(rows):
    """Runs of consecutive rows with the same model and backend: (model, backend, rows)."""
    out = []
    for r in rows:
        if not r["model"]:
            continue
        key = (r["model"], r["backend"])
        if out and out[-1][:2] == key and r["t_ms"] - out[-1][2][-1]["t_ms"] <= MAX_ROW_MS:
            out[-1][2].append(r)
        else:
            out.append((key[0], key[1], [r]))
    return out


def header_floor(header):
    """(name, engine) of the floor model from the `# floor <name>: <engine>` line, for older logs."""
    for h in header:
        if h.startswith("floor ") and h != "floor none":
            name, _, engine = h[len("floor "):].partition(": ")
            return name, engine
    return "", ""


def floor_stretches(rows, fallback):
    """Runs of consecutive rows with the same floor model and engine: (model, backend, rows)."""
    out = []
    for r in rows:
        if np.isnan(r["floor_ms"]):
            continue
        key = (r.get("floor_model") or fallback[0], r.get("floor_backend") or fallback[1])
        if out and out[-1][:2] == key and r["t_ms"] - out[-1][2][-1]["t_ms"] <= MAX_ROW_MS:
            out[-1][2].append(r)
        else:
            out.append((key[0], key[1], [r]))
    return out


def starts(values):
    """How often a value goes from 0 to non-zero (the first row counts if it is non-zero)."""
    v = np.nan_to_num(np.asarray(values, float)) != 0
    return int(v[0] + np.sum(v[1:] & ~v[:-1])) if len(v) else 0


def duration_ms(rows):
    """Each row lasts until the next, capped; the last one gets the median."""
    dt = np.minimum(np.diff([r["t_ms"] for r in rows]), MAX_ROW_MS)
    return dt.sum() + np.median(dt)


def summarize(name, model, backend, parts):
    """One table line from the stretches (each >= 2 rows) of one log, model and backend."""
    rows = [r for part in parts for r in part]
    span_ms = sum(duration_ms(part) for part in parts)
    cam = sum(r["cam_frames"] for r in rows)
    s = {
        "log": name,
        "model": model,
        "backend": backend,
        "frames": len(rows),
        "seconds": span_ms / 1e3,
        "fps": len(rows) / span_ms * 1e3,
        "cam_fps": cam / span_ms * 1e3,
        "dropped_%": 100 * (1 - len(rows) / cam) if cam else float("nan"),
        "drove_%": 100 * np.mean([r["source"] == "model" for r in rows]),
    }
    for k in ("thermal", "battery_c"):
        v = np.array([r[k] for r in rows])
        s[k.split("_")[0] + "_max"] = np.nanmax(v) if not np.all(np.isnan(v)) else float("nan")
    for k in TIMES:
        v = np.array([r[k] for r in rows])
        v = v[~np.isnan(v)]
        col = k[:-3]
        if len(v):
            s[col + "_med"] = np.median(v)
            s[col + "_p90"] = np.percentile(v, 90)
            s[col + "_p99"] = np.percentile(v, 99)
        else:
            s[col + "_med"] = s[col + "_p90"] = s[col + "_p99"] = float("nan")
    return s


def summarize_floor(name, model, backend, parts):
    """One U-Net table line from the stretches of one log, floor model and engine."""
    rows = [r for part in parts for r in part]
    span_ms = sum(duration_ms(part) for part in parts)
    cam = sum(r["cam_frames"] for r in rows)
    v = np.array([r["floor_ms"] for r in rows])
    return {
        "log": name,
        "floor_model": model,
        "floor_backend": backend,
        "frames": len(rows),
        "seconds": span_ms / 1e3,
        "fps": len(rows) / span_ms * 1e3,
        "dropped_%": 100 * (1 - len(rows) / cam) if cam else float("nan"),
        "floor_med": np.median(v),
        "floor_p90": np.percentile(v, 90),
        "floor_p99": np.percentile(v, 99),
        "obstacle_stops": sum(starts([r["obstacle"] for r in part]) for part in parts),
        "lane_warnings": sum(starts([r["lane"] for r in part]) for part in parts),
        "thermal_max": np.nanmax([r["thermal"] for r in rows]) if rows else float("nan"),
    }


FLOOR_COLUMNS = [
    ("log", "{}"),
    ("floor_model", "{}"),
    ("floor_backend", "{}"),
    ("frames", "{:d}"),
    ("seconds", "{:.0f}"),
    ("fps", "{:.1f}"),
    ("dropped_%", "{:.0f}"),
    ("floor_med", "{:.1f}"),
    ("floor_p90", "{:.1f}"),
    ("floor_p99", "{:.1f}"),
    ("obstacle_stops", "{:d}"),
    ("lane_warnings", "{:d}"),
    ("thermal_max", "{:.0f}"),
]

COLUMNS = [
    ("log", "{}"),
    ("model", "{}"),
    ("backend", "{}"),
    ("frames", "{:d}"),
    ("seconds", "{:.0f}"),
    ("fps", "{:.1f}"),
    ("cam_fps", "{:.1f}"),
    ("dropped_%", "{:.0f}"),
    ("drove_%", "{:.0f}"),
    ("predict_med", "{:.1f}"),
    ("predict_p90", "{:.1f}"),
    ("predict_p99", "{:.1f}"),
    ("run_med", "{:.1f}"),
    ("prep_med", "{:.1f}"),
    ("crop_med", "{:.1f}"),
    ("floor_med", "{:.1f}"),
    ("total_med", "{:.1f}"),
    ("total_p90", "{:.1f}"),
    ("thermal_max", "{:.0f}"),
    ("battery_max", "{:.1f}"),
]


def print_table(summaries, columns=COLUMNS):
    def cell(s, k, fmt):
        v = s[k]
        if isinstance(v, float) and v != v:
            return "-"
        return fmt.format(int(v) if fmt == "{:d}" else v)

    cells = [[k for k, _ in columns]] + [[cell(s, k, fmt) for k, fmt in columns] for s in summaries]
    widths = [max(len(row[i]) for row in cells) for i in range(len(columns))]
    for j, row in enumerate(cells):
        print("  ".join(c.ljust(w) if i < 3 else c.rjust(w) for i, (c, w) in enumerate(zip(row, widths))))
        if j == 0:
            print("  ".join("-" * w for w in widths))


def plot(path, rows):
    import matplotlib

    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    t = np.array([r["t_ms"] for r in rows]) / 1e3
    fig, (ax1, ax2, ax3) = plt.subplots(3, 1, figsize=(12, 8), sharex=True)
    for k in ("predict_ms", "floor_ms", "total_ms"):
        v = np.array([r[k] for r in rows])
        if not np.all(np.isnan(v)):
            ax1.plot(t, v, ".", markersize=2, label=k)
    ax1.set_ylabel("ms")
    ax1.legend(loc="upper right")
    # fps over a 1 s window.
    fps = np.array([np.sum((t > x - 1) & (t <= x)) for x in t])
    ax2.plot(t, fps, label="inferred fps")
    ax2.set_ylabel("fps")
    ax2.legend(loc="upper right")
    ax3.plot(t, [r["battery_c"] for r in rows], color="tab:orange")
    ax3.set_ylabel("battery °C")
    ax3.set_xlabel("s")
    thermal = ax3.twinx()
    thermal.step(t, [r["thermal"] for r in rows], where="post", color="tab:red")
    thermal.set_ylim(-0.2, 6.2)
    thermal.set_ylabel("thermal status (red)")
    # Mark where the model or backend changes.
    last = None
    for r, x in zip(rows, t):
        key = (r["model"], r["backend"])
        if key != last and r["model"]:
            for ax in (ax1, ax2, ax3):
                ax.axvline(x, color="gray", linewidth=0.5)
            ax1.annotate(f"{r['model']}\n{r['backend']}", (x, 1), xycoords=("data", "axes fraction"),
                         fontsize=7, va="top")
        last = key
    fig.tight_layout()
    out = os.path.splitext(path)[0] + ".png"
    fig.savefig(out, dpi=120)
    plt.close(fig)
    print(f"wrote {out}")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("logs", nargs="*", help=f"pilot_*.csv files or folders (default {LOG_DIR})")
    p.add_argument("--skip_s", type=float, default=2.0, help="seconds left out at the start of each stretch")
    p.add_argument("--plot", action="store_true", help="<log>.png: timing, fps and temperature over time")
    p.add_argument("--out", help="also write the table(s) to this CSV (the U-Net's to <name>_floor.csv)")
    p.add_argument("--headers", action="store_true", help="print each log's # lines (phone, models, fallbacks)")
    args = p.parse_args()

    paths = []
    for a in args.logs or [LOG_DIR]:
        paths += sorted(glob.glob(os.path.join(a, "pilot_*.csv"))) if os.path.isdir(a) else [a]
    if not paths:
        raise SystemExit(f"No pilot_*.csv in {args.logs or LOG_DIR}")

    # Stretches of the same log, model and backend (switching back and forth) make one line.
    parts, floor_parts = {}, {}
    for path in paths:
        header, rows = read_log(path)
        name = os.path.splitext(os.path.basename(path))[0]
        if args.headers:
            print(f"{name}:")
            for h in header:
                print(f"  {h}")
        for model, backend, part in stretches(rows):
            part = [r for r in part if r["t_ms"] - part[0]["t_ms"] >= args.skip_s * 1e3]
            if len(part) >= 2:
                parts.setdefault((name, model, backend), []).append(part)
        for model, backend, part in floor_stretches(rows, header_floor(header)):
            part = [r for r in part if r["t_ms"] - part[0]["t_ms"] >= args.skip_s * 1e3]
            if len(part) >= 2:
                floor_parts.setdefault((name, model, backend), []).append(part)
        if args.plot and rows:
            plot(path, rows)
    if not parts and not floor_parts:
        raise SystemExit("No model ran long enough in these logs")

    def write(path, lines):
        with open(path, "w", newline="") as f:
            w = csv.DictWriter(f, fieldnames=list(lines[0].keys()))
            w.writeheader()
            w.writerows(lines)
        print(f"wrote {path}")

    if parts:
        lines = [summarize(*key, ps) for key, ps in parts.items()]
        lines.sort(key=lambda s: (s["model"], s["backend"], s["log"]))
        print_table(lines)
        if args.out:
            write(args.out, lines)
    if floor_parts:
        floor_lines = [summarize_floor(*key, ps) for key, ps in floor_parts.items()]
        floor_lines.sort(key=lambda s: (s["floor_model"], s["floor_backend"], s["log"]))
        print("\nFloor U-Net")
        print_table(floor_lines, FLOOR_COLUMNS)
        if args.out:
            write(os.path.splitext(args.out)[0] + "_floor.csv", floor_lines)


if __name__ == "__main__":
    main()
