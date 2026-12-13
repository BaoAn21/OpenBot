"""Train the tiny floor/tape U-Net on the labels of make_labels.py.

Input: the phone's 256x96 crop / 255. Output per pixel: other / floor / tape.
Validation recordings are held out whole (neighbouring frames are near copies),
every VAL_EVERY-th recording in time order. Writes to models/<run>/: best.h5
(lowest val loss), best.tflite, val_preview.png (image | label | prediction), log.csv.

    conda activate openbot
    python train_unet.py [--labels labels] [--epochs 60] [--run unet]
"""
import argparse
import time
from pathlib import Path

import numpy as np
import tensorflow as tf
from PIL import Image

H, W, CLASSES = 96, 256, 3
NAMES = ("other", "floor", "tape")
VAL_EVERY = 5
WIDTHS = (16, 32, 64, 128)
CLASS_WEIGHTS = (1.0, 1.0, 5.0)  # tape is ~3% of pixels
COLOURS = np.array([[255, 0, 0], [0, 160, 0], [0, 0, 255]], np.uint8)


def load(recs):
    imgs, masks = [], []
    for r in recs:
        for m in sorted(r.glob("*_mask.png")):
            imgs.append(np.array(Image.open(str(m).replace("_mask.png", "_img.jpeg"))))
            masks.append(np.array(Image.open(m)))
    return np.stack(imgs), np.stack(masks)


def augment(img, mask):
    img = tf.cast(img, tf.float32) / 255
    if tf.random.uniform(()) < 0.5:
        img, mask = img[:, ::-1], mask[:, ::-1]
    img = tf.image.random_brightness(img, 0.25)
    img = tf.image.random_contrast(img, 0.7, 1.3)
    img = tf.image.random_saturation(img, 0.7, 1.3)
    img = tf.image.random_hue(img, 0.03)  # small, so the tape stays blue
    return tf.clip_by_value(img, 0, 1), mask


def block(x, n):
    for _ in range(2):
        x = tf.keras.layers.Conv2D(n, 3, padding="same", use_bias=False)(x)
        x = tf.keras.layers.BatchNormalization()(x)
        x = tf.keras.layers.ReLU()(x)
    return x


def unet():
    inp = tf.keras.Input((H, W, 3))
    x, skips = inp, []
    for n in WIDTHS[:-1]:
        x = block(x, n)
        skips.append(x)
        x = tf.keras.layers.MaxPooling2D()(x)
    x = block(x, WIDTHS[-1])
    for n, s in zip(WIDTHS[-2::-1], skips[::-1]):
        x = tf.keras.layers.UpSampling2D()(x)
        x = block(tf.keras.layers.Concatenate()([x, s]), n)
    out = tf.keras.layers.Conv2D(CLASSES, 1, activation="softmax")(x)
    return tf.keras.Model(inp, out)


def iou(pred, mask):
    return [((pred == c) & (mask == c)).sum() / max(((pred == c) | (mask == c)).sum(), 1)
            for c in range(CLASSES)]


def stop_rows(drivable):
    """Per frame and column, the row where the drivable area seen from the car ends."""
    blocked = ~drivable[:, ::-1]  # bottom row first
    return H - np.where(blocked.any(1), blocked.argmax(1), H)


def preview(x, y, pred, path, n=12):
    idx = np.linspace(0, len(x) - 1, n).astype(int)
    rows = [np.concatenate([x[i], COLOURS[y[i]], COLOURS[pred[i]]], 1) for i in idx]
    Image.fromarray(np.concatenate(rows, 0)).save(path)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--labels", nargs="+", default=["labels"], help="label folders, each split on its own")
    p.add_argument("--epochs", type=int, default=60)
    p.add_argument("--batch_size", type=int, default=32)
    p.add_argument("--run", default="unet")
    args = p.parse_args()

    train_recs, val_recs = [], []
    for labels in args.labels:  # so adding a folder never moves another folder's val recordings
        recs = sorted(r for r in Path(labels).iterdir() if r.is_dir() and not r.name.startswith("_"))
        val_recs += recs[::VAL_EVERY]
        train_recs += [r for r in recs if r not in recs[::VAL_EVERY]]
    xt, yt = load(train_recs)
    xv, yv = load(val_recs)
    print(f"train {len(xt)} frames / {len(train_recs)} recordings, val {len(xv)} / {len(val_recs)}")

    weights = tf.constant(CLASS_WEIGHTS)
    train = (tf.data.Dataset.from_tensor_slices((xt, yt)).shuffle(len(xt))
             .map(augment, num_parallel_calls=tf.data.AUTOTUNE)
             .map(lambda x, y: (x, y, tf.gather(weights, tf.cast(y, tf.int32))))
             .batch(args.batch_size).prefetch(tf.data.AUTOTUNE))
    xv_f = xv.astype(np.float32) / 255
    val = tf.data.Dataset.from_tensor_slices(
        (xv_f, yv, np.asarray(CLASS_WEIGHTS, np.float32)[yv])).batch(args.batch_size)

    out = Path("models") / args.run
    if out.exists():
        out = out.with_name(f"{args.run}_{time.strftime('%Y%m%d-%H%M')}")
    out.mkdir(parents=True)
    model = unet()
    model.compile(tf.keras.optimizers.Adam(1e-3), "sparse_categorical_crossentropy",
                  weighted_metrics=["accuracy"])
    model.fit(train, validation_data=val, epochs=args.epochs, callbacks=[
        tf.keras.callbacks.ModelCheckpoint(str(out / "best.h5"), save_best_only=True),
        tf.keras.callbacks.ReduceLROnPlateau(patience=5),
        tf.keras.callbacks.EarlyStopping(patience=15),
        tf.keras.callbacks.CSVLogger(str(out / "log.csv"))])

    model = tf.keras.models.load_model(out / "best.h5")
    pred = model.predict(xv_f, batch_size=64).argmax(-1)
    for name, v in zip(NAMES, iou(pred, yv)):
        print(f"val IoU {name}: {v:.3f}")
    err = np.abs(stop_rows(pred > 0) - stop_rows(yv > 0))
    print(f"stop line error: mean {err.mean():.1f} px, 95% within {np.percentile(err, 95):.0f} px (of {H})")
    preview(xv, yv, pred, out / "val_preview.png")
    (out / "best.tflite").write_bytes(tf.lite.TFLiteConverter.from_keras_model(model).convert())
    print("saved", out)


if __name__ == "__main__":
    main()
