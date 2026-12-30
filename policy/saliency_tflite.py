"""Where a driving model looks: saliency maps from the .tflite file the phone runs.

Replays an Autopilot Session run (dataset/fwdbwd/autopilot_runs/<run>/) through a .tflite
model on the PC, with LiteRT's interpreter (tf.lite.Interpreter), frame by frame, and draws
over each camera frame what the steering depended on:

  occlusion  a grey patch (the frame's mean colour) slides over the image, and every spot
             gets how far the steering moved with it covered (in /255 units, one colour scale
             for the whole run). Needs nothing from the model's insides, so it works the same
             for PilotNet, cil and the rnn (the patch covers the spot in every frame of the
             rnn's stack).
  vbp        VisualBackProp (Bojarski et al. 2017, paper/ExplainHowDLNetWorkSteering-NVidia.pdf):
             each conv layer's ReLU output averaged over its channels, the deepest one scaled
             up to the one before and multiplied with it, down to the input. Bilinear resizing
             stands in for the paper's deconvolution. Normalised per frame; for the rnn, its
             newest frame.

The inputs are built the way the phone built them: the saved crop (images/<frame>_crop.jpeg,
the model's input) / 255; cmd 2 for a backward row, else the indicator then; for a _seq model
the stack of the frames nearest offset x 33.17 ms back (AutopilotSessionFragment). The run only
saved the frames it inferred on, while the phone's stack came from every camera frame, so the
rnn's stack here is close, not exact; the printed difference to the phone's logged prediction
shows how close. Memory models (mem_input) aren't supported.

Each frame becomes <out>/<NNNNN>.png: the heatmap(s), the model's steering here, the phone's
logged prediction and the command that was sent, and who drove (model / HUMAN). --video
joins them into <out>.mp4 (ffmpeg) at the run's frame rate and deletes the PNGs
(a long run's are ~800 MB) unless --keep_frames.

Usage (from policy/, conda env):
    python saliency_tflite.py autopilot_20261207_214436            # model from the run's log
    python saliency_tflite.py autopilot_20261207_214436 --model models/fwd_cil_final.tflite
    python saliency_tflite.py <run> [<run> ...] --method vbp --video
    python saliency_tflite.py <run> --start 0 --end 2100 --video     # part of a long run
Default output: <run>/saliency_<model>_<method>/.
"""

import argparse
import bisect
import os
import re
import shutil
import subprocess

os.environ.setdefault("TF_CPP_MIN_LOG_LEVEL", "3")

import matplotlib  # noqa: E402

matplotlib.use("Agg")
import numpy as np  # noqa: E402
import tensorflow as tf  # noqa: E402
from matplotlib import colormaps  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

from autopilot_log import find_runs, read_log  # noqa: E402
from split_direction import ROOT, read_lines  # noqa: E402

POLICY_DIR = os.path.dirname(os.path.abspath(__file__))
MODELS_DIR = os.path.join(POLICY_DIR, "models")
# AutopilotSeqFragment.DATASET_FRAME_PERIOD_MS: a _seq offset of 1 is one recorded frame.
FRAME_PERIOD_MS = 33.17
# Occlusion patch and step, in model input pixels (the input is 256 x 96).
PATCH = 24
STRIDE = 8
# Drawing: the frame scaled up this much, heat over it at most this opaque.
SCALE = 3
ALPHA = 0.6
BACKWARD_CMD = 2.0


def input_name(name):
    """serving_default_img_input:0 -> img_input."""
    return name.replace("serving_default_", "").split(":")[0]


class Model:
    """A .tflite file and how to feed it, as the phone does."""

    def __init__(self, path, preserve=False, threads=4):
        self.path = path
        self.name = os.path.basename(path)[: -len(".tflite")]
        self.it = tf.lite.Interpreter(
            model_path=path, num_threads=threads, experimental_preserve_all_tensors=preserve
        )
        self.it.allocate_tensors()
        self.index = {input_name(d["name"]): d["index"] for d in self.it.get_input_details()}
        if "mem_input" in self.index:
            raise SystemExit(f"{path}: memory models (mem_input) aren't supported")
        shape = next(d["shape"] for d in self.it.get_input_details() if input_name(d["name"]) == "img_input")
        self.height, self.width, depth = shape[1], shape[2], shape[3]
        self.seq_len = depth // 3
        seq = re.search(r"_seq(\d+(?:-\d+)*)", self.name)
        offsets = [int(o) for o in seq[1].split("-")] if seq else [0]
        if len(offsets) != self.seq_len:
            raise SystemExit(f"{path}: {self.seq_len} frames in, offsets {offsets} in the name")
        # Newest first, as the phone's agesMs.
        self.ages_ms = [o * FRAME_PERIOD_MS for o in offsets]
        self.output = self.it.get_output_details()[0]["index"]
        # The ReLU outputs of the conv layers (TFLite fuses the ReLU into CONV_2D), input side first.
        self.convs = [
            o["outputs"][0]
            for o in self.it._get_ops_details()
            if o["op_name"] in ("CONV_2D", "DEPTHWISE_CONV_2D")
        ]

    def run(self, img, cmd):
        """(steering, throttle) in [-1, 1] for img (h, w, 3 * seq_len), oldest frame first."""
        self.it.set_tensor(self.index["img_input"], img[None].astype(np.float32))
        if "cmd_input" in self.index:
            self.it.set_tensor(self.index["cmd_input"], np.array([[cmd]], np.float32))
        self.it.invoke()
        return self.it.get_tensor(self.output)[0].copy()


def occlusion(model, img, cmd):
    """|steering change| per input pixel, averaged over the patches that cover it."""
    base = model.run(img, cmd)[0]
    h, w = img.shape[:2]
    fill = img.reshape(h, w, -1, 3).mean(axis=(0, 1))  # each stacked frame's mean colour
    fill = fill.reshape(-1)
    heat = np.zeros((h, w), np.float32)
    count = np.zeros((h, w), np.float32)
    ys = list(range(0, h - PATCH + 1, STRIDE))
    xs = list(range(0, w - PATCH + 1, STRIDE))
    if ys[-1] != h - PATCH:
        ys.append(h - PATCH)
    if xs[-1] != w - PATCH:
        xs.append(w - PATCH)
    covered = img.copy()
    for y in ys:
        for x in xs:
            covered[y : y + PATCH, x : x + PATCH] = fill
            change = abs(model.run(covered, cmd)[0] - base)
            covered[y : y + PATCH, x : x + PATCH] = img[y : y + PATCH, x : x + PATCH]
            heat[y : y + PATCH, x : x + PATCH] += change
            count[y : y + PATCH, x : x + PATCH] += 1
    return heat / np.maximum(count, 1), base


def visual_backprop(model, img, cmd):
    """VisualBackProp mask in [0, 1] over the newest frame."""
    out = model.run(img, cmd)
    maps = []
    for idx in model.convs:
        a = model.it.get_tensor(idx)  # (n, h, w, c); n = seq_len for the rnn, oldest first
        maps.append(a[-1].mean(axis=-1)[..., None])
    mask = maps[-1]
    for m in reversed(maps[:-1]):
        mask = tf.image.resize(mask, m.shape[:2]).numpy() * m
    mask = tf.image.resize(mask, img.shape[:2]).numpy()[..., 0]
    lo, hi = mask.min(), mask.max()
    return (mask - lo) / (hi - lo) if hi > lo else np.zeros_like(mask), out


def load_crop(run, frame):
    path = os.path.join(run, "images", f"{frame}_crop.jpeg")
    if not os.path.isfile(path):
        return None
    return np.asarray(Image.open(path).convert("RGB"), np.float32) / 255.0


def forward_cmd(indicators, ts):
    """A forward row's cmd: the indicator last set at or before ts. The log's first line is
    the indicator when logging started, written after the first frames, so it holds for
    those too (0 if there is no log). A row is logged after its inference, so one just past a
    switch to reverse can still be forward; the reverse (2) is skipped back over for those."""
    if not indicators[0]:
        return 0.0
    i = max(bisect.bisect_right(indicators[0], ts) - 1, 0)
    while i >= 0 and indicators[1][i] == BACKWARD_CMD:
        i -= 1
    return indicators[1][i] if i >= 0 else 0.0


def read_indicators(run):
    times, values = [], []
    path = os.path.join(run, "sensor_data", "indicatorLog.txt")
    if not os.path.isfile(path):
        return times, values
    for line in read_lines(path)[1]:
        parts = line.split(",")
        if len(parts) >= 2:
            times.append(int(parts[0]))
            values.append(float(parts[1]))
    return times, values


def stack_for(model, frames, i):
    """The model's input for row i: the frames nearest each age back, oldest first.
    frames: list of (ts_ns, image or None) in time order."""
    now = frames[i][0]
    times = [t for t, _ in frames[: i + 1]]
    picks = []
    for age in model.ages_ms:
        target = now - age * 1e6
        j = bisect.bisect_left(times, target)
        if j > 0 and (j == len(times) or target - times[j - 1] <= times[j] - target):
            j -= 1
        picks.append(frames[min(j, i)][1])
    if any(p is None for p in picks):
        return None
    return np.concatenate(picks[::-1], axis=-1)


def heat_rgb(heat):
    """heat in [0, 1] -> (h, w, 3) uint8 jet colours and (h, w) opacity."""
    rgb = (colormaps["jet"](np.clip(heat, 0, 1))[..., :3] * 255).astype(np.uint8)
    return rgb, np.clip(heat, 0, 1) * ALPHA


def overlay(img, heat):
    frame = (img[..., -3:] * 255).astype(np.uint8)  # the newest frame
    rgb, alpha = heat_rgb(heat)
    mixed = frame * (1 - alpha[..., None]) + rgb * alpha[..., None]
    out = Image.fromarray(mixed.astype(np.uint8))
    return out.resize((out.width * SCALE, out.height * SCALE), Image.BILINEAR)


def font(size):
    for f in ("DejaVuSans.ttf", "/usr/share/fonts/TTF/DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default()


FONT = font(18)
SMALL = font(14)


def gauge(draw, x0, y0, width, values):
    """A steering gauge from -255 (left) to 255 (right); values: (value, colour, label).
    The first value's marker sits above the bar, the others below it, so equal values
    don't hide each other."""
    mid = x0 + width // 2
    bar = y0 + 12
    draw.rectangle([x0, bar, x0 + width, bar + 4], fill=(90, 90, 90))
    draw.line([mid, bar - 8, mid, bar + 12], fill=(200, 200, 200), width=1)
    draw.text((x0, y0 + 32), "left", font=SMALL, fill=(170, 170, 170))
    draw.text((x0 + width - 30, y0 + 32), "right", font=SMALL, fill=(170, 170, 170))
    lx = mid - 150
    for n, (value, colour, label) in enumerate(values):
        if value is None:
            continue
        x = mid + int(np.clip(value / 255.0, -1, 1) * width / 2)
        if n == 0:
            draw.polygon([(x - 8, bar - 12), (x + 8, bar - 12), (x, bar + 2)], fill=colour)
        else:
            draw.polygon([(x - 6, bar + 18), (x + 6, bar + 18), (x, bar + 4)], fill=colour)
        draw.text((lx, y0 + 32), f"{label} {value:+.0f}", font=SMALL, fill=colour)
        lx += 110


def render(panels, row, pc_steer, model_name, method_names):
    width = panels[0].width
    header, footer = 34, 80
    canvas = Image.new("RGB", (width, header + sum(p.height for p in panels) + footer), (18, 18, 18))
    draw = ImageDraw.Draw(canvas)
    who = "HUMAN" if row.source == "human" else row.source
    colour = (255, 90, 90) if row.source == "human" else (220, 220, 220)
    draw.text((10, 7), f"{model_name}   {row.direction}", font=FONT, fill=(220, 220, 220))
    draw.text((width - 160, 7), f"driving: {who}", font=FONT, fill=colour)
    y = header
    for panel, name in zip(panels, method_names):
        canvas.paste(panel, (0, y))
        draw.text((8, y + 6), name, font=SMALL, fill=(255, 255, 255))
        y += panel.height
    gauge(
        draw,
        40,
        y + 8,
        width - 80,
        [
            (pc_steer * 255, (255, 255, 255), "model"),
            (row.pred_s, (255, 210, 60), "phone"),
            (row.s, (90, 200, 255), "sent"),
        ],
    )
    return canvas


def model_path(name):
    name = name.split(" [")[0]  # "<model> [fixed throttle]"
    path = os.path.join(MODELS_DIR, name + ".tflite")
    if not os.path.isfile(path):
        raise SystemExit(f"the run's model {name} isn't in {MODELS_DIR}; pass --model")
    return path


def process(run, args):
    rows = sorted(read_log(run), key=lambda r: r.ts)
    if args.model:
        wanted = {None: args.model}
    else:
        names = sorted({r.model for r in rows if r.model and r.source in ("model", "human")})
        if not names:
            raise SystemExit(f"{run}: no model in the log; pass --model")
        wanted = {n.split(" [")[0]: model_path(n) for n in names}
    methods = ["occlusion", "vbp"] if args.method == "both" else [args.method]
    models = {}
    for key, path in wanted.items():
        models[key] = {
            "occlusion": Model(path, threads=args.threads) if "occlusion" in methods else None,
            "vbp": Model(path, preserve=True, threads=args.threads) if "vbp" in methods else None,
        }

    frames = [(r.ts, load_crop(run, r.frame)) for r in rows]
    indicators = read_indicators(run)

    # First pass: compute, so occlusion gets one colour scale for the whole run.
    results = []
    for i, row in enumerate(rows):
        if i < args.start or (args.end is not None and i >= args.end):
            continue
        if i % args.every or frames[i][1] is None:
            continue
        key = None if args.model else (row.model or "").split(" [")[0]
        if key not in models:
            continue
        pair = models[key]
        model = pair["occlusion"] or pair["vbp"]
        img = stack_for(model, frames, i)
        if img is None:
            continue
        cmd = BACKWARD_CMD if row.direction == "bwd" else forward_cmd(indicators, row.ts)
        heats, out = {}, None
        if pair["occlusion"]:
            heats["occlusion"], steer = occlusion(pair["occlusion"], img, cmd)
            out = steer
        if pair["vbp"]:
            heats["vbp"], o = visual_backprop(pair["vbp"], img, cmd)
            out = o[0] if out is None else out
        results.append((row, img, heats, float(out), model.name))

    if not results:
        print(f"{run}: no frames to draw")
        return
    tag = (os.path.basename(args.model)[: -len(".tflite")] if args.model else
           "+".join(sorted(k for k in models)))
    out_dir = args.out or os.path.join(run, f"saliency_{tag}_{args.method}")
    if os.path.isdir(out_dir):
        shutil.rmtree(out_dir)
    os.makedirs(out_dir)

    scale = 1.0
    if "occlusion" in methods:
        allheat = np.concatenate([r[2]["occlusion"].ravel() for r in results])
        scale = max(np.percentile(allheat, 99.5), 1e-6)

    diffs = []
    for n, (row, img, heats, steer, name) in enumerate(results):
        panels, labels = [], []
        for m in methods:
            h = heats[m] / scale if m == "occlusion" else heats[m]
            panels.append(overlay(img, h))
            labels.append(
                f"occlusion: steering change, red = {scale * 255:.0f}/255 or more"
                if m == "occlusion"
                else "VisualBackProp"
            )
        render(panels, row, steer, name, labels).save(os.path.join(out_dir, f"{n:05d}.png"))
        if row.pred_s is not None:
            diffs.append(abs(np.clip(steer, -1, 1) * 255 - row.pred_s))  # the phone clamps

    span_s = (results[-1][0].ts - results[0][0].ts) / 1e9
    fps = (len(results) - 1) / span_s if span_s > 0 else 10
    print(
        f"{os.path.basename(run)}: {len(results)} frames -> {out_dir}\n"
        f"  steering here vs the phone's logged prediction: mean {np.mean(diffs):.1f}, "
        f"99% under {np.percentile(diffs, 99):.1f}, max {np.max(diffs):.1f} (of 255)"
    )
    if args.video:
        video = out_dir.rstrip("/") + ".mp4"
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-framerate", f"{fps:.2f}",
             "-i", os.path.join(out_dir, "%05d.png"),
             "-vf", "pad=ceil(iw/2)*2:ceil(ih/2)*2", "-c:v", "libx264", "-pix_fmt", "yuv420p",
             video],
            check=True,
        )
        print(f"  video {video} ({fps:.1f} fps)")
        if not args.keep_frames:
            shutil.rmtree(out_dir)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("runs", nargs="+", help="run folders, or names in autopilot_runs/")
    parser.add_argument("--model", help=".tflite to use for every row (default: the run's own)")
    parser.add_argument("--method", choices=["occlusion", "vbp", "both"], default="both")
    parser.add_argument("--every", type=int, default=1, help="draw every Nth frame")
    parser.add_argument("--start", type=int, default=0, help="first log row to draw")
    parser.add_argument("--end", type=int, help="log row to stop before (default: the end)")
    parser.add_argument("--out", help="output folder (one run only)")
    parser.add_argument("--video", action="store_true", help="write <out>.mp4 (and drop the PNGs)")
    parser.add_argument("--keep_frames", action="store_true", help="keep the PNGs with --video")
    parser.add_argument("--threads", type=int, default=4)
    args = parser.parse_args()
    if args.out and len(args.runs) > 1:
        raise SystemExit("--out takes one run")
    for run in find_runs(ROOT, args.runs):
        process(run, args)


if __name__ == "__main__":
    main()
