from dataclasses import dataclass
import contextlib
import inspect
import os
import re
import shutil
import threading
import time
import argparse
import matplotlib.pyplot as plt
import numpy as np
import tensorflow as tf
import absl.logging

from . import (
    associate_frames,
    callbacks,
    check_tflite,
    dataloader,
    dataset_dir,
    data_augmentation,
    eval_preview,
    losses,
    metrics,
    models,
    models_dir,
    tfrecord,
    tfrecord_mem,
    tfrecord_seq,
    tfrecord_utils,
    utils,
)

absl.logging.set_verbosity(absl.logging.ERROR)

os.environ["TF_CPP_MIN_LOG_LEVEL"] = "2"
# 0 = all messages are logged (default behavior)
# 1 = INFO messages are not printed
# 2 = INFO and WARNING messages are not printed
# 3 = INFO, WARNING, and ERROR messages are not printed

# On Mac you may encounter an error related to OMP, this is a workaround, but slows down the code
# https://github.com/dmlc/xgboost/issues/1715
os.environ["KMP_DUPLICATE_LIB_OK"] = "True"

AUTOTUNE = tf.data.experimental.AUTOTUNE

# donkeycar's memory model and its reverse twin train the same way.
DONKEY_MODELS = ("donkey_memory", "donkey_memory_reverse")
# Trained on donkeycar's plain mse unless --turn_loss, without batch norm.
MSE_MODELS = DONKEY_MODELS + ("donkey_rnn", "donkey_3d")
# Steering as classes; trained on losses.ce_angle.
CAT_MODELS = ("cil_mobile_fast_cat",)

if tf.test.gpu_device_name():
    print("Default GPU Device:{}".format(tf.test.gpu_device_name()))
else:
    print("Please install GPU version of TF if you have one.")


@dataclass
class Hyperparameters:
    MODEL: str = "pilot_net"
    POLICY: str = "autopilot"

    TRAIN_BATCH_SIZE: int = 128
    TEST_BATCH_SIZE: int = 16
    LEARNING_RATE: float = 0.0003
    NUM_EPOCHS: int = 100
    # Stop after this many epochs without a better val paper_metric; 0 trains all NUM_EPOCHS.
    EARLY_STOP: int = 0

    BATCH_NORM: bool = True
    IS_CROP: bool = False
    FLIP_AUG: bool = False
    CMD_AUG: bool = False
    # Random small rotation (camera roll), data_augmentation.tilt_img; label unchanged.
    TILT_AUG: bool = False

    # Frame offsets back from the current frame, comma separated and starting at 0
    # (each step is one timeline position). Empty means the single-frame policy.
    SEQ_OFFSETS: str = ""
    # Drop leading/trailing stationary runs and cut interior ones to KEEP_STATIONARY.
    TRIM_STATIONARY: bool = False
    KEEP_STATIONARY: int = tfrecord_seq.DEFAULT_KEEP_STATIONARY

    # Previous controls fed back to a memory model (donkey_memory,
    # cil_mobile_fast_memory); 0 means none.
    MEM_LEN: int = 0
    # The next three are donkey_memory options; cil_mobile_fast_memory always has them
    # on, as cil_mobile_fast does.
    # Current-frame indicator fed into a memory model alongside the memory input.
    MEM_CMD: bool = False
    # Colour augmentation for a memory model. Every other model always gets it.
    COLOR_AUG: bool = False
    # The turn-weighted autopilot loss for a memory model instead of donkeycar's mse.
    TURN_LOSS: bool = False
    # Memory dropout and noise in training (data_augmentation.augment_mem), for any
    # memory model.
    MEM_AUG: bool = False
    # Train steering only (losses.steer_only): the throttle output stays untrained, so
    # the model is for the phone's Fixed or Manual throttle. Not for memory models
    # (their memory holds throttle) or cil_mobile_fast_cat.
    STEER_ONLY: bool = False
    # The constant in the turn-weighted loss's weight (losses.turn_weighted); larger
    # counts straights more. For the models trained on that loss.
    TURN_FLOOR: float = losses.TURN_FLOOR
    # Train on upstream OpenBot's code loss (losses.turn_weighted) instead of the
    # paper's Eq. 1 (losses.openbot_eq1); the default before 2026-11-29.
    UPSTREAM_LOSS: bool = False
    # Steering tolerance of the angle/direction metrics, which pick best.tflite and
    # drive early stopping (not the weights).
    STEER_TOL: float = metrics.STEER_TOL

    # Records directory, absolute or relative to dataset/; empty means the default
    # for the configuration (tfrecords_path).
    RECORDS_DIR: str = ""

    USE_LAST: bool = False

    WANDB: bool = False

    @property
    def seq_offsets(self):
        if not self.SEQ_OFFSETS:
            return (0,)
        return tfrecord_seq.parse_offsets(self.SEQ_OFFSETS)

    @property
    def SEQ_LEN(self):
        return len(self.seq_offsets)

    @classmethod
    def parse(cls, name):
        m = re.match(
            r".*_((cil|pilot)_.+)_lr(\d+.\d+)_bz(\d+)(_bn)?(_flip)?(_cmd)?", name
        )
        params = Hyperparameters(m[1], int(m[4]), int(m[4]), float(m[3]))
        params.BATCH_NORM = m[5] is not None
        params.FLIP_AUG = m[6] is not None
        params.CMD_AUG = m[7] is not None
        return params

    def __str__(self):
        model_name = "{0}_lr{1}_bz{2}".format(
            self.MODEL, self.LEARNING_RATE, self.TRAIN_BATCH_SIZE
        )

        if self.BATCH_NORM:
            model_name += "_bn"
        if self.FLIP_AUG:
            model_name += "_flip"
        if self.CMD_AUG:
            model_name += "_cmd"
        if self.TILT_AUG:
            model_name += "_tilt"
        if self.SEQ_LEN > 1:
            # Part of the name so runs with different window shapes cannot land in
            # the same checkpoint directory.
            model_name += "_seq" + tfrecord_seq.offsets_tag(self.seq_offsets)
            if self.TRIM_STATIONARY:
                model_name += f"_trim{self.KEEP_STATIONARY}"
        if self.MEM_LEN:
            model_name += f"_mem{self.MEM_LEN}"
        if self.MODEL in DONKEY_MODELS:
            if self.MEM_CMD:
                model_name += "_cmd"
            if self.COLOR_AUG:
                model_name += "_color"
            if self.TURN_LOSS:
                model_name += "_turnloss"
        elif self.MODEL in MSE_MODELS and self.TURN_LOSS:
            model_name += "_turnloss"
        if self.MEM_AUG:
            model_name += "_memaug"
        if self.UPSTREAM_LOSS:
            model_name += "_upstreamloss"
        if self.TURN_FLOOR != losses.TURN_FLOOR:
            model_name += f"_floor{self.TURN_FLOOR:g}"
        if self.STEER_TOL != metrics.STEER_TOL:
            model_name += f"_tol{self.STEER_TOL:g}"
        if self.STEER_ONLY:
            # The web app's publish keeps it in the phone's file name, and the phone
            # won't drive such a model on its own throttle.
            model_name += "_steeronly"

        return model_name


@dataclass
class Training:
    def __init__(self, params: Hyperparameters):
        self.hyperparameters = params
        self.NETWORK_IMG_WIDTH = 0
        self.NETWORK_IMG_HEIGHT = 0
        self.INITIAL_EPOCH = 0
        self.train_data_dir = ""
        self.test_data_dir = ""
        self.train_datasets = []
        self.test_datasets = []
        self.redo_matching = True
        self.remove_zeros = True
        self.image_count_train = 0
        self.image_count_test = 0
        self.train_ds = None
        self.test_ds = None
        self.history = None
        self.model_name = ""
        self.dataset_name = "openbot"
        # Appended to the folder name (a timestamp when the plain name is taken).
        self.name_suffix = ""
        self.checkpoint_path = ""
        self.log_path = ""
        self.loss_fn = None
        self.metric_list = None
        self.custom_objects = None


class CancelledException(BaseException):
    pass


class MyCallback(tf.keras.callbacks.Callback):
    cancelled: threading.Event
    model: tf.keras.Model

    def __init__(self, broadcast, cancelled, show_progress=False):
        super().__init__()
        self.broadcast = broadcast
        self.cancelled = cancelled
        self.show_progress = show_progress

        self.epoch = 0
        self.step = 0

    def on_epoch_begin(self, epoch, logs=None):
        self.epoch = epoch

    def on_epoch_end(self, epoch, logs=None):
        msg = logs.copy()
        msg["epoch"] = epoch
        print("on_epoch_end", msg)
        self.broadcast("logs", msg)

    def on_batch_end(self, batch, logs=None):
        if self.cancelled.is_set():
            raise CancelledException
        self.step = batch + 1
        epochs = self.params["epochs"]
        steps = self.params["steps"]
        if self.show_progress:
            self.broadcast(
                "progress",
                dict(
                    epoch=round(100 * self.step / steps, 1),
                    train=round(
                        100 * (self.epoch * steps + self.step) / (epochs * steps), 1
                    ),
                ),
            )


def process_data(tr: Training):
    tr.train_datasets = utils.list_dirs(tr.train_data_dir)
    tr.test_datasets = utils.list_dirs(tr.test_data_dir)

    print("Train Datasets: ", len(tr.train_datasets))
    print("Test Datasets: ", len(tr.test_datasets))

    # 1ms
    max_offset = 1e3
    train_frames = associate_frames.match_frame_ctrl_input(
        tr.train_data_dir,
        tr.train_datasets,
        max_offset,
        redo_matching=tr.redo_matching,
        remove_zeros=tr.remove_zeros,
        policy=tr.hyperparameters.POLICY,
    )

    test_frames = associate_frames.match_frame_ctrl_input(
        tr.test_data_dir,
        tr.test_datasets,
        max_offset,
        redo_matching=tr.redo_matching,
        remove_zeros=tr.remove_zeros,
        policy=tr.hyperparameters.POLICY,
    )

    tr.image_count_train = len(train_frames)
    tr.image_count_test = len(test_frames)
    print(
        "There are %d train images and %d test images"
        % (tr.image_count_train, tr.image_count_test)
    )


def load_tfrecord(tr: Training, verbose=0):
    seq_len = tr.hyperparameters.SEQ_LEN
    mem_len = tr.hyperparameters.MEM_LEN
    if mem_len:
        autopilot_parse_fn = tfrecord_mem.make_parse_fn(mem_len)
    elif seq_len > 1:
        autopilot_parse_fn = tfrecord_seq.make_parse_fn(seq_len)
    else:
        autopilot_parse_fn = tfrecord_utils.parse_tfrecord_fn_autopilot

    def process_train_sample(features):
        # image = tf.image.resize(features["image"], size=(224, 224))
        image = features["image"]

        if mem_len:
            # donkeycar's memory model: the previous controls take the place of the
            # cmd input, and its default config applies no augmentation at all.
            # --color_aug opts into the same colour jitter the other models get.
            # cil_mobile_fast_memory always gets it. Any memory model may flip
            # (--flip_aug, opt-in for donkey_memory), with the memory mirrored too;
            # CMD_AUG is refused for donkey_memory.
            mem = features["mem"]
            cmd_input = features["cmd"]
            label = [features["left"], features["right"]]
            if tr.hyperparameters.COLOR_AUG:
                image = data_augmentation.augment_img(image)
            if tr.hyperparameters.FLIP_AUG:
                image, cmd_input, mem, label = data_augmentation.flip_sample_mem(
                    image, cmd_input, mem, label
                )
            if tr.hyperparameters.TILT_AUG:
                image = data_augmentation.tilt_img(image)
            if tr.hyperparameters.MEM_AUG:
                mem = data_augmentation.augment_mem(mem)
            if tr.hyperparameters.CMD_AUG:
                cmd_input = data_augmentation.augment_cmd(cmd_input)
            if tr.hyperparameters.MEM_CMD:
                return (image, mem, cmd_input), label
            return (image, mem), label

        if tr.hyperparameters.POLICY == "autopilot":
            cmd_input = features["cmd"]
            label = [features["left"], features["right"]]
            image = data_augmentation.augment_img_seq(image, seq_len)
            if tr.hyperparameters.FLIP_AUG:
                image, cmd_input, label = data_augmentation.flip_sample(
                    image, cmd_input, label
                )
            if tr.hyperparameters.TILT_AUG:
                # One angle for the whole stack, so the motion between frames is kept.
                image = data_augmentation.tilt_img(image)
            if tr.hyperparameters.CMD_AUG:
                cmd_input = data_augmentation.augment_cmd(cmd_input)
        elif tr.hyperparameters.POLICY == "point_goal_nav":
            image = tf.image.crop_to_bounding_box(
                image, tf.shape(image)[0] - 90, tf.shape(image)[1] - 160, 90, 160
            )
            cmd_input = [features["dist"], features["sinYaw"], features["cosYaw"]]
            label = [features["left"], features["right"]]
            image = data_augmentation.augment_img(image)
            if tr.hyperparameters.FLIP_AUG:
                print(
                    "Image flip augmentation is not implemented for Point Goal Navigation."
                )
            if tr.hyperparameters.CMD_AUG:
                print(
                    "Command augmentation is not implemented for Point Goal Navigation."
                )
            if tr.hyperparameters.TILT_AUG:
                print("Tilt augmentation is not implemented for Point Goal Navigation.")

        return (image, cmd_input), label

    def process_test_sample(features):
        image = features["image"]

        if mem_len:
            label = [features["left"], features["right"]]
            if tr.hyperparameters.MEM_CMD:
                return (image, features["mem"], features["cmd"]), label
            return (image, features["mem"]), label
        elif tr.hyperparameters.POLICY == "autopilot":
            cmd_input = features["cmd"]

        elif tr.hyperparameters.POLICY == "point_goal_nav":
            image = tf.image.crop_to_bounding_box(
                image, tf.shape(image)[0] - 90, tf.shape(image)[1] - 160, 90, 160
            )
            cmd_input = [features["dist"], features["sinYaw"], features["cosYaw"]]

        label = [features["left"], features["right"]]
        return (image, cmd_input), label

    if tr.hyperparameters.POLICY == "autopilot":
        train_dataset = (
            tf.data.TFRecordDataset(tr.train_data_dir, num_parallel_reads=AUTOTUNE)
            .map(autopilot_parse_fn, num_parallel_calls=AUTOTUNE)
            .map(process_train_sample, num_parallel_calls=AUTOTUNE)
        )
    elif tr.hyperparameters.POLICY == "point_goal_nav":
        train_dataset = (
            tf.data.TFRecordDataset(tr.train_data_dir, num_parallel_reads=AUTOTUNE)
            .map(
                tfrecord_utils.parse_tfrecord_fn_point_goal_nav,
                num_parallel_calls=AUTOTUNE,
            )
            .map(process_train_sample, num_parallel_calls=AUTOTUNE)
        )

    # Obtains the images shapes of records from .tfrecords.
    # Everything after the image: cmd, the goal, the memory, or the memory then cmd
    # (donkey_memory with --mem_cmd, cil_mobile_fast_memory).
    for (image, *command_inputs), label in train_dataset.take(1):
        shape = image.numpy().shape
        tr.NETWORK_IMG_HEIGHT = shape[0]
        tr.NETWORK_IMG_WIDTH = shape[1]
        print("Image shape: ", shape)
        for command_input in command_inputs:
            print("Command: ", command_input.numpy())
        print("Label: ", label.numpy())

    if tr.hyperparameters.POLICY == "autopilot":
        test_dataset = (
            tf.data.TFRecordDataset(tr.test_data_dir, num_parallel_reads=AUTOTUNE)
            .map(autopilot_parse_fn, num_parallel_calls=AUTOTUNE)
            .map(process_test_sample, num_parallel_calls=AUTOTUNE)
        )
    elif tr.hyperparameters.POLICY == "point_goal_nav":
        test_dataset = (
            tf.data.TFRecordDataset(tr.test_data_dir, num_parallel_reads=AUTOTUNE)
            .map(
                tfrecord_utils.parse_tfrecord_fn_point_goal_nav,
                num_parallel_calls=AUTOTUNE,
            )
            .map(process_test_sample, num_parallel_calls=AUTOTUNE)
        )

    # Obtains the total number of records from .tfrecords file
    # https://stackoverflow.com/questions/40472139/obtaining-total-number-of-records-from-tfrecords-file-in-tensorflow
    tr.image_count_train = sum(1 for _ in train_dataset)
    print("Number of training instances: ", tr.image_count_train)

    tr.image_count_test = sum(1 for _ in test_dataset)
    print("Number of test instances: ", tr.image_count_test)

    # Prepare train and test datasets for training
    tr.train_ds = (
        train_dataset.shuffle(tr.hyperparameters.TRAIN_BATCH_SIZE * 10)
        .repeat()
        .batch(tr.hyperparameters.TRAIN_BATCH_SIZE)
        .prefetch(AUTOTUNE)
    )

    tr.test_ds = test_dataset.batch(tr.hyperparameters.TEST_BATCH_SIZE).prefetch(
        AUTOTUNE
    )


def load_data(tr: Training, verbose=0):
    # list_train_ds = tf.data.Dataset.list_files(train_frames)
    # list_test_ds = tf.data.Dataset.list_files(test_frames)
    list_train_ds = tf.data.Dataset.list_files(
        [str(tr.train_data_dir + "/" + ds + "/*/images/*") for ds in tr.train_datasets]
    )
    list_test_ds = tf.data.Dataset.list_files(
        [str(tr.test_data_dir + "/" + ds + "/*/images/*") for ds in tr.test_datasets]
    )
    train_data = dataloader.dataloader(
        tr.train_data_dir, tr.train_datasets, tr.hyperparameters.POLICY
    )
    test_data = dataloader.dataloader(
        tr.test_data_dir, tr.test_datasets, tr.hyperparameters.POLICY
    )

    if verbose:
        for f in list_train_ds.take(5):
            print(f.numpy())
        print()
        for f in list_test_ds.take(5):
            print(f.numpy())
        print()
    print("Number of train samples: %d" % len(train_data.labels))
    print("Number of test samples: %d" % len(test_data.labels))

    def process_train_path(file_path):
        cmd_input, label = train_data.get_label(
            tf.strings.regex_replace(file_path, "[/\\\\]", "/")
        )
        img = utils.load_img(file_path, tr.hyperparameters.IS_CROP)
        img = data_augmentation.augment_img(img)
        if tr.hyperparameters.FLIP_AUG:
            img, cmd_input, label = data_augmentation.flip_sample(img, cmd_input, label)
        if tr.hyperparameters.TILT_AUG and tr.hyperparameters.POLICY == "autopilot":
            img = data_augmentation.tilt_img(img)
        if tr.hyperparameters.CMD_AUG:
            cmd_input = data_augmentation.augment_cmd(cmd_input)
        return (img, cmd_input), label

    def process_test_path(file_path):
        cmd_input, label = test_data.get_label(
            tf.strings.regex_replace(file_path, "[/\\\\]", "/")
        )
        img = utils.load_img(file_path, tr.hyperparameters.IS_CROP)
        return (img, cmd_input), label

    # Set `num_parallel_calls` so multiple images are loaded/processed in parallel.
    labeled_ds = list_train_ds.map(process_train_path, num_parallel_calls=4)
    for (image, cmd_input), label in labeled_ds.take(1):
        shape = image.numpy().shape
        tr.NETWORK_IMG_HEIGHT = shape[0]
        tr.NETWORK_IMG_WIDTH = shape[1]
        print("Image shape: ", shape)
        print("Command: ", cmd_input.numpy())
        print("Label: ", label.numpy())
    tr.train_ds = utils.prepare_for_training(
        ds=labeled_ds,
        batch_sz=tr.hyperparameters.TRAIN_BATCH_SIZE,
        shuffle_buffer_sz=100 * tr.hyperparameters.TRAIN_BATCH_SIZE,
        prefetch_buffer_sz=10 * tr.hyperparameters.TRAIN_BATCH_SIZE,
    )
    test_ds = list_test_ds.map(process_test_path, num_parallel_calls=4)
    test_ds = test_ds.batch(tr.hyperparameters.TEST_BATCH_SIZE)
    tr.test_ds = test_ds.prefetch(buffer_size=10 * tr.hyperparameters.TRAIN_BATCH_SIZE)


def visualize_train_data(tr: Training):
    utils.show_batch(dataset=tr.train_ds, policy=tr.hyperparameters.POLICY, model=None)
    try:
        utils.savefig(os.path.join(models_dir, "train_preview.png"))
    except OSError as err:
        # This preview lands in a path shared by every run, so it can be left behind
        # owned by another user (a docker run as root, for instance). It is a
        # debugging aid - not worth losing a training run over.
        print(f"Could not write train preview, continuing anyway: {err}")


def do_training(tr: Training, callback: tf.keras.callbacks.Callback, verbose=0):
    tr.model_name = tr.dataset_name + "_" + str(tr.hyperparameters) + tr.name_suffix
    tr.checkpoint_path = os.path.join(models_dir, tr.model_name, "checkpoints")
    tr.log_path = os.path.join(models_dir, tr.model_name, "logs")

    # Which sessions the records were built from (train_fwdbwd.py writes the manifest),
    # so the model folder says what it was trained on.
    if tr.train_data_dir.endswith(".tfrec"):
        manifest = os.path.join(os.path.dirname(tr.train_data_dir), "manifest.txt")
        if os.path.isfile(manifest):
            os.makedirs(os.path.join(models_dir, tr.model_name), exist_ok=True)
            shutil.copyfile(
                manifest, os.path.join(models_dir, tr.model_name, "data_manifest.txt")
            )

    angle_metric, direction_metric, paper_metric = metrics.steering_metrics(
        tr.hyperparameters.STEER_TOL
    )
    tr.custom_objects = {
        "direction_metric": direction_metric,
        "angle_metric": angle_metric,
        "paper_metric": paper_metric,
    }

    if tr.hyperparameters.WANDB:
        import wandb
        from wandb.keras import WandbCallback

        wandb.init(project="openbot")

        config = wandb.config
        config.epochs = tr.hyperparameters.NUM_EPOCHS
        config.learning_rate = tr.hyperparameters.LEARNING_RATE
        config.batch_size = tr.hyperparameters.TRAIN_BATCH_SIZE
        config["model_name"] = tr.model_name

    resume_training = False
    model: tf.keras.Model

    if tr.hyperparameters.USE_LAST:
        try:
            dirs = utils.list_dirs(tr.checkpoint_path)
            last_checkpoint = os.path.join(tr.checkpoint_path, "cp-last.ckpt")
            os.path.join(tr.checkpoint_path, last_checkpoint)
            model = tf.keras.models.load_model(
                last_checkpoint,
                custom_objects=tr.custom_objects,
                compile=False,
            )
            log_file = open(os.path.join(tr.log_path, "log.csv"), "r")
            tr.INITIAL_EPOCH = int(log_file.readlines()[-1].split(",")[0]) + 1
            log_file.close()
            resume_training = True
            print(f"Resuming from checkpoint: {last_checkpoint}")
            # print(f"Resuming from saved model.")
        except FileNotFoundError as err:
            print("No checkpoint or log file found, training new model!")
            print(err)
        except Exception as err:
            print(err)
            raise

    if not resume_training:
        build_model = getattr(models, tr.hyperparameters.MODEL)
        model_kwargs = {}
        # Only the sequence and memory architectures take seq_len / mem_len; the
        # single-frame ones keep their original four-argument signature.
        if "seq_len" in inspect.signature(build_model).parameters:
            model_kwargs["seq_len"] = tr.hyperparameters.SEQ_LEN
        if "mem_len" in inspect.signature(build_model).parameters:
            model_kwargs["mem_len"] = tr.hyperparameters.MEM_LEN
        if "use_cmd" in inspect.signature(build_model).parameters:
            model_kwargs["use_cmd"] = tr.hyperparameters.MEM_CMD
        model = build_model(
            tr.NETWORK_IMG_WIDTH,
            tr.NETWORK_IMG_HEIGHT,
            tr.hyperparameters.BATCH_NORM,
            tr.hyperparameters.POLICY,
            **model_kwargs,
        )
        # Define the directory where the model image should be saved (if not already created)
        model_dir = os.path.join(models_dir, tr.model_name)
        os.makedirs(model_dir, exist_ok=True)
        dot_img_file = os.path.join(model_dir, "model.png")
        tf.keras.utils.plot_model(model, to_file=dot_img_file, show_shapes=True)

    callback.broadcast("model", tr.model_name)

    if tr.hyperparameters.MODEL in MSE_MODELS and not tr.hyperparameters.TURN_LOSS:
        # donkeycar trains its models on plain mse, not the turn-weighted loss.
        tr.loss_fn = losses.mse_raw
    elif tr.hyperparameters.MODEL in CAT_MODELS:
        tr.loss_fn = losses.ce_angle
    elif tr.hyperparameters.POLICY == "autopilot":
        tr.loss_fn = (
            losses.turn_weighted(tr.hyperparameters.TURN_FLOOR)
            if tr.hyperparameters.UPSTREAM_LOSS
            else losses.openbot_eq1(tr.hyperparameters.TURN_FLOOR)
        )
    elif tr.hyperparameters.POLICY == "point_goal_nav":
        tr.loss_fn = losses.mae_raw_weighted_mse_angle
    if tr.hyperparameters.STEER_ONLY:
        # val_loss, which picks best-val and early stopping, becomes steering only too.
        tr.loss_fn = losses.steer_only(tr.loss_fn)

    tr.metric_list = [
        # cil_mobile_fast_cat outputs more than its two labels; the others use Keras's.
        metrics.mean_absolute_error
        if tr.hyperparameters.MODEL in CAT_MODELS
        else "mean_absolute_error",
        tr.custom_objects["direction_metric"],
        tr.custom_objects["angle_metric"],
        tr.custom_objects["paper_metric"],
    ]
    optimizer = tf.keras.optimizers.Adam(learning_rate=tr.hyperparameters.LEARNING_RATE)

    model.compile(optimizer=optimizer, loss=tr.loss_fn, metrics=tr.metric_list)
    if verbose:
        print(model.summary())

    if verbose:
        print(tr.model_name)

    STEPS_PER_EPOCH = np.ceil(
        tr.image_count_train / tr.hyperparameters.TRAIN_BATCH_SIZE
    )
    callback.broadcast("message", "Fit model...")
    callback_list = [
        callbacks.checkpoint_last_cb(tr.checkpoint_path),
        callbacks.checkpoint_best_train_cb(tr.checkpoint_path),
        callbacks.checkpoint_best_val_cb(tr.checkpoint_path),
        callbacks.checkpoint_best_valloss_cb(tr.checkpoint_path),
        callbacks.tensorboard_cb(tr.log_path),
        callbacks.logger_cb(tr.log_path, resume_training),
        callback,
    ]
    if tr.hyperparameters.EARLY_STOP:
        callback_list.append(callbacks.early_stopping_cb(tr.hyperparameters.EARLY_STOP))

    if tr.hyperparameters.WANDB:
        callback_list += [WandbCallback()]
    tr.history = model.fit(
        tr.train_ds,
        epochs=tr.hyperparameters.NUM_EPOCHS,
        steps_per_epoch=STEPS_PER_EPOCH,
        initial_epoch=tr.INITIAL_EPOCH,
        validation_data=tr.test_ds,
        verbose=verbose,
        callbacks=callback_list,
    )

    if tr.hyperparameters.WANDB:
        wandb.save(tr.log_path)
        wandb.finish()

    callback.broadcast("message", "...Done")


def do_evaluation(tr: Training, callback: tf.keras.callbacks.Callback, verbose=0):
    callback.broadcast("message", "Generate plots...")

    # The epochs that actually ran: fewer than NUM_EPOCHS after an early stop.
    x = np.arange(
        tr.INITIAL_EPOCH + 1, tr.INITIAL_EPOCH + len(tr.history.history["loss"]) + 1
    )

    plt.figure().gca().xaxis.get_major_locator().set_params(integer=True)
    plt.plot(x, tr.history.history["loss"], label="loss")
    plt.plot(x, tr.history.history["val_loss"], label="val_loss")
    plt.xlabel("Epoch")
    plt.ylabel("Loss")
    plt.legend(loc="upper right")
    utils.savefig(os.path.join(tr.log_path, "loss.png"))

    plt.figure().gca().xaxis.get_major_locator().set_params(integer=True)
    plt.plot(x, tr.history.history["mean_absolute_error"], label="mean_absolute_error")
    plt.plot(
        x,
        tr.history.history["val_mean_absolute_error"],
        label="val_mean_absolute_error",
    )
    plt.xlabel("Epoch")
    plt.ylabel("Mean Absolute Error")
    plt.legend(loc="upper right")
    utils.savefig(os.path.join(tr.log_path, "error.png"))

    plt.figure().gca().xaxis.get_major_locator().set_params(integer=True)
    plt.plot(x, tr.history.history["direction_metric"], label="direction_metric")
    plt.plot(
        x, tr.history.history["val_direction_metric"], label="val_direction_metric"
    )
    plt.xlabel("Epoch")
    plt.ylabel("Direction Metric")
    plt.legend(loc="lower right")
    utils.savefig(os.path.join(tr.log_path, "direction.png"))

    plt.figure().gca().xaxis.get_major_locator().set_params(integer=True)
    plt.plot(x, tr.history.history["angle_metric"], label="angle_metric")
    plt.plot(x, tr.history.history["val_angle_metric"], label="val_angle_metric")
    plt.plot(x, tr.history.history["val_paper_metric"], label="val_paper_metric (picks best)")
    plt.xlabel("Epoch")
    plt.ylabel("Angle Metric")
    plt.legend(loc="lower right")
    utils.savefig(os.path.join(tr.log_path, "angle.png"))

    def summarize(title, index):
        h = tr.history.history
        print(
            "%s - angle: %.4f, val_angle: %.4f, direction: %.4f, val_direction: %.4f, "
            "val_paper: %.4f, val_loss: %.4f"
            % (
                title,
                h["angle_metric"][index],
                h["val_angle_metric"][index],
                h["direction_metric"][index],
                h["val_direction_metric"][index],
                h["val_paper_metric"][index],
                h["val_loss"][index],
            )
        )

    callback.broadcast("message", "Generate tflite models...")
    checkpoint_path = tr.checkpoint_path
    print("checkpoint_path", checkpoint_path)

    best_train_checkpoint = "cp-best-train.ckpt"
    best_train_tflite = utils.generate_tflite(tr.checkpoint_path, best_train_checkpoint)
    utils.save_tflite(best_train_tflite, tr.checkpoint_path, "best-train")
    best_train_index = np.argmin(np.array(tr.history.history["loss"]))
    summarize("Best Train Checkpoint (epoch %s)" % best_train_index, best_train_index)

    best_val_checkpoint = "cp-best-val.ckpt"
    best_val_tflite = utils.generate_tflite(tr.checkpoint_path, best_val_checkpoint)
    utils.save_tflite(best_val_tflite, tr.checkpoint_path, "best")
    utils.save_tflite(best_val_tflite, tr.checkpoint_path, "best-val")
    # argmax keeps the first of equal values, as the checkpoint callback does.
    best_val_index = np.argmax(np.array(tr.history.history["val_paper_metric"]))
    summarize("Best Val Checkpoint (epoch %s)" % best_val_index, best_val_index)

    best_valloss_checkpoint = "cp-best-valloss.ckpt"
    best_valloss_tflite = utils.generate_tflite(tr.checkpoint_path, best_valloss_checkpoint)
    utils.save_tflite(best_valloss_tflite, tr.checkpoint_path, "best-valloss")
    best_valloss_index = np.argmin(np.array(tr.history.history["val_loss"]))
    summarize("Best Val Loss Checkpoint (epoch %s)" % best_valloss_index, best_valloss_index)

    last_checkpoint = "cp-last.ckpt"
    last_tflite = utils.generate_tflite(tr.checkpoint_path, last_checkpoint)
    utils.save_tflite(last_tflite, tr.checkpoint_path, "last")
    summarize("Last Checkpoint", -1)

    callback.broadcast("message", "Evaluate model...")
    last_model = utils.load_model(
        os.path.join(tr.checkpoint_path, last_checkpoint),
        tr.loss_fn,
        tr.metric_list,
        tr.custom_objects,
    )
    # test_loss, test_acc, test_dir, test_ang
    res = last_model.evaluate(
        tr.test_ds,
        steps=tr.image_count_test / tr.hyperparameters.TEST_BATCH_SIZE,
        verbose=2,
    )
    print(res)

    utils.show_batch(
        dataset=tr.test_ds, policy=tr.hyperparameters.POLICY, model=last_model
    )
    utils.savefig(os.path.join(tr.log_path, "test_preview.png"))
    utils.compare_tf_tflite(last_model, last_tflite, policy=tr.hyperparameters.POLICY)
    # The phone runs best.tflite frame after frame; check it computes what its checkpoint
    # does that way (python check_tflite.py <model folder> runs this on any folder).
    callback.broadcast("message", "Check best.tflite against its checkpoint...")
    if not check_tflite.check(
        os.path.join(tr.checkpoint_path, best_val_checkpoint),
        os.path.join(tr.checkpoint_path, "best.tflite"),
        tr.test_data_dir,
        max_frames=500,
    ):
        print("WARNING: best.tflite does not compute what the checkpoint does - don't use it")

    if tr.hyperparameters.POLICY == "autopilot":
        callback.broadcast("message", "Generate evaluation preview...")
        best_val_model = utils.load_model(
            os.path.join(tr.checkpoint_path, best_val_checkpoint),
            tr.loss_fn,
            tr.metric_list,
            tr.custom_objects,
        )
        eval_preview.run(
            best_val_model,
            tr.test_ds.unbatch(),
            tr.log_path,
            tfrec_path=tr.test_data_dir if tr.hyperparameters.MEM_LEN else None,
        )


def tfrecords_path(params: Hyperparameters):
    """Where the tfrecords for this configuration live.

    Multi-frame and memory records go in their own directory named after the window
    shape, so changing seq_len, seq_stride or mem_len can never silently reuse records
    built for a different one.
    """
    if params.RECORDS_DIR:
        return os.path.join(dataset_dir, params.RECORDS_DIR)
    if params.MEM_LEN:
        return os.path.join(dataset_dir, tfrecord_mem.tfrecords_dir_name(params.MEM_LEN))
    if params.SEQ_LEN > 1:
        return os.path.join(
            dataset_dir,
            tfrecord_seq.tfrecords_dir_name(
                params.seq_offsets, params.TRIM_STATIONARY, params.KEEP_STATIONARY
            ),
        )
    return os.path.join(dataset_dir, "tfrecords")


def start_train(
    params: Hyperparameters,
    callback: MyCallback,
    verbose=0,
    no_tf_record=False,
    run_name="openbot",
    name_suffix="",
):
    tr = Training(params)
    tr.dataset_name = run_name
    tr.name_suffix = name_suffix
    if no_tf_record:
        callback.broadcast("message", "Processing data...")
        tr.train_data_dir = os.path.join(dataset_dir, "train_data")
        tr.test_data_dir = os.path.join(dataset_dir, "test_data")
        process_data(tr)
        callback.broadcast("message", "Loading data...")
        load_data(tr, verbose)
    else:
        callback.broadcast("message", "Loading data from tfrecord...")
        records_dir = tfrecords_path(params)
        tr.train_data_dir = os.path.join(records_dir, "train.tfrec")
        tr.test_data_dir = os.path.join(records_dir, "test.tfrec")
        if not os.path.isfile(tr.train_data_dir):
            if params.RECORDS_DIR:
                hint = "check --records_dir"
            elif params.MEM_LEN:
                hint = f"python -m openbot.tfrecord_mem --mem_len {params.MEM_LEN}"
            elif params.SEQ_LEN > 1:
                hint = f"python -m openbot.tfrecord_seq --seq_offsets {params.SEQ_OFFSETS}"
                if params.TRIM_STATIONARY:
                    hint += (
                        f" --trim_stationary --keep_stationary "
                        f"{params.KEEP_STATIONARY}"
                    )
            else:
                hint = "rerun with --create_tf_record"
            raise FileNotFoundError(
                f"No tfrecords at {tr.train_data_dir}. Build them first: {hint}"
            )
        load_tfrecord(tr, verbose)

    visualize_train_data(tr)
    callback.broadcast("preview")
    do_training(tr, callback, verbose)
    do_evaluation(tr, callback, verbose)

    return tr


def create_tfrecord(callback: MyCallback, policy="autopilot", params=None):
    callback.broadcast(
        "message", "Converting data to tfrecord (this may take some time)..."
    )
    # These records come from train_data/test_data, not from a session choice.
    records = (
        tfrecords_path(params)
        if params is not None
        else os.path.join(dataset_dir, "tfrecords")
    )
    with contextlib.suppress(FileNotFoundError):
        os.remove(os.path.join(records, "manifest.txt"))

    if params is not None and params.MEM_LEN:
        out_dir = tfrecords_path(params)
        for split, name in (("train_data", "train.tfrec"), ("test_data", "test.tfrec")):
            tfrecord_mem.convert_dataset(
                os.path.join(dataset_dir, split), out_dir, name, params.MEM_LEN
            )
        return

    if params is not None and params.SEQ_LEN > 1:
        out_dir = tfrecords_path(params)
        for split, name in (("train_data", "train.tfrec"), ("test_data", "test.tfrec")):
            tfrecord_seq.convert_dataset(
                os.path.join(dataset_dir, split),
                out_dir,
                name,
                params.seq_offsets,
                params.TRIM_STATIONARY,
                params.KEEP_STATIONARY,
            )
        return

    tfrecord.convert_dataset(
        os.path.join(dataset_dir, "train_data"),
        os.path.join(dataset_dir, "tfrecords"),
        "train.tfrec",
        policy=policy,
    )
    tfrecord.convert_dataset(
        os.path.join(dataset_dir, "test_data"),
        os.path.join(dataset_dir, "tfrecords"),
        "test.tfrec",
        policy=policy,
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Input Arguments")
    parser.add_argument(
        "--no_tf_record",
        action="store_true",
        help="do not load a tfrecord but a directory of files",
    )
    parser.add_argument(
        "--create_tf_record", action="store_true", help="create a new tfrecord"
    )
    parser.add_argument(
        "--model",
        type=str,
        default="pilot_net",
        choices=[
            "cil_mobile",
            "cil_mobile_fast",
            "cil",
            "pilot_net",
            "pilot_net_seq",
            "donkey_memory",
            "donkey_memory_reverse",
            "cil_mobile_fast_memory",
            "cil_mobile_fast_cat",
            "donkey_rnn",
            "donkey_3d",
        ],
        help="network architecture (default: pilot_net)",
    )
    parser.add_argument(
        "--seq_offsets",
        type=str,
        default=None,
        help="stacked-frame policy: comma separated frame offsets back from the "
        "current frame, starting at 0 (e.g. 0,2,5,12,24). Each step is one recorded "
        "frame, ~33ms. Omit for the single-frame policy",
    )
    parser.add_argument(
        "--seq_len",
        type=int,
        default=None,
        help="stacked-frame policy with uniform spacing: number of frames "
        "(use with --seq_stride instead of --seq_offsets)",
    )
    parser.add_argument(
        "--seq_stride",
        type=int,
        default=None,
        help="stacked-frame policy with uniform spacing: gap between frames",
    )
    parser.add_argument(
        "--trim_stationary",
        action="store_true",
        help="stacked-frame policy: drop leading and trailing stationary runs and "
        "cut interior ones to --keep_stationary frames",
    )
    parser.add_argument(
        "--keep_stationary",
        type=int,
        default=tfrecord_seq.DEFAULT_KEEP_STATIONARY,
        help="frames to keep from an interior stationary run when trimming "
        f"(default: {tfrecord_seq.DEFAULT_KEEP_STATIONARY})",
    )
    parser.add_argument(
        "--mem_len",
        type=int,
        default=None,
        help="memory policy (the donkey_memory models or cil_mobile_fast_memory): number "
        "of previous controls fed back to the model "
        f"(default: {tfrecord_mem.DEFAULT_MEM_LEN})",
    )
    parser.add_argument(
        "--mem_cmd",
        action="store_true",
        help="memory policy (the donkey_memory models): also feed the current-frame "
        "indicator (cmd) into the model",
    )
    parser.add_argument(
        "--color_aug",
        action="store_true",
        help="memory policy (the donkey_memory models): random hue/saturation/brightness/"
        "contrast on the training images, which every other model always gets",
    )
    parser.add_argument(
        "--turn_loss",
        action="store_true",
        help="the donkey_memory models, donkey_rnn and donkey_3d: train on the turn-weighted "
        "autopilot loss (losses.openbot_eq1) instead of donkeycar's mse",
    )
    parser.add_argument(
        "--mem_aug",
        action="store_true",
        help="memory policy (any memory model): zero the memory or offset it at random "
        "in training, so the model relies more on the image",
    )
    parser.add_argument(
        "--steer_only",
        action="store_true",
        help="train steering only: the throttle output stays untrained, drive the model "
        "with the phone's Fixed or Manual throttle (not for memory models or "
        "cil_mobile_fast_cat)",
    )
    parser.add_argument(
        "--turn_floor",
        type=float,
        default=None,
        help="models on the turn-weighted loss: b in the steering weight |steering| + b "
        f"(default {losses.TURN_FLOOR}); larger counts straights more",
    )
    parser.add_argument(
        "--upstream_loss",
        action="store_true",
        help="models on the turn-weighted loss: upstream OpenBot's code loss "
        "(losses.sq_weighted_mse_angle, weight over throttle too) instead of the paper's "
        "Eq. 1 (losses.openbot_eq1); the default before 2026-11-29",
    )
    parser.add_argument(
        "--steer_tol",
        type=float,
        default=None,
        help=f"steering tolerance of the angle/direction metrics (default {metrics.STEER_TOL}, "
        "the paper's); they pick best.tflite and drive --early_stop, not the weights",
    )
    parser.add_argument(
        "--records_dir",
        default=None,
        help="read the tfrecords from this directory (absolute or relative to "
        "dataset/) instead of the default for the configuration; train_fwdbwd.py "
        "uses it for the backward memory records",
    )
    parser.add_argument(
        "--batch_size",
        type=int,
        default=128,
        help="number of training epochs (default: 128)",
    )
    parser.add_argument(
        "--learning_rate",
        type=float,
        default=0.0003,
        help="learning rate (default: 0.0003)",
    )
    parser.add_argument(
        "--num_epochs", type=int, default=100, help="number of epochs (default: 100)"
    )
    parser.add_argument(
        "--early_stop",
        type=int,
        default=0,
        help="stop after this many epochs without a better val paper_metric "
        "(0 = off, train all --num_epochs)",
    )
    parser.add_argument("--batch_norm", action="store_true", help="use batch norm")
    parser.add_argument(
        "--flip_aug",
        action="store_true",
        help="randomly flip images and controls for augmentation",
    )
    parser.add_argument(
        "--cmd_aug",
        action="store_true",
        help="add noise to command input for augmentation",
    )
    parser.add_argument(
        "--tilt_aug",
        action="store_true",
        help="rotate training images by a random angle up to "
        f"{data_augmentation.TILT_MAX_DEG:g} degrees either way (camera roll; a frame "
        "stack turns as one; labels unchanged), any autopilot model",
    )
    parser.add_argument(
        "--resume", action="store_true", help="resume previous training"
    )
    parser.add_argument(
        "--wandb", action="store_true", help="training logs with weights & biases"
    )
    parser.add_argument(
        "--policy",
        type=str,
        default="autopilot",
        choices=["autopilot", "point_goal_nav"],
        help="the type of policy to be trained (default: autopilot)",
    )

    parser.add_argument(
        "--run_name",
        default="openbot",
        help="start of the model folder name (default: openbot)",
    )

    args = parser.parse_args()

    params = Hyperparameters()
    params.MODEL = args.model
    params.POLICY = args.policy
    params.TRAIN_BATCH_SIZE = args.batch_size
    params.TEST_BATCH_SIZE = args.batch_size
    params.LEARNING_RATE = args.learning_rate
    params.NUM_EPOCHS = args.num_epochs
    params.EARLY_STOP = args.early_stop
    params.BATCH_NORM = args.batch_norm
    params.FLIP_AUG = args.flip_aug
    params.CMD_AUG = args.cmd_aug
    params.TILT_AUG = args.tilt_aug
    if args.seq_offsets or args.seq_len:
        try:
            offsets = tfrecord_seq.resolve_offsets(
                args.seq_offsets, args.seq_len, args.seq_stride
            )
        except ValueError as err:
            parser.error(str(err))
        params.SEQ_OFFSETS = tfrecord_seq.offsets_tag(offsets).replace("-", ",")

    params.TRIM_STATIONARY = args.trim_stationary
    params.KEEP_STATIONARY = args.keep_stationary
    params.USE_LAST = args.resume
    params.WANDB = args.wandb
    params.IS_CROP = args.policy == "point_goal_nav"

    is_seq_model = (
        "seq_len" in inspect.signature(getattr(models, params.MODEL)).parameters
    )
    if params.SEQ_LEN > 1 and not is_seq_model:
        parser.error(
            f"stacked frames need --model pilot_net_seq, donkey_rnn or donkey_3d, not {params.MODEL}"
        )
    if params.SEQ_LEN == 1 and is_seq_model:
        parser.error(f"--model {params.MODEL} needs --seq_offsets (or --seq_len)")

    is_mem_model = (
        "mem_len" in inspect.signature(getattr(models, params.MODEL)).parameters
    )
    is_donkey = params.MODEL in DONKEY_MODELS
    if args.mem_len is not None and not is_mem_model:
        parser.error(
            "--mem_len needs a memory model (donkey_memory, donkey_memory_reverse, "
            "cil_mobile_fast_memory), "
            f"not {params.MODEL}"
        )
    if args.mem_cmd and not is_donkey:
        parser.error(
            f"--mem_cmd is for the donkey_memory models, not {params.MODEL}"
            + (" (it always has a cmd input)" if is_mem_model else "")
        )
    if args.color_aug and not is_donkey:
        parser.error(
            f"--color_aug is for the donkey_memory models; {params.MODEL} always gets "
            "colour augmentation"
        )
    if args.turn_loss and params.MODEL not in MSE_MODELS:
        parser.error(
            f"--turn_loss is for the donkey_memory models, donkey_rnn and donkey_3d; "
            f"{params.MODEL} always uses the turn-weighted loss"
        )
    if args.mem_aug and not is_mem_model:
        parser.error(f"--mem_aug needs a memory model, not {params.MODEL}")
    if args.steer_only:
        if is_mem_model:
            # The memory feeds the throttle back in, an untrained one in eval_rollout.
            parser.error(f"--steer_only isn't for memory models like {params.MODEL}")
        if params.MODEL in CAT_MODELS:
            parser.error(f"--steer_only isn't for {params.MODEL} (its loss is ce_angle)")
        if args.policy != "autopilot":
            parser.error("--steer_only is autopilot only")
        params.STEER_ONLY = True
    if is_mem_model:
        if params.SEQ_LEN > 1 or args.trim_stationary:
            parser.error(f"--model {params.MODEL} takes no stacked-frame options")
        if args.policy != "autopilot":
            parser.error(f"--model {params.MODEL} is autopilot only")
        params.MEM_LEN = args.mem_len or tfrecord_mem.DEFAULT_MEM_LEN
        params.MEM_AUG = args.mem_aug
    if is_donkey:
        if args.cmd_aug:
            parser.error(
                f"--model {params.MODEL} is donkeycar's memory model as is: no "
                "--cmd_aug"
            )
        params.MEM_CMD = args.mem_cmd
        params.COLOR_AUG = args.color_aug
        params.TURN_LOSS = args.turn_loss
        # The architecture has no batch norm; keep the model name honest about it.
        params.BATCH_NORM = False
    elif is_mem_model:
        # cil_mobile_fast_memory trains like cil_mobile_fast: cmd input, colour
        # augmentation and the turn-weighted loss, always.
        params.MEM_CMD = params.COLOR_AUG = params.TURN_LOSS = True
    if params.MODEL == "donkey_rnn":
        # donkeycar's layers, no batch norm; mse unless --turn_loss. Colour augmentation
        # comes with the stacked-frame path, as for pilot_net_seq.
        params.TURN_LOSS = args.turn_loss
        params.BATCH_NORM = False
    if params.MODEL == "donkey_3d":
        # donkeycar's 3D CNN: batch norm in its dense layers always, so the name says
        # _bn; mse unless --turn_loss, as donkey_rnn. Colour augmentation comes with the
        # stacked-frame path; --flip_aug and --cmd_aug are opt-in.
        params.TURN_LOSS = args.turn_loss
        params.BATCH_NORM = True

    # The same choice do_training makes for the loss.
    turn_loss = (
        args.policy == "autopilot"
        and params.MODEL not in CAT_MODELS
        and (params.MODEL not in MSE_MODELS or params.TURN_LOSS)
    )
    if args.upstream_loss:
        if not turn_loss:
            parser.error(
                f"--upstream_loss needs the turn-weighted loss, which {params.MODEL} "
                + ("trains on only with --turn_loss" if params.MODEL in MSE_MODELS else "doesn't use")
            )
        params.UPSTREAM_LOSS = True
    if args.steer_tol is not None:
        if args.steer_tol <= 0:
            parser.error("--steer_tol must be > 0")
        params.STEER_TOL = args.steer_tol
    if args.turn_floor is not None:
        if not turn_loss:
            parser.error(
                f"--turn_floor needs the turn-weighted loss, which {params.MODEL} "
                + ("trains on only with --turn_loss" if params.MODEL in MSE_MODELS else "doesn't use")
            )
        if args.turn_floor <= 0:
            parser.error("--turn_floor must be > 0")
        params.TURN_FLOOR = args.turn_floor

    if args.records_dir:
        if args.create_tf_record or args.no_tf_record:
            parser.error("--records_dir reads existing records; build them separately")
        params.RECORDS_DIR = args.records_dir

    # Training into an existing folder mixes two runs' checkpoints and logs, so another
    # run of the same settings (more epochs, say) gets its own, timestamped folder.
    model_dir = os.path.join(models_dir, f"{args.run_name}_{params}")
    name_suffix = ""
    if os.path.isdir(model_dir) and not args.resume:
        name_suffix = time.strftime("_%Y%m%d-%H%M")
        print(f"{model_dir} exists; this run goes to {model_dir}{name_suffix}")

    def broadcast(event, payload=None):
        print()
        print(event, payload)

    event = threading.Event()
    my_callback = MyCallback(broadcast, event)

    if args.create_tf_record:
        create_tfrecord(my_callback, args.policy, params)

    start_train(
        params,
        my_callback,
        verbose=1,
        no_tf_record=args.no_tf_record,
        run_name=args.run_name,
        name_suffix=name_suffix,
    )
