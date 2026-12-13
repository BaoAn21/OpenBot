"""Statistics of the dataset used by the final models, for the thesis report.

Counts the labelled frames of dataset/fwdbwd per direction, split, command and session, and
draws a histogram of the steering labels. Read-only: it only writes the histogram image.

The sessions are the ones the final models were trained on (see their data_manifest.txt):
forward 15-33, backward 15, 23, 25, 26, 27, 32, 34-37.

    python dataset_stats.py [--out ../report_and_slide/report/figures/dataset_steering_hist.png]
"""
import argparse
import csv
import glob
import os
import re
from collections import Counter, defaultdict

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "dataset", "fwdbwd")
SESSIONS = {"fwd": list(range(15, 34)), "bwd": [15, 23, 25, 26, 27, 32, 34, 35, 36, 37]}
LIGHT_WORDS = ("morning", "afternoon", "evening", "night")


def labels(split, direction, session):
    """Rows (steering, throttle, cmd) of every recording of one session part."""
    pattern = os.path.join(ROOT, split, direction, f"session_{session}", "*",
                           "sensor_data", "matched_frame_ctrl_cmd_processed.txt")
    for path in sorted(glob.glob(pattern)):
        with open(path) as f:
            for row in csv.DictReader(f):
                # the columns are still called left/right; they hold steering/throttle
                yield int(row["left"]), int(row["right"]), int(row["cmd"])


def note(session):
    path = os.path.join(ROOT, "raw", f"session_{session}", "note.txt")
    return open(path).readline().strip() if os.path.exists(path) else ""


def dates(session):
    names = os.listdir(os.path.join(ROOT, "raw", f"session_{session}"))
    days = sorted({n[:8] for n in names if re.match(r"\d{8}_\d{6}", n)})
    return f"{days[0]}–{days[-1]}" if len(days) > 1 else (days[0] if days else "")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--out", default=os.path.join(os.path.dirname(os.path.abspath(__file__)),
                   "..", "report_and_slide", "report", "figures", "dataset_steering_hist.png"))
    args = p.parse_args()

    frames = Counter()                       # (direction, split) -> frames
    cmds = defaultdict(Counter)              # direction -> cmd -> frames
    steer = defaultdict(list)                # direction -> steering / 255
    per_session = defaultdict(Counter)       # session -> direction -> frames
    for direction, sessions in SESSIONS.items():
        for s in sessions:
            for split in ("train", "test"):
                for st, _th, cmd in labels(split, direction, s):
                    frames[direction, split] += 1
                    cmds[direction][cmd] += 1
                    steer[direction].append(st / 255)
                    per_session[s][direction] += 1

    print("Frames per direction and split")
    for d in SESSIONS:
        print(f"  {d}: train {frames[d, 'train']:,}  test {frames[d, 'test']:,}  "
              f"total {frames[d, 'train'] + frames[d, 'test']:,}")
    total = sum(frames.values())
    print(f"  all: {total:,} frames, {total / 30 / 60:.1f} min at 30 fps")

    print("\nFrames per command")
    for d in SESSIONS:
        n = sum(cmds[d].values())
        print(f"  {d}: " + ", ".join(f"cmd {c}: {cmds[d][c]:,} ({100 * cmds[d][c] / n:.1f} %)"
                                   for c in sorted(cmds[d])))

    print("\nSteering (normalised)")
    for d in SESSIONS:
        v = steer[d]
        straight = sum(abs(x) < 0.1 for x in v) / len(v)
        print(f"  {d}: {100 * straight:.1f} % of frames within 0.1 of straight")

    print("\nPer session (date, note, forward frames, backward frames)")
    take, light = Counter(), Counter()
    for s in sorted(per_session):
        n = note(s)
        print(f"  {s:>2}  {dates(s):<17}  fwd {per_session[s]['fwd']:>6,}  "
              f"bwd {per_session[s]['bwd']:>6,}  {n}")
        if "take" in n.lower():
            take["takeover"] += sum(per_session[s].values())
        for w in LIGHT_WORDS:
            if w in n.lower():
                light[w] += sum(per_session[s].values())
    print(f"\nTakeover sessions: {take['takeover']:,} frames")
    print("Sessions whose note names the lighting: " +
          ", ".join(f"{w} {light[w]:,}" for w in LIGHT_WORDS))

    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    fig, axes = plt.subplots(1, 2, figsize=(9, 3), sharey=False)
    for ax, (d, title) in zip(axes, (("fwd", "Forward"), ("bwd", "Backward"))):
        ax.hist(steer[d], bins=41, range=(-1, 1), color="#2f6db5")
        ax.set(title=title, xlabel="Steering (normalised)", ylabel="Frames")
    fig.tight_layout()
    fig.savefig(args.out, dpi=200)
    print("\nwrote", os.path.relpath(args.out))


if __name__ == "__main__":
    main()
