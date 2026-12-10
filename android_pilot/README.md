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
| `inference/` | `Engine` interface, `LiteRtEngine` (CompiledModel, CPU / GPU) |
| `session/` | `AutopilotRunner` (inference thread, who drives), `SessionViewModel` (screen state) |
| `ui/` | Compose screen |
