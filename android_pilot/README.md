# OpenBot Pilot

A small app that drives the robot with the Autopilot Session models on current
runtimes (LiteRT 2.x, later ExecuTorch). Recording, data logging and uploads stay in
the old OpenBot app in `android/`, which keeps TFLite 2.4.0. The two apps install side
by side (`org.openbot.pilot` / `org.openbot`); only one can hold the USB link at a time.

## Build and install

JDK 17, Android SDK platform 37.2 (`sdkmanager "platforms;android-37.2"`):

```bash
cd android_pilot
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk; export PATH=$JAVA_HOME/bin:$PATH
./gradlew assembleDebug     # app/build/outputs/apk/debug/app-debug.apk
./gradlew installDebug      # phone on adb
```

AGP 9.5 / Gradle 9.6 / Compose. The AndroidX libraries need compileSdk 37; targetSdk is 36.
Versions live in `gradle/libs.versions.toml`.

## Serial link

USB to `firmware/openbot_esp32s3` at 115200, the same messages as the old app:

| Message | Meaning |
|---|---|
| `h750` | heartbeat every 250 ms; the firmware stops the car after 750 ms without one |
| `c<steering>,<throttle>` | both in [-255, 255]; throttle scaled by the speed mode (128/192/255) |
| `i1,0` `i0,0` `i0,1` `i0,0,1` | indicator left / off / right / reverse |

It opens the first USB serial device (the T-Display-S3 is `303a:1001`, CDC-ACM). Plugging
the board in offers to open the app, which also grants the USB permission.

## Models

`.tflite` files from `policy/models/` (the web app's Publish), copied to the phone with the
Import button (file picker, e.g. from Downloads) or with

```bash
adb push policy/models/fwd_cil_final.tflite /sdcard/Android/data/org.openbot.pilot/files/models/
```

A forward and a backward model, each a CMDNAV model (`img_input` [1, 96, 256, 3] + `cmd_input`
-> steering, throttle: cil, PilotNet, cat) or a CMDNAV_SEQ frame-stack model (`img_input`
[1, 96, 256, 3 x frames]: donkey_rnn, donkey_3d). Memory models are not supported. Inputs are
found by the `serving_default` signature, so the models need no re-export.

A frame-stack model's offsets come from the `_seq0-3-6` tag in its file name (frames of the 30 fps
recordings, so 0 / 100 / 200 ms back); without the tag, a stride of 2. As in the old app, every
camera frame goes into its own time-stamped history (`model/FrameHistory.kt`) and the stack is
the frame nearest each age, packed oldest first and interleaved per pixel. `./gradlew
testDebugUnitTest` checks that order and the offset parsing.

The model input is made exactly as in the old app (`model/Preprocess.kt`): 1280x720 camera frame,
top 240 rows dropped, scaled by 0.2 with a plain Canvas draw (nearest neighbour), RGB / 255. One
difference is unavoidable: CameraX converts the camera's YUV to RGB itself, where the old app
used RenderScript. Both use the BT.601 formula, but rounding can differ by a level or so.

## Autopilot

The model runs on every frame it keeps up with, autopilot on or off, so the screen shows its
prediction and timing on the bench. With autopilot on (switch or R1) it steers and the throttle
mode sets the throttle: `model`, `fixed` (default 130, L3/R3 in steps of 10, negated backward)
or `manual` (gamepad). Rules as in the old Autopilot Session: the indicator picks the model
(triangle/reverse = backward), every switch stops the car for 500 ms, the throttle is clamped to
>= 0 forward and <= 0 backward, moving the stick takes over until it has been centred for
300 ms, a `steeronly` model gets throttle 0 under `model`. A direction without a model stands
still. The speed mode
is FAST while autopilot is on, so the throttle goes out unscaled.

GPU uses LiteRT's GPU accelerator with the CPU as fallback for any operator the GPU lacks; the
timing on screen is `run` plus reading the output back.

## Logging

The *Logging* switch (or the gamepad's ✕) writes `Documents/OpenBot/pilot_<date>.csv`, next to the
old app's autopilot zips (MediaStore, no storage permission; before Android 10 it goes to
`files/logs/` instead). A row per inferred frame, autopilot on or off, so backends can be timed on
the bench too; the HUD shows `● REC <rows>`. The `#` lines at the top say what ran: phone and SoC,
the backend picked, and each model with the engine it really loaded on, so a GPU/NPU pick that fell
back to the CPU is visible. Per row: frame arrival time, camera frames since the last row (> 1 =
frames dropped while inference was busy), who drove, direction, cmd, model, backend, the times
(`crop_ms` camera thread, `prep_ms` floats/stack, `predict_ms` input write + run + read, `run_ms`
run + read as on screen, `floor_ms`, `total_ms` frame arrival to command), prediction and command,
the obstacle stop and lane state, thermal status and battery temperature (once a second), and the
floor model with the engine it runs on (`floor_model`, `floor_backend`), so the U-Net can be logged
on its own and switched between CPU, GPU and NPU within one log.
`session/RunLog.kt` writes it on its own thread, flushed every second.

```bash
adb pull /sdcard/Documents/OpenBot/ /tmp/openbot && cp /tmp/openbot/pilot_*.csv policy/dataset/pilot_logs/
cd policy && python pilot_log.py --plot     # fps, drop rate, median/p90/p99 times per log, model and backend,
                                            # and a U-Net table: floor_ms, obstacle stops, lane warnings
```

## Obstacle stop

An optional floor model, the U-Net of `policy/pushpush` (`train_unet.py`: the same 256x96 crop in,
other / floor / tape per pixel out), picked under *Obstacle stop* and copied in like the driving
models:

```bash
adb push policy/pushpush/models/unet_fwdbwd/best.tflite /sdcard/Android/data/org.openbot.pilot/files/models/floor_unet_fwdbwd.tflite
```

It runs on every inferred frame, before the driving model. `adas/ObstacleStop` is a port of
`policy/pushpush/stop_check.py`: in the middle 40 % of the columns, the rows of floor or tape in
front of the car before something blocks 6 rows in a row, the 10th percentile over those columns;
below 30 rows for 100 ms it holds, above for 400 ms it lets go. The mode decides what holding does:
`off` nothing, `warn` a yellow OBSTACLE AHEAD, `brake` a red OBSTACLE STOP and every forward
throttle sent becomes 0 (model, takeover and manual driving alike; steering untouched, backing away
allowed). The ESC runs in F/R mode, which has no brake, so when the stop starts while the car
drives forward, `adas/ReverseBrake` sends full reverse for a moment first (*Reverse brake*: that
many ms at full throttle, scaled by the throttle the car drove at; `off` = coast), ending early if
the stop lets go; under manual driving the motor then stays off until the stick moves again. The
model input preview shows the mask, the corridor (white) and the stop line (yellow).

The same mask drives a lane departure warning (`adas/LaneDeparture`, a port of
`policy/pushpush/lane_check.py`, switch *Lane departure warning*): at least 30 tape pixels in the
bottom 16 rows of the middle quarter of the columns (the cyan box) means a lane line is right in
front of the car: a yellow ◀ LANE / LANE ▶ for the side with more tape, held 0.5 s, quiet while any
indicator is on. It only warns.

`./gradlew testDebugUnitTest` checks both rules against the Python on real labels: the fixtures in
`app/src/test/resources/obstacle_stop/` come from `policy/pushpush/make_stop_fixtures.py`. Changing
a constant in `stop_check.py` fails the test until both sides match and the fixtures are rebuilt.

## Gamepad

The old app's GAME drive mode: left stick x steers, right trigger minus left trigger is the
throttle. Square / circle / triangle toggle the left / right / reverse indicator (press the
active one again for off), L3 / R3 lower / raise the speed mode (the fixed throttle while
autopilot is on), R1 toggles autopilot, LB slides the options panel out and in (also the
button at the camera view's top right) for a full camera view in screen recordings. The pad
overlay on the camera view (the old app's GamepadView) lights up whatever is held.

## Code

| Package | |
|---|---|
| `vehicle/` | `SerialLink` (USB), `Vehicle` (protocol, heartbeat, one writer thread), `Control` |
| `input/` | `Gamepad` (axis and button mapping) |
| `camera/` | `CameraSource` (CameraX preview + 1280x720 RGBA analysis frames) |
| `model/` | `Preprocess` (the old app's crop, normalisation, stack packing), `FrameHistory`, `ModelStore` |
| `inference/` | `Engine` interface, `LiteRtEngine` (CompiledModel, CPU / GPU), `FloorEngine` (the floor model) |
| `adas/` | `ObstacleStop` (the stop rule), `ObstacleBrake` (what it does to a command), `ReverseBrake` (the reverse pulse), `LaneDeparture`, `FloorMask` |
| `session/` | `AutopilotRunner` (inference thread, who drives), `SessionViewModel` (screen state), `RunLog` (the Logging switch) |
| `ui/` | Compose screen |
