# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository overview

OpenBot turns smartphones into robot brains. This is a monorepo spanning hardware, firmware, and several independent software stacks that communicate over a serial link (phone <-> MCU) or WiFi (phone <-> controller/policy tooling). There is no single build for "the project" — always work inside the relevant subdirectory, each of which has its own toolchain:

- `android/` — Kotlin/Java Android apps (Gradle). Contains two apps built from one project: the **robot** app (`android/robot`) that runs on the phone mounted on the vehicle, and the **controller** app (`android/controller`) for driving it. Shared code lives in `android/comlib`.
- `android_pilot/` — "OpenBot Pilot", a separate Kotlin/Compose app (own Gradle project, AGP 9.5, Gradle 9.6, compileSdk 37.2) that only drives with the Autopilot Session models on LiteRT 2.x (ExecuTorch planned). The old `android/` app keeps TFLite 2.4.0 untouched and still does recording/logging. Build and protocol notes in its `README.md`. Its Logging switch writes per-frame timing CSVs (`Documents/OpenBot/pilot_<date>.csv`) for comparing models and CPU/GPU/NPU; `policy/pilot_log.py` tabulates them (logs go in `policy/dataset/pilot_logs/`).
- `firmware/openbot/` — Arduino/ESP32 C++ firmware (`openbot.ino`) that bridges the phone and the robot body's motors/sensors over serial. Upstream multi-board sketch; still speaks the old left/right protocol.
- `firmware/openbot_esp32s3/` — our own firmware for the LilyGO T-Display-S3 (steering servo + ESC or H-bridge, optional Xbox controller fallback, screen as turn signals/reverse light). This is the one that matches the current robot app. Pinout and protocol in its `README.md`.
- `policy/` — Python/TensorFlow driving-policy training (imitation learning) plus a `frontend/` (React) and `openbot/server/` for visualizing training in-browser.
- `python/` — embedded-Linux alternative to the phone: runs the driving policy or joystick control directly from a Linux computer with a camera.
- `controller/` — four independent remote-control clients for the robot: `node-js/` (browser, Vite + Express), `web-server/` (cloud/WebRTC variant of the node-js controller), `python/` (keyboard/joystick over the terminal), `flutter/` (mobile controller app for Android/iOS).
- `open-code/` — "Playground" web app (React + Blockly) for building robot instruction programs visually; uses Firebase.
- `body/` — 3D-printable chassis designs and hardware BOMs (no code to build).

Because these stacks are independent, always `cd` into the specific subdirectory before running any build/lint/test command below.

## Commands by component

### Android apps (`android/`)

Primarily built through Android Studio (open the `android/` directory, select the `robot` or `controller` run configuration). From the CLI:

```bash
cd android
./gradlew assembleDebug          # build both apps
./gradlew :robot:assembleDebug   # build just the robot app
./gradlew :controller:assembleDebug
./gradlew checkStyle             # verify Java formatting (google-java-format), cross-platform via JavaExec
./gradlew checkStyleUnix         # same check via utils/checkStyle.sh (Unix only)
./gradlew applyStyle             # auto-fix Java formatting
```

The default `java` on this machine is JDK 27, which Gradle 7.6 can't run on ("Unsupported class file major version 71"). Prefix gradle calls with JDK 17:

```bash
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk; export PATH=$JAVA_HOME/bin:$PATH
```

Compile SDK 33 / target SDK 32, min API 21. Version compatibility issues between Android Studio and AGP are common — see `android/README.md` troubleshooting section if Gradle sync fails.

### Firmware for T-Display-S3 (`firmware/openbot_esp32s3/`)

The active firmware for this robot. Built and flashed with `arduino-cli` (ESP32 core 3.3.x + "GFX Library for Arduino" + "XboxSeriesXControllerESP32_asukiaaa"); the board shows up as `/dev/ttyACM0` and the user is in `uucp`, so flashing works from here:

```bash
arduino-cli compile --upload -p /dev/ttyACM0 \
  --fqbn "esp32:esp32:esp32s3:CDCOnBoot=cdc,USBMode=hwcdc,FlashSize=16M,PSRAM=opi,PartitionScheme=app3M_fat9M_16MB" \
  firmware/openbot_esp32s3
```

`CDCOnBoot=cdc` is required or `Serial` won't reach the USB-C port. To exercise it without the phone, write the protocol messages (`h500`, `c<steering>,<throttle>`, `i...`, `f`) to `/dev/ttyACM0` at 115200 from a short Python script; the screen shows the result, but the user has to look at it. Pins, settings and protocol are documented in `firmware/openbot_esp32s3/README.md` — keep that README in sync when changing pins or messages. Motor driver: `ESC` (default; RC car ESC such as the AJL 6860 RTR on GPIO 1, set to F/R mode) or `HBRIDGE` (GPIO 1/2), selected with `MOTOR_DRIVER`. Optional, off by default: without the phone it can drive from an Xbox controller over BLE (`HAS_GAMEPAD true`, library `XboxSeriesXControllerESP32_asukiaaa`); the phone's heartbeat always takes priority. The user turned it off after the controller wouldn't re-pair with anything while the board was scanning for it. The ESP32-S3 has no Bluetooth Classic, so PlayStation/Switch pads can't connect.

### Firmware, upstream (`firmware/openbot/`)

Edited/flashed via the Arduino IDE, not a CLI build. Before compiling, set the hardware config macro at the top of `openbot.ino` (e.g. `OPENBOT DIY`, `OPENBOT PCB_V2`, `OPENBOT RTR_TT`, `OPENBOT RC_CAR`, `OPENBOT LITE`, `OPENBOT RTR_520`, `OPENBOT MTV`, `DIY_ESP32`) and the relevant feature flags (`HAS_VOLTAGE_DIVIDER`, `HAS_INDICATORS`, `HAS_SPEED_SENSORS_FRONT/BACK`, `HAS_SONAR`, `HAS_BUMPER`, `HAS_OLED`, `HAS_LEDS_*`, `BLUETOOTH`) — disabled features are compiled out to save flash/RAM.

### Policy training (`policy/`)

Requires a conda environment (`environment_linux.yml` / `_mac.yml` / `_win.yml`), not pip alone — the env files handle the TensorFlow/CUDA pinning that plain `pip install` gets wrong.

```bash
cd policy
conda env create -f environment_linux.yml   # once
conda activate openbot
pip install -r requirements.txt
jupyter notebook policy_learning.ipynb       # interactive training/eval
./dev.sh                                     # runs `adev runserver openbot/server` (live-reload training dashboard)
```

**Training runs in the local conda env, never Docker.** This machine is the GPU
box (RTX 3050, NVIDIA driver + CUDA already set up), so training is a direct
`conda activate openbot` + `python -m openbot.train ...` from `policy/` (paths
like `dataset_dir` in `openbot/utils.py` are relative to the working directory):

```bash
cd policy
conda activate openbot
python -m openbot.train --create_tf_record --model pilot_net \
    --batch_size 128 --num_epochs 100 --batch_norm
```

`Dockerfile`, `docker-run-train.sh` and
`TRAINING_ON_PC.md` are leftovers from an earlier setup where training had to be
shipped from a laptop without a GPU. Don't suggest them. Those runs also left
root-owned files behind in `policy/dataset` and `policy/models` (the container
ran as root through a bind mount); a `PermissionError` while writing
`matched_frame_ctrl.txt` or `train_preview.png` means another one surfaced, and
the fix is `sudo chown -R sim:sim policy/dataset policy/models`.

**Autopilot loss: OpenBot's turn-weighted idea, written for steering and throttle.**
Labels are `(steering, throttle)` / 255. `losses.turn_weighted` (the default since
2026-12-06) is OpenBot's idea - weight each frame by how hard it turns, plus a plain MSE on
the whole action so throttle is learned on every frame - expressed directly in steering and
throttle, with no left/right inside: per frame, `w = |s| + b`,
`loss = w^2 * ds^2 + (ds^2 + dt^2) / 2`, b = `--turn_floor` (default 0.05; folder gets
`_floor<F>`, web app field "Turn floor"). It is the same formula as the paper's Eq. 1
(with |s| so left and right turns count the same). The user wants OpenBot's ideas rewritten
cleanly for the Ackermann car like this, not upstream code run behind a (left, right)
conversion. `--upstream_loss` (`losses.upstream_loss`, folder gets `_upstreamloss`, web app
tick box) keeps upstream's `sq_weighted_mse_angle` line for line on labels converted to
(left, right) (left = t + s, right = t - s): weight `|angle + 0.05|` over both terms, and
the angle MSE is a batch mean. **Every model trained before 2026-12-06 used that upstream
loss** (its folder names have no tag), so loss values before and after aren't comparable;
from 2026-10-04 to 2026-11-21 (`e03f2c11`) a third, per-sample left/right variant was used.
Both apply only to the turn-weighted models (`--turn_floor` and `--upstream_loss` are refused
for `cil_mobile_fast_cat` and for MSE models without `--turn_loss`); `--upstream_loss` takes no `--turn_floor`.
`best.tflite` (= `best-val`) is the lowest val loss. On 2026-11-29/30 (`f1614d6b`) the
paper's checkpoint choice (best average of the angle and direction metrics) was tried and
reverted: it picked the untrained epoch 0, because a model that always predicts 0 steering
scores higher on it than a trained cil on our straight-heavy data. Models from those two days
have `best-valloss.tflite` beside `best.tflite`.

**Memory model (`--model donkey_memory`).** donkeycar's memory pilot: one image plus
the last `--mem_len` (default 3) predicted `(steering, throttle)` pairs. `--mem_cmd` adds
the indicator, wired like `cil_mobile_fast` (own 16-16 MLP fused after the Dense(100), raw
cmd again before the heads) - fed in raw beside the 8000 flattened image features it was
barely used. `--color_aug` opts into the colour jitter every other model always gets (they
reject the flag). Plain MSE (`--turn_loss` switches to `losses.turn_weighted`); `--flip_aug` opt-in (the
memory's steering is mirrored too, `flip_sample_mem`), no cmd aug. Records live in `dataset/tfrecords_mem<N>/`,
shared by runs with and without `--mem_cmd`, so rebuild them after any data change
(`train_fwdbwd.py` does that for the fwdbwd data; `--create_tf_record` for `train_data`). That path only *reads* `matched_frame_ctrl_cmd_processed.txt` and never runs
`associate_frames`, so freshly recorded sessions must be matched first
(`associate_frames.match_frame_ctrl_input(<split dir>, [<dataset>], 1e3)`); a session with
an empty `ctrlLog.txt` makes that raise, park it instead. Its val metrics are teacher-forced
(recorded memory, ~the answer) and flatter it: judge it by the closed-loop
`logs/eval_rollout.png` and on the robot. Phone side: `tflite/AutopilotMem` and the
"Autopilot Memory" screen, model type `CMDNAV_MEM` (inputs found by name).

**Memory augmentation (`--mem_aug`, any memory model, opt-in).** Against the memory
shortcut (the recorded last steering is ~the answer, so the image path barely trains):
`data_augmentation.augment_mem` zeroes the whole memory with p 0.3 (the phone's start state),
otherwise adds one random offset to all its steerings (sd 0.1) and one to all its throttles
(sd 0.05), plus per-value jitter 0.02 - one offset because a driving model's own error is a
bias, not noise. Training samples only, after the flip; labels and val untouched, so expect a
higher train loss and judge it closed loop. Constants at the top of the function's block.
Model folders get `_memaug`.

**Reverse donkey (`--model donkey_memory_reverse`).** A separate copy of `donkey_memory` whose
throttle head is tanh instead of sigmoid, so it can reverse; kept apart so `donkey_memory` stays
donkeycar's. `train.DONKEY_MODELS` makes it train exactly like donkey_memory (no BN, plain MSE,
`--mem_cmd`/`--color_aug`/`--turn_loss`/`--flip_aug` opt-in, no cmd aug). For the Autopilot Session backward
model: `train_fwdbwd.py bwd --model donkey_memory_reverse` (bwd memory records, `--color_aug`);
on the phone a `CMDNAV_MEM` model in the backward spinner.

**donkey rnn (`--model donkey_rnn`).** donkeycar's `rnn_lstm` pilot: the same small CNN on
every frame of a stack (TimeDistributed, 100 features per frame), two LSTM(128), Dense
128-64-10, linear output. Input is the seq records' channel stack `(h, w, 3 * seq_len)`,
oldest first, unstacked inside the model, so `tfrecord_seq`, `augment_img_seq`, `--flip_aug`
and the phone's `AutopilotSeq`/"Autopilot Seq" screen (CMDNAV_SEQ, offsets read from `_seq<tags>`
in the file name) take it unchanged. cmd as in cil_mobile_fast: 16-16 MLP fused after the
LSTMs, raw cmd before each later layer. In `train.MSE_MODELS`: no BN, plain MSE unless
`--turn_loss`; colour aug always (the seq path). TFLite's own LSTM op keeps its state between
`invoke()` calls (the phone carried it from frame to frame, matching Keras only on the first
call), so `utils.generate_tflite` exports any model with an LSTM layer **unrolled**: plain ops,
no state, same weights (everything else still converts from the saved model). `.tflite` files
exported before 2026-11-13 have the bug; `python check_tflite.py --export <folder>` re-exports. `train_fwdbwd.py fwd|bwd --model donkey_rnn`
(`--seq_offsets`, default `0,3,6`) builds `dataset/tfrecords_seq<offsets>/` fwd and
`dataset/tfrecords_bwd_seq<offsets>/` bwd, the latter with windows cut at gaps > 0.5 s
(`tfrecord_seq.convert_dataset(max_gap_s=...)`, timestamps from the folder's `rgbFrames.txt`), as a
bwd folder holds several reverses. No memory, so its val metrics aren't teacher-forced. On the
phone it drives from the Autopilot Seq screen or either direction of the Autopilot Session screen,
which keeps a `FrameHistory` per `CMDNAV_SEQ` model, fed every camera frame on the camera thread.

**donkey 3d (`--model donkey_3d`).** donkeycar's `Keras3D_CNN` (`build_3d_cnn`): four 3D
convs (16/32/64/128, kernel 3x3x3, first spatial stride 3) each with a 2x2 spatial max pool,
then Dense 256-BN-relu-dropout 0.5 twice; then cil_mobile_fast's cmd head (16-16 cmd MLP fused
with the image features, Dense 64 twice with raw cmd before each, linear output). Same seq
records, `--seq_offsets`, augmentation and phone path as donkey_rnn (CMDNAV_SEQ, AutopilotSeq,
`_seq<tags>` in the file name). In `train.MSE_MODELS`: plain MSE unless `--turn_loss`; batch norm
always (name gets `_bn`). The phone's TFLite is 2.4.0, which has **no CONV_3D or 3D pooling
kernel**, so `models.donkey_3d` writes each Conv3D as its exact 2D equivalent: one shared Conv2D
over each frame stacked with its two neighbours (zero frames at the ends, Conv3D's "same"
padding), and the pool as MaxPooling2D per frame - verified equal to real Conv3D layers with the
same weights (max difference 5e-7). Never use `tf.keras.layers.Conv3D`/`MaxPooling3D` (or other
ops newer than TFLite 2.4) in a model meant for the phone without upgrading
`android/robot/build.gradle`'s tensorflow-lite.

**cil memory model (`--model cil_mobile_fast_memory`).** cil_mobile_fast (same CNN, cmd
MLP, raw cmd before the later layers, linear output so it can reverse) plus donkey_memory's
memory branch fused beside the cmd MLP and image features. Unlike donkey_memory it trains like
cil_mobile_fast: BN, colour aug, cmd and the turn-weighted loss always on (`--mem_cmd`,
`--color_aug`, `--turn_loss` are refused), and `--flip_aug` is allowed because
`data_augmentation.flip_sample_mem` negates the memory's steering on the same coin. Trainable
for either Autopilot Session direction: `train_fwdbwd.py fwd|bwd --model cil_mobile_fast_memory`.
fwd shares `tfrecords_mem<N>/` with donkey_memory; bwd builds `dataset/tfrecords_bwd_mem<N>/`
(windows cut at gaps > 0.5 s, `split_direction.MAX_GAP_S`, as a recording's reverses share one
folder) and passes it with `openbot.train --records_dir`. On the phone it is a `CMDNAV_MEM`
model; `AutopilotSessionFragment` takes a `CMDNAV`, `CMDNAV_MEM` or `CMDNAV_SEQ` model in either
direction (a memory per direction for memory models), and both it and
`AutopilotMemFragment` clamp throttle to >= 0 forward (<= 0 backward), since its output is
linear. Same caveat: judge it closed loop.

**cil categorical model (`--model cil_mobile_fast_cat`).** cil_mobile_fast with steering as
classes (donkeycar's `KerasCategorical` idea, against the regressed steering settling between
a turn and straight ahead): its `Dense(2)` becomes a softmax over `models.STEER_BINS` (21,
centres over [-1, 1]) plus a linear throttle (so it can reverse). `models.SteeringDecode`
turns the bins into one steering value in the graph (probability-weighted mean of the argmax
bin and its two neighbours). The Keras output is `(steering, throttle, 21 probabilities)`:
columns 0-1 feed the usual metrics and previews (`metrics.mean_absolute_error` replaces Keras's
for it, as the output is wider than the labels), and `losses.ce_angle` trains on the
probabilities - the steering label made a Gaussian over the bins (`STEER_SIGMA_BINS` 1),
cross-entropy, plus `CAT_THROTTLE_WEIGHT` (10) x squared throttle error. **No turn weight**,
as donkeycar: the first run kept cil's per-sample w^2 of the time (1,700x more for a hard turn than for straight)
and never predicted the straight bins. Same records and options as cil_mobile_fast (BN, colour aug, `--flip_aug`;
`train_fwdbwd.py fwd|bwd --model cil_mobile_fast_cat`). `utils.generate_tflite` exports only
the first two columns, so on the phone it is a plain `CMDNAV` model, no Android change.
`SteeringDecode` is registered with Keras; anything that loads a checkpoint must import
`openbot.models` first. Argmax can tip between two far-apart bins when they are near-equal,
so `check_tflite` leaves frames whose top two bins are within `TIE_MARGIN` (0.02) out of
`match` and reports them. The same ties can make it jump frame to frame on the car.

**Steering only (`--steer_only`).** For `cil_mobile_fast`, `pilot_net`, `donkey_rnn` and
`donkey_3d` (refused for memory models, whose memory holds throttle, and for
`cil_mobile_fast_cat`). `losses.steer_only` wraps whichever loss the model would use: the
throttle label is replaced by the stop-gradient prediction, so the throttle error and gradient
are 0 and the steering term (and the turn weight) is untouched. val_loss, best-val and early
stopping follow steering only; Keras's `mean_absolute_error` still averages in the untrained
throttle, so compare by the angle metrics. Folder gets `_steeronly`, the web app's publish keeps
it in the phone file name, and the Autopilot Session screen sends throttle 0 for a `steeronly`
model on Model throttle (a toast says to pick Fixed or Manual). Same records, no export or
Android model change. The ablation it is for: same model and sessions with and without it,
compared on the car at Fixed throttle.

**Dataset layout.** The current models are the Autopilot Session pair, and their data lives
in `dataset/fwdbwd/`, not in `train_data/test_data`: recordings go into `fwdbwd/inbox/`,
`python split_direction.py` turns them into a numbered session
(`raw/session_<N>/`, `{train,test}/{fwd,bwd}/session_<N>/`, random per-recording test split),
and `python train_fwdbwd.py fwd|bwd [--sessions 1 3]` builds the records for that choice
(`tfrecords_mem3/` fwd memory, `tfrecords_fwd/` fwd single-frame, `tfrecords/` bwd, each with a
`manifest.txt`) and runs
`openbot.train`. The user-facing how-to is `policy/FWDBWD.md`. `openbot.train` takes
`--run_name` (model folder prefix; `train_fwdbwd.py` uses `fwd_s1-2-3` style names) and
`--early_stop N` (stop after N epochs without a better val loss; off by default, `train_fwdbwd.py`
passes 20; `best.tflite` is the best-val checkpoint either way), copies
the records' `manifest.txt` into the model folder as `data_manifest.txt`, and when the
model folder already exists (and no `--resume`) trains into `<name>_<YYYYMMDD-HHMM>` instead;
`--resume` continues only the plain-named folder. `dataset/train_data/test_data` hold only a
`README.txt` (it stops `openbot/__init__.py` creating `my_dataset_*` placeholders); the old
`--create_tf_record` path still builds from them and deletes the manifest. The indicator sets
(`indicator_training`, `indicator_data_session_2`) are another session on another track and
`my_dataset_1/2` are older still; all are parked in `_other_sessions/` and not trained on.
On 2026-11-16 the robot got a new base (camera tilted a little up at the front): all data
recorded before, `fwdbwd/` sessions 1-11 and `_other_sessions/` included, moved to
`dataset/_archive/old_base_2026-11-16/`, and `fwdbwd/` restarted at session 1. Models
from before then were trained on the old camera angle.
Autopilot Session logs (the screen's Logging switch, `autopilot_<date>.zip` with
`sensor_data/autopilotLog.txt`: per frame who drove - model/human/pause/none - and the model's
prediction) go in `dataset/fwdbwd/autopilot_runs/`; `python autopilot_log.py report` scores
them (takeovers per minute, `autopilot_report.png`) and `extract` turns the trimmed human
takeovers into an inbox recording, writing its own ctrlLog from autopilotLog (the phone's
holds the models' commands and is timestamped late). `split_direction.py` parks a raw run in
`parked/autopilot/`. `make_forward_only.py` sets every cmd to 0 - never run it on indicator data. `python check_tflite.py <model folders>` feeds real test frames to every `.tflite` in a folder
one after another, as the phone does, and checks each against its Keras checkpoint (`match`)
and that nothing carries over between calls (`stateless`); `train.py` runs it on `best.tflite`
at the end of every run. `policy/EXPERIMENTS.md` logs every dataset and trained model (models/ and
dataset/ are gitignored); add an entry for each new run.

**fwdbwd web app.** `python -m openbot.server` (or `./dev.sh`) serves it at `/`:
`openbot/server/fwdbwd.py` (aiohttp, registered in `server/main.py` before `init_api` so its
`/` and `POST /upload` win) and `openbot/server/fwdbwd_web/` (plain ES modules, no build
step). Phone uploads go to `dataset/fwdbwd/inbox/` (`autopilot_*` to `autopilot_runs/`; a
setting sends them to the old `dataset/uploaded/`). Everything that changes data or trains
runs the existing scripts as detached jobs (own session, log and exit code in
`dataset/fwdbwd/.webapp/jobs/`), so a server restart never kills a training run; exclusive
jobs (training, a real split) queue one at a time. Model choices and flags come from
`train_fwdbwd.MODELS` / `train_both.MODELS`; keep `fwdbwd.OPTIONS` in step with the flags
`train.py` accepts per model. Publish copies a checkpoint to `models/<name>.tflite`
(`models/.published.json` remembers the source). Delete (model page, or tick folders on Models) moves a
model folder to `models/.trash/`, hidden from the list; refused while it is published or a job uses it. The old prebuilt trainer UI
(`openbot_frontend` pip package) is at `/legacy/`.

`policy/frontend` is a separate CRA app (own `package.json`): `npm start`, `npm run build`, `npm test` inside `policy/frontend`. It is the source of the old UI only.

### Embedded-Linux control (`python/`)

```bash
cd python
pip install -r requirements.txt
python run.py --mode debug --dataset_path tests/test_data/logs1 --policy_path <path>   # replay a policy against recorded data, no camera/joystick needed
python run.py --mode inference --policy_path <path> --inference_backend tf   # live camera + policy
python run.py --mode joystick --control_mode dual                            # manual driving / data collection
pytest tests/                                # run all tests
pytest tests/test_infer.py                   # run a single test file
```

`--mode debug` is the fast way to exercise the policy-inference code path without hardware. `tests/` includes a `get_test_data.sh` helper for fetching fixture data/models used by the test suite (test_data, test_models for tf/tflite/openvino).

### Controllers (`controller/`)

Each has its own toolchain:

```bash
cd controller/node-js
npm install
npm start          # runs server + Vite client together (run-p dev:server dev:start-client)
npm run lint        # eslint --fix on server/*.js and client/*.js
npm test            # node --test

cd controller/web-server
npm install
npm start          # server + client via run-p

cd controller/flutter
flutter pub get
flutter run

cd controller/python
pip install -r requirements.txt
python keyboard-pygame.py   # or keyboard-click.py
```

### Playground (`open-code/`)

CRA app; requires Firebase project setup first (`open-code/src/services/README.md`).

```bash
cd open-code
npm install   # or yarn install
npm start
npm test
npm run build
```

## Architecture notes

**Data flow across stacks.** The robot app (`android/robot`) talks to the firmware (`firmware/openbot/openbot.ino`) over a serial (or Bluetooth, ESP32 boards only) link using a simple text protocol: driving commands and indicator state go one way, wheel-tick/voltage/sonar sensor readings come back. The same firmware protocol is what `python/joystick.py` and `python/realsense.py` speak when the embedded-Linux stack (`python/`) is used instead of a phone — so changes to the serial protocol need to stay in sync across `firmware/openbot/openbot.ino`, the Android robot app's serial-handling code, and `python/`.

**Two families of "controller".** Don't confuse `android/controller` (a native Android/companion-app controller, part of the Gradle multi-project build) with `controller/` at the repo root (four standalone web/desktop/mobile controller clients: node-js, web-server, python, flutter). They serve the same purpose (drive the robot remotely) but are unrelated codebases.

**Policy training vs. on-device inference.** `policy/` is where models are trained (TensorFlow, `policy/openbot/train.py`, driven from `policy_learning.ipynb`); the resulting model gets exported (e.g. `python/export_openvino.py`) and consumed either by the Android robot app (on-phone inference) or by `python/infer.py` (on-Linux inference via `run.py --mode inference`, selectable backend: `tf`, `tflite`, `openvino`). Data collected in joystick mode (`run.py --mode joystick` or the Android app's data-collection mode) is the training data format `policy/` expects.

**Android layouts are duplicated for landscape.** `android/robot/src/main/res/layout-land/`
holds landscape variants of 12 layouts (`fragment_autopilot`, `fragment_autopilot_session`, `fragment_free_roam`,
`fragment_logger`, `fragment_object_nav`, `fragment_robot_info`,
`fragment_controller_mapping`, `fragment_edit_profile`, `fragment_blockly_executing`,
`fragment_bar_code_scanner`, `dialog_sensors`, `layout_bottom_sheet`). A view added to
only one variant makes view binding generate the field as `@Nullable` instead of
`@NonNull`, so it compiles and runs in one orientation and NPEs on rotation. Always add
a new view to both files, then confirm the field is `@NonNull` in the generated binding
(`robot/build/.../FragmentXBinding.java`). Note the two variants can differ
structurally - the landscape autopilot sheet is 400dp pinned to `end`, so a top-center
overlay that works in portrait lands behind it.

**Localization convention.** Every README, CONTRIBUTING, and DISCLAIMER file exists in multiple language variants (`.de-DE.md`, `.es-ES.md`, `.fr-FR.md`, `.ko-KR.md`, `.zh-CN.md`) alongside the English original. When updating docs, the English file is the source of truth; translations are maintained separately and are not expected to be updated in the same change.

**Driving control is Ackermann-style (steering + throttle), not differential (left/right).** `android/robot/src/main/java/org/openbot/vehicle/Control.java` and `Vehicle.java` represent commands as a `steering`/`throttle` pair in raw device units `[-255, 255]` (`Control.MAX`), not as independent left/right wheel speeds. `Control.fromLeftRight(left, right)` is the conversion point for callers that still produce a normalized differential-drive pair (TFLite models, the object tracker, phone/web controllers) — it maps `(left, right)` in `[-1, 1]` to `(steering, throttle)`. `Vehicle.getLeftSpeed()/getRightSpeed()` no longer exist; use `getSteering()`/`getThrottle()`. The serial protocol to the firmware changed accordingly: `sendControl()` now sends `c<steering>,<throttle>\n` instead of `c<left>,<right>\n`. `firmware/openbot_esp32s3/` parses this format; `firmware/openbot/openbot.ino` still parses `c<left>,<right>` and would misread it. Keep `python/` in sync too if it speaks the same protocol.

**Indicator values: -1 left, 0 off, 1 right, 2 reverse.** (`Enums.VehicleIndicator`; an earlier test build used 1 = reverse — that is gone, but the `*.with_reverse` label backups of sessions recorded before 2026-09-26 (`my_dataset_1/2`) still carry it.) `Vehicle.setIndicator()` sends them as `i1,0`, `i0,0`, `i0,1` and `i0,0,1`; the third field of `i<left>,<right>[,<reverse>]` is optional, so two-field messages still work. The indicator value is also the model's `cmd` input (`tflite/Autopilot*.java`) and is logged to `indicatorLog.txt` as the training `cmd`, so reverse shows up as `cmd 2`. In `policy/openbot/data_augmentation.py`, `flip_sample` mirrors only ±1 and leaves 0 and 2 alone, and `augment_cmd` only touches 0, so both are safe on reverse (`cmd 2`) data. The backward model of the Autopilot Session screen is trained on `cmd 2`, because that is what the phone feeds it while reversing. On the gamepad the indicators toggle like a car stalk (`ControlsFragment.toggleIndicatorButton`): square = left, circle = right, triangle = reverse; pressing the active one again turns it off. The phone/web controller apps still use their left/right/stop commands.

When chaging code, remember to show me first.
