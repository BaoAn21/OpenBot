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

## Gamepad

The old app's GAME drive mode: left stick x steers, right trigger minus left trigger is the
throttle. Square / circle / triangle toggle the left / right / reverse indicator (press the
active one again for off), L3 / R3 lower / raise the speed mode.

## Code

| Package | |
|---|---|
| `vehicle/` | `SerialLink` (USB), `Vehicle` (protocol, heartbeat, one writer thread), `Control` |
| `input/` | `Gamepad` (axis and button mapping) |
| `session/` | `SessionViewModel` (owns link and vehicle, screen state) |
| `ui/` | Compose screen |
