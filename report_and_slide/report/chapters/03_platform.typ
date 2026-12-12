#import "../template.typ": ai-added, ai-inline, docx-note
#import "../figures/app_diagrams.typ": frame-history
#import "../figures/system_architecture.typ": system-architecture

= Smartphone-Based Vehicle Platform <ch:platform>

== Introduction <sec:platform-intro>
This chapter describes the vehicle platform developed in this thesis: an RC car whose
electronics were replaced so that it can be driven by a smartphone, the firmware of its
microcontroller, the Android application on the phone, and the web application on the
training computer that manages data, training and models. Together, these components form
the system on which the driving policies of @ch:learning are trained and evaluated.

The system consists of four parts, connected as follows:

- The *smartphone* is the only sensor and the only computer on the vehicle. It captures the
  camera images, runs the driving policy with TensorFlow Lite, records driving data, and
  sends steering and throttle commands to the microcontroller over a USB-C cable.
- The *microcontroller* (an ESP32-S3 board) converts these commands into the pulse signals
  of the steering servo and the electronic speed controller (ESC), stops the car if the
  link to the phone is lost, and shows the car's state on a rear-facing display.
- The *vehicle*, a modified 1:14-scale RC car (@fig:car), provides the chassis, the drive
  motor, the ESC, the steering servo and the battery.
- The *training computer* receives the recordings from the phone over the local network,
  builds the training data, trains the models on a GPU and publishes the trained models,
  which the phone downloads automatically.

The four parts and the data flow between them are summarised in @fig:architecture.

#figure(
  system-architecture,
  caption: [System architecture of the platform. On the phone, each camera frame is cropped,
    scaled and passed to the driving model; the resulting steering and throttle are sent to
    the microcontroller over USB-C as drive (`c`), indicator (`i`) and heartbeat (`h`)
    messages. Recordings are uploaded to the training computer over the local network, and
    trained models are published back to the phone.],
) <fig:architecture>

@sec:requirements states the requirements that guided the design. @sec:hardware describes
the vehicle hardware: the base vehicle, the modifications made to it and the control
electronics. @sec:firmware describes the firmware of the microcontroller and its serial
protocol. @sec:android describes the Android application and @sec:webapp the web application. The
source code of the platform is available at `https://github.com/BaoAn21/OpenBot`, a fork of
the OpenBot repository @muller2021openbot. @sec:platform-summary summarises the chapter.

#figure(
  grid(
    columns: 2,
    gutter: 8pt,
    image("../figures/car_front.jpg"),
    image("../figures/car_rear.jpg"),
    [(a) Front view], [(b) Top rear three-quarter view],
  ),
  caption: [The final RC car],
) <fig:car>

== Design Requirements <sec:requirements>
The design of the platform was guided by the following requirements, derived from the
objectives of @sec:objectives:

- *R1 – Phone-only sensing and computation.* All perception and all inference run on the
  phone; the vehicle adds no camera and no computer.
- *R2 – Ackermann steering with forward and reverse.* The vehicle is a car with a steering
  servo and a single drive motor, and it must be able to reverse immediately on command,
  without the braking phase of typical hobby ESCs.
- *R3 – Controllable indoor speed.* The vehicle must drive slowly enough to be controlled on
  an indoor track, yet move with even the smallest throttle command.
- *R4 – Safety.* The car must stop when the phone application crashes, the cable is
  disconnected or the link is lost for any other reason.
- *R5 – Compatibility with OpenBot.* The phone application, its data format and its
  training pipeline should be reused as far as possible, so that the work can concentrate
  on what the vehicle and the task require.
- *R6 – Reproducibility.* Mechanical parts should be printable from CAD files, and the
  firmware and the application should be buildable from the command line.

The sections below refer to these requirements where they determine a design decision.

== Vehicle Hardware <sec:hardware>

=== Base Vehicle <sec:base-car>
The platform is a WLtoys 144001 (@fig:wltoys), a 1:14-scale four-wheel-drive RC car with a
brushed DC motor. The original car is controlled by its 2.4 GHz handheld transmitter through
an integrated receiver board, which offers no interface for an external controller. In
addition, its 5-wire steering servo cannot be controlled by an external signal.

#figure(
  image("../figures/wltoys_car.jpg", width: 50%),
  caption: [The WLtoys 144001.],
) <fig:wltoys>

The WLtoys 144001 is built as a high-speed car, and at its full speed it cannot be driven
safely on an indoor track. Its speed was therefore tuned down for this project
(requirement R3): the firmware converts the throttle command into a narrow band
of pulse widths close to neutral, so that even full throttle stays at a speed that can be
controlled indoors (@sec:fw-actuators). With this limit, the car drives at full throttle at
roughly the pace of a person jogging slowly, and one charge of its battery lasts about 40
minutes of driving; both values are estimates from using the car, not measurements.

=== Electronic Speed Controller <sec:mods>
The original receiver/ESC board was replaced by a standalone Hobbywing brushed ESC
(@fig:esc), which
accepts the standard 50 Hz RC servo signal (1000–2000 µs, 1500 µs = neutral) and can
therefore be driven directly by a microcontroller pin. It has two wires that power the
motor, two wires for the battery, a built-in battery eliminator circuit (BEC) with a 6 V
output, which can power the steering servo, a power switch, and a signal wire that is
connected to the microcontroller. It supports LiPo and NiMH batteries. The ESC has three
running modes:

- *F/B/R (forward, brake, reverse).* When a reverse signal is applied, the ESC brakes first
  and only then drives in reverse.
- *F/B (forward, brake).* The ESC drives forward and brakes, but does not reverse.
- *F/R (forward, reverse).* Normal forward and reverse driving. This is the mode used in
  this project (requirement R2).

#figure(
  image("../figures/hobbywing_esc.jpg", height: 4.2cm),
  caption: [Brushed ESC.],
) <fig:esc>

The motor and the battery are plugged into the power leads of the ESC, and its signal lead
normally goes to an RC receiver (@fig:esc-connection). In this project the microcontroller
takes the place of the receiver (@sec:electronics).

#figure(
  image("../figures/ESC-connection.png", width: 90%),
  caption: [Connection of the brushed ESC to the motor, the battery and an RC receiver.],
) <fig:esc-connection>

=== Steering <sec:steering>
On the stock car the steering servo is driven directly by the receiver board, so it does
not accept a standard servo signal and had to be replaced together with that board. It was replaced by a JX PDI-1181MG, a standard three-wire metal-gear servo (@fig:servo), which is controlled by the
same 50 Hz pulse signal as the ESC. The servo had to be calibrated on the car before use;
the calibration values are given in @tab:fw-calibration. The ESC and the steering servo were
then installed on the chassis (@fig:assembly-car).

#figure(
  image("../figures/servo_RC.jpg", height: 4.2cm),
  caption: [Steering servo.],
) <fig:servo>

#figure(
  image("../figures/assembly_car.jpg", width: 75%),
  caption: [The chassis with the ESC and the steering servo installed.],
) <fig:assembly-car>

=== 3D-Printed Parts <sec:printed>
The car's body shell was removed and replaced by 3D-printed parts that carry all added
components (@fig:assembly). The parts were designed with build123d, a Python library for
code-based CAD modelling, and exported with the cadgen tool (requirement R6).
The CAD files were then sent to a 3D printing service. The individual parts
(@fig:printed-parts) are the following:

- *Mounting plate.* A flat plate that replaces the body shell and on which all other parts
  sit. It is based on the DonkeyCar design, adjusted for different screws and mounting
  components.
- *Front and rear adapters.* They fasten the plate to the chassis at the original body
  mounts, so that the car itself needed no further modification. They are also based on
  the DonkeyCar design, with some adjustments.
- *Phone clamp base.* It carries the phone clamp, which holds the phone upright at the
  front so that its camera looks along the direction of travel.
- *Display stand.* An inclined stand for the microcontroller, which tilts its display
  towards the rear of the car.
- *Case.* A two-part case that encloses the microcontroller.

#figure(
  grid(
    columns: 2,
    gutter: 8pt,
    image("../figures/full_assembly_iso.jpg"),
    image("../figures/full_assembly_side.jpg"),
    [(a) Isometric view], [(b) Side view],
  ),
  caption: [CAD model of the 3D-printed mounting assembly with the phone and the
    microcontroller case in place.],
) <fig:assembly>

#figure(
  grid(
    columns: 3,
    gutter: 6pt,
    image("../figures/plate.jpg"),
    image("../figures/front_adapter.jpg"),
    image("../figures/rear_adapter.jpg"),
    [(a) Mounting plate], [(b) Front adapter], [(c) Rear adapter],
    image("../figures/phone_clamp_base.jpg"),
    image("../figures/display_stand.jpg"),
    image("../figures/tdisplay_case_bottom.jpg"),
    [(d) Phone clamp base], [(e) Display stand], [(f) Case, bottom],
  ),
  caption: [3D-printed parts.],
) <fig:printed-parts>

=== Microcontroller and Wiring <sec:electronics>
A LilyGO T-Display-S3 (@fig:tdisplay, @fig:lilygo), an ESP32-S3 development board with a
built-in 1.9-inch LCD display, connects the phone to the actuators. The phone powers the
board and exchanges serial messages with it over a single USB-C cable. The board generates
the PWM signals for the ESC (GPIO 1) and the steering servo (GPIO 10), while the drive
battery powers the ESC and, through its BEC, the servo; all grounds are shared
(@fig:wiring). The display faces backwards and acts as the car's turn signals and reverse
light (@fig:car-rear).

#figure(
  grid(
    columns: 2,
    gutter: 8pt,
    image("../figures/t_display_s3_board.jpg"),
    image("../figures/t_display_s3_board_screen.jpg"),
    [(a) Component side], [(b) Display side],
  ),
  caption: [The LilyGO T-Display-S3 development board (CAD model).],
) <fig:tdisplay>

#figure(
  placement: auto,
  grid(
    columns: (32%, 62%),
    gutter: 12pt,
    align: horizon,
    image("../figures/lilygo.jpg"),
    image("../figures/LILYGO-T-DISPLAY-S3_4_pinmap.webp"),
    [(a) Front and back], [(b) Pin map],
  ),
  caption: [The LilyGO T-Display-S3 development board (manufacturer's images).],
) <fig:lilygo>

#figure(
  image("../figures/car_back.jpg", width: 45%),
  caption: [Rear view of the car and the microcontroller's display],
) <fig:car-rear>

#figure(
  image("../figures/wiring.png", width: 90%),
  caption: [Wiring of the control electronics. The phone powers the T-Display-S3 (labelled
    ESP32) and exchanges serial messages with it over USB-C. GPIO 1 carries the throttle
    signal to the ESC and GPIO 10 the steering signal to the servo. The battery powers the
    ESC, whose 6 V BEC output powers the servo, and all grounds are connected.],
) <fig:wiring>

=== Smartphone <sec:phone>
The phone used throughout this work is a Xiaomi 14T (@tab:phone). Its system-on-chip, the
MediaTek Dimensity 8300-Ultra, combines an eight-core CPU with a GPU and a neural processing
unit, the MediaTek NPU 780 @xiaomi14t_specs, which MediaTek describes as its AI processor for
running neural networks on the phone @mediatek_d8300. The driving models of @ch:evaluation
run on the CPU (@sec:deployment); the application of @ch:extensions can also run them on the
GPU or the NPU (@sec:pilot). The applications read 1280 × 720 frames from the phone's rear
camera.

#figure(
  {
  set par(justify: false)
  table(
    columns: (auto, 1fr),
    align: left,
    table.header([*Component*], [*Xiaomi 14T*]),
    [System-on-chip], [MediaTek Dimensity 8300-Ultra, 4 nm],
    [CPU], [8 cores: 1 × Cortex-A715 up to 3.35 GHz, 3 × Cortex-A715 up to 3.2 GHz,
      4 × Cortex-A510 up to 2.2 GHz],
    [GPU], [Arm Mali-G615 MC6],
    [NPU], [MediaTek NPU 780],
    [RAM], [12 GB LPDDR5X],
    [Storage], [UFS 4.0],
    [Rear main camera], [50 MP, Sony IMX906 sensor],
  )
  },
  caption: [Specifications of the smartphone used in this work @xiaomi14t_specs.],
) <tab:phone>

=== Parts and Cost <sec:bom>
The car is built from the parts listed in @tab:bom, which cost 2,970,000 VND in total. The
smartphone is not counted, since the user is assumed to own one already or to use an old
phone (@sec:motivation). The battery came with the RC car. The microcontroller is the most
expensive electronic part because of its built-in display, which is used only as the car's
turn signals and reverse light (@sec:fw-display); a board without a display, such as a plain
ESP32 board or an Arduino Nano, could take over the control functions at a lower cost. The RC car itself could also be
cheaper: RC cars such as the WPL C24 cost around 900,000 VND, about half the price of the
WLtoys 144001, although such a car was not tested in this work.

#figure(
  {
  set par(justify: false)
  set text(size: 0.95em)
  table(
    columns: (1fr, 1fr, 1.5fr, auto),
    align: (left, left, left, right),
    table.header([*Part*], [*Model*], [*Use*], [*Price (VND)*]),
    [RC car], [WLtoys 144001], [Chassis, drive motor and battery], [1,800,000],
    [Electronic speed controller], [Hobbywing, brushed], [Drives the motor], [300,000],
    [Steering servo], [JX PDI-1181MG], [Steers the front wheels], [220,000],
    [Microcontroller], [LilyGO T-Display-S3], [Link to the phone, pulse signals, status
      display], [450,000],
    [3D-printed parts], [Printing service], [Mounting plate, adapters, phone clamp base,
      display stand, case], [200,000],
    [Smartphone], [Xiaomi 14T], [Sensing and computing], [not counted],
    table.cell(colspan: 3)[*Total*], [*2,970,000*],
  )
  },
  caption: [Parts of the car and their prices, without the smartphone.],
) <tab:bom>

== Firmware <sec:firmware>
The firmware runs on the LilyGO T-Display-S3 (@sec:electronics) and connects the phone to
the car's actuators. It has four tasks:

- *UART communication.* It receives commands from the phone over the serial link
  (@sec:fw-protocol).
- *Actuator control.* It converts them into the pulse signals expected by the steering
  servo and the ESC (@sec:fw-actuators).
- *Failsafe.* It stops the car when the link to the phone is lost, detected by missing
  heartbeat messages (@sec:fw-failsafe).
- *Status display.* It shows the car's state on the rear-facing display (@sec:fw-display).

The main loop, listed in @sec:app-code-loop, performs these tasks in turn: it reads the
pending serial characters, checks the heartbeat, writes the steering and throttle pulses
and, every 20 ms, redraws the display.

=== Board and Pin Assignment <sec:fw-pins>
The LilyGO T-Display-S3 combines an ESP32-S3 microcontroller with 16 MB of flash memory and
a 1.9-inch 170 × 320 pixel ST7789 display. Most of the microcontroller's pins are taken by
the display and the board's buttons, so only a few general-purpose pins are available on
the headers. The car needs only two of them, one for the steering servo and one for the ESC
(@tab:pins); the phone is connected to the USB-C port, which carries the serial link and
powers the board.

#figure(
  table(
    columns: (auto, auto, auto),
    align: left,
    table.header([*Pin*], [*Connected to*], [*Signal*]),
    [GPIO 1], [ESC], [Throttle (RC pulse)],
    [GPIO 10], [Steering servo], [Steering (RC pulse)],
    [GND], [ESC, servo], [Common ground],
    [USB-C], [Phone], [Serial link (115200 baud), board power],
    [GPIO 5–9, 15, 38–42, 45–48], [Built-in display], [Internal to the board],
  ),
  caption: [Pins used by the car.],
) <tab:pins>

=== Serial Protocol <sec:fw-protocol>
The phone and the board exchange text messages over the USB-C connection at 115200 baud
(@tab:protocol). Each message is one line terminated by a newline character: its first
character identifies the message, and the rest of the line holds its comma-separated
fields. The board collects incoming characters until the end of the line and then parses
the message; messages with an unknown first character are ignored. This makes the protocol
easy to test by hand from a serial terminal and lets the board ignore messages for features
it does not have, such as the sensor settings the app can send. The parsing code is listed in @sec:app-code-serial.

#figure(
  table(
    columns: (auto, 1fr),
    align: left,
    table.header([*Message*], [*Meaning*]),
    [`c<steering>,<throttle>`], [Drive command. Both values are integers in
      $[-255, 255]$; positive steering turns right and positive throttle drives forward.
      Values outside the range are clipped.],
    [`h<ms>`], [Heartbeat. If the next heartbeat does not arrive within `<ms>`
      milliseconds, the car stops.],
    [`i<left>,<right>[,<reverse>]`], [Indicators, each 0 or 1. The third field, the
      reverse light, is optional, so two-field messages remain valid.],
    [`f`], [Feature request. The board replies `fTDISPLAY_S3:`, which the app shows as
      the robot type.],
  ),
  caption: [Serial protocol between the phone and the microcontroller.],
) <tab:protocol>

The four indicator states of the app (@sec:app-control) are sent as listed in
@tab:indicator-msg; a typical sequence of messages is given in @lst:serial.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, center, left),
    table.header([*Indicator state*], [*App value*], [*Message*]),
    [Left], [$-1$], [`i1,0`],
    [Off], [$0$], [`i0,0`],
    [Right], [$1$], [`i0,1`],
    [Reverse], [$2$], [`i0,0,1`],
  ),
  caption: [Indicator states of the app and the corresponding serial messages.],
) <tab:indicator-msg>

#figure(
  ```text
  h750        // heartbeat: stop unless the next one arrives within 750 ms
  i0,0        // indicators off
  c-40,120    // steer slightly left, drive forward
  i0,0,1      // reverse light on
  c0,-80      // wheels straight, reverse slowly
  ```,
  caption: [Example sequence of serial messages from the phone.],
) <lst:serial>

=== Actuator Signals <sec:fw-actuators>
Both the steering servo and the ESC are controlled by the standard RC signal: a pulse
repeated at 50 Hz whose width, nominally between 1000 and 2000 µs, sets the steering position
or the throttle. The pulses are generated by the ESP32-S3's PWM hardware, so their timing
does not depend on the main loop.

*Steering.* The steering command, from −255 (full left) to 255 (full right), is converted
linearly into a pulse width between the values measured on the car (@sec:steering): 1320 µs
with the wheels straight, 1550 µs at the left stop and 1080 µs at the right stop. The two
sides are converted separately, because the centre does not lie exactly halfway between the
stops. This way a command of zero always gives straight wheels, and full left and full right
always reach the stops.

*Throttle.* The ESC stops the motor at 1500 µs, drives forward above it and reverses below
it. Its full range of 1000 to 2000 µs is far too fast for an indoor track, as the WLtoys
144001 is a high-speed car. In addition, the motor does not turn at all close to 1500 µs:
with the wheels off the ground, it first turns at about 1545 µs forward and 1444 µs in
reverse. The throttle command is therefore converted into a narrow band on each side of
neutral, which starts just where the motor begins to turn: 1540 to 1565 µs forward and 1455
to 1425 µs in reverse (requirement R3). Even the smallest throttle command thus
moves the car, and full throttle stays at a speed that can be controlled on the track. The
conversion is given in @lst:esc-throttle: the Arduino function `map` scales the throttle
command linearly from one range to another.

#figure(
  ```cpp
  #define ESC_NEUTRAL_US 1500
  #define ESC_FORWARD_MAX_US 1565     // full forward
  #define ESC_REVERSE_MAX_US 1425     // full reverse
  #define ESC_FORWARD_DEADBAND_US 40  // gap to smallest forward throttle
  #define ESC_REVERSE_DEADBAND_US 45  // gap to smallest reverse throttle

  void write_throttle(int throttle) {
    if (THROTTLE_INVERT) throttle = -throttle;
    int us = ESC_NEUTRAL_US;  // motor stopped
    if (throttle > 0) {
      us = map(throttle, 1, CTRL_MAX,
               ESC_NEUTRAL_US + ESC_FORWARD_DEADBAND_US,
               ESC_FORWARD_MAX_US);
    } else if (throttle < 0) {
      us = map(throttle, -CTRL_MAX, -1,
               ESC_REVERSE_MAX_US,
               ESC_NEUTRAL_US - ESC_REVERSE_DEADBAND_US);
    }
    write_pulse_us(PIN_ESC, us);
  }
  ```,
  caption: [Conversion of the throttle command ($plus.minus 255$, `CTRL_MAX`) into the
    ESC's pulse width in the firmware.],
) <lst:esc-throttle>

The ESC is used in its forward/reverse mode, in which a pulse below neutral reverses the
motor immediately (@sec:mods). In the alternative forward/brake/reverse mode, the first
reverse command after driving forward only brakes, which neither the driving models nor the
app expect. The ESC also learns the neutral pulse width when it is switched on, so the board
must be powered before the ESC; since the board sends the neutral signal from the moment it
starts, switching the ESC on afterwards is sufficient.

The calibration constants are summarised in @tab:fw-calibration. They are compile-time
constants at the top of the program and have to be measured again for a different car,
servo or ESC.

#figure(
  table(
    columns: (auto, auto, 1fr),
    align: (left, right, left),
    table.header([*Constant*], [*Value*], [*Meaning*]),
    [`SERVO_CENTER_US`], [1320 µs], [Steering pulse with the wheels straight],
    [`SERVO_LEFT_US`], [1550 µs], [Steering pulse at the left stop],
    [`SERVO_RIGHT_US`], [1080 µs], [Steering pulse at the right stop],
    [`ESC_NEUTRAL_US`], [1500 µs], [Throttle pulse that stops the motor],
    [`ESC_FORWARD_DEADBAND_US`], [40 µs], [Gap from neutral to the smallest forward throttle],
    [`ESC_FORWARD_MAX_US`], [1565 µs], [Throttle pulse at full forward command],
    [`ESC_REVERSE_DEADBAND_US`], [45 µs], [Gap from neutral to the smallest reverse throttle],
    [`ESC_REVERSE_MAX_US`], [1425 µs], [Throttle pulse at full reverse command],
  ),
  caption: [Calibration constants of the firmware for the car used in this work.],
) <tab:fw-calibration>

=== Failsafe <sec:fw-failsafe>
The phone sends a heartbeat message `h750` every 250 ms (@sec:app-serial). The firmware
stores the time of the last heartbeat and, on every pass of the main loop, checks whether the
announced interval of 750 ms has elapsed. If it has, the board sets the steering and the
throttle to zero and switches off all indicators, so the car stops even when no drive
command is pending (requirement R4). The board also starts in this state, so it outputs the
neutral pulse from the moment it is powered. Because the interval is three times the
heartbeat period, a single delayed message does not stop the car.

=== Status Display <sec:fw-display>
The board's built-in 320 × 170 pixel display faces backwards from the rear of the car
(@fig:car-rear). The display has four elements (@fig:display-states):

- *Turn signals.* At each edge, three amber chevrons light up one after another, from the
  centre outwards, like a sequential turn signal on a car: each chevron lights 140 ms after
  the previous one, all three remain lit until 500 ms, and the cycle repeats every 800 ms.
  Both sides together act as hazard lights.
- *Reverse light.* A badge at the top reading _REVERSE_ is lit white while the reverse
  indicator is on.
- *Steering and throttle.* In the centre, the current steering and throttle values are
  shown as numbers and as bars centred at zero; the throttle bar is green when driving
  forward and orange in reverse.
- *Link status.* At the bottom, _PHONE_ while the phone is connected and _NO LINK_ when the
  heartbeat has timed out.

The display makes the state of the car visible to the person following it on the track,
which proved useful both during data collection and during the closed-loop evaluation: the
high-level command given to the model can be read from the turn signals at any time.

#figure(
  grid(
    columns: 3,
    gutter: 6pt,
    image("../figures/signal_left.jpg"),
    image("../figures/signal_right.jpg"),
    image("../figures/reverse_signal.jpg"),
    [(a) Left turn signal], [(b) Right turn signal], [(c) Reverse light],
  ),
  caption: [The status display seen from behind the car. The steering and throttle bars
    are at zero and the link status shows _PHONE_.],
) <fig:display-states>

=== Building and Flashing <sec:fw-build>
The firmware is written in C++ and is built and flashed from the command line with
arduino-cli (requirement R6). The build requires the following:

- *Arduino core.* Version 3.3 of the ESP32 Arduino core.
- *Display library.* The "GFX Library for Arduino", which drives the built-in display.
- *USB CDC on boot.* The board must be configured with USB CDC enabled at boot, so that the
  serial port is provided on the USB-C connector to which the phone is attached; without
  it, the phone cannot communicate with the board.
- *Memory settings.* The board is configured for its 16 MB of flash memory and its octal
  PSRAM, with a partition scheme that reserves 3 MB for the program.

== Android Application <sec:android>

=== Base: the OpenBot Robot App <sec:app-base>
The Android application is a fork of the OpenBot robot app @muller2021openbot
(requirement R5). OpenBot already provides most of what a smartphone-driven
robot needs: access to the camera, on-device inference with TensorFlow Lite, a data logger
that records camera frames together with the control commands and the phone's sensors,
support for Bluetooth gamepads, and communication with the microcontroller over USB serial.
These parts were reused with minor changes, which allowed the work to concentrate on what
this vehicle and task require.

#figure(
  grid(
    columns: (32%, 32%),
    column-gutter: 64pt,
    row-gutter: 8pt,
    image("../figures/OpenBot_mainscreen.jpg"),
    image("../figures/autopilot_session_screen.jpg"),
    [(a) Main screen], [(b) Autopilot Session],
  ),
  caption: [The Android application.],
) <fig:app-screens>

=== Features of the Application <sec:app-features>
The main screen (@fig:app-screens (a)) groups the application's functions into screens.
Those used in this work are:

- *Free Roam.* Manual driving with a Bluetooth gamepad, used to test the car and the
  firmware without recording.
- *Data Collection.* Manual driving while the data logger records camera frames, the
  control commands, the indicator state and the phone's sensors (@ch:learning). Each
  recording is compressed and uploaded to the training computer when logging stops. A noise
  function inherited from OpenBot, switched with the gamepad's _options_ button, adds random
  disturbances to the steering sent to the car but not to the recorded command, so that the
  recordings contain the driver's corrections (@sec:noise).
- *Robot Info.* Shows the connection state, the robot type reported by the microcontroller
  and the commands currently sent to it.
- *Autopilot.* OpenBot's original autopilot, which drives with a single-frame model.
- *Autopilot Seq.* Drives with a model that receives a short sequence of frames
  (@sec:app-seq).
- *Autopilot Session.* Autonomous runs in both directions with two models, takeover by the
  person and logging for the evaluation (@sec:app-session).
- *Model Management.* Lists the models on the phone. Models published on the training
  computer are downloaded automatically: the phone finds the training computer on the local
  network by its advertised service (`_openbot-server._tcp`) and downloads every model it
  does not yet have, or that has changed.

OpenBot's other screens, such as object tracking and point-goal navigation, remain in the
application but are not used in this work.

=== Ackermann Control <sec:app-control>
OpenBot was designed for differential-drive robots, which steer by driving their left and
right wheels at different speeds; its control commands are therefore pairs of left and right
wheel speeds. The car used in this work has Ackermann steering, with a steering servo and a
single drive motor (@sec:hardware), so the application's control command was changed to a
pair of steering and throttle values. Both are expressed in device units in the range
$[-255, 255]$: positive steering turns right and positive throttle drives forward. They are
sent to the microcontroller as the message `c<steering>,<throttle>` (@sec:app-serial).

Several parts reused from OpenBot, including its phone and web controllers and its object
tracker, still produce a normalised left/right pair $(l, r) in [-1, 1]^2$. These are
converted at a single point in the code,

$ s = (l - r) / 2 dot 255, quad t = (l + r) / 2 dot 255, $ <eq:lr>

where $s$ is the steering and $t$ the throttle, so the rest of the reused code did not need
to change. The driving models of this work output the steering and the throttle directly.

The indicator state, which in OpenBot only drives the turn-signal LEDs, has four values in
this work: $-1$ (left), $0$ (off), $1$ (right) and $2$ (reverse). It is sent to the
microcontroller, whose display shows the turn signals and the reverse light, and it is also
the high-level command given to the driving models (@ch:learning).

=== Communication with the Microcontroller <sec:app-serial>
The phone is connected to the microcontroller with a USB-C cable and acts as the USB host.
When the board is attached, Android asks the user once for permission to access it, after
which the application opens it as a serial port at 115200 baud (8 data bits, no parity, one
stop bit) using OpenBot's USB serial library. All messages are the text lines of
@tab:protocol, and they are sent on three occasions:

- *Drive commands* (`c<steering>,<throttle>`) are sent each time a new command is produced:
  on every processed frame while a model drives, and on every input from the gamepad during
  manual driving.
- *Indicator messages* (`i...`) are sent only when the indicator state changes.
- *Heartbeats* (`h750`) are sent every 250 ms by a timer, independently of the screen in
  use. The firmware stops the car if no heartbeat arrives within 750 ms
  (@sec:fw-failsafe), so the car stops if the application crashes, the phone is
  disconnected or the cable is loose, even when no drive command is pending.

In addition, the Robot Info screen sends the feature request `f`, and the board's reply
identifies the robot type that the screen displays.

=== Autopilot Pipeline <sec:app-pipeline>
All autopilot screens process the camera images in the same way. The camera delivers frames
through Android's CameraX library at about 30 frames per second. For each frame:

- *Frame selection.* Inference runs on a separate background thread. If the previous
  inference has not finished when a frame arrives, the frame is skipped, so the inference
  rate adapts to the speed of the phone and the commands are never delayed by a queue of old
  frames.
- *Preprocessing.* The upper third of the frame (240 of 720 rows), which shows mostly the
  room above the track, is cropped away, and the rest is scaled to the model's input size of
  256 × 96 pixels. This is the same crop and size that the data logger uses to store the
  training frames, so the model sees the same images on the phone as in training.
- *Inference.* The image is passed to the TensorFlow Lite model together with the current
  indicator state as the command input. The model outputs the steering and the throttle in
  $[-1, 1]$, which are multiplied by 255 to obtain device units.
- *Command.* Depending on the screen and its settings, the throttle may be replaced or
  limited (@sec:app-session), and the command is sent to the microcontroller as a
  `c<steering>,<throttle>` message (@sec:app-serial).

The screen shows the current inference rate, so that the effective control frequency is
visible while driving.

=== Autopilot Session Screen <sec:app-session>
The Autopilot Session screen (@fig:app-screens (b)) runs a complete autonomous run on a track
that is driven in both directions. It works as follows:

- *Two models.* One model is selected for driving forward and one for driving backward.
  Both are loaded when the screen opens, so that switching between them is immediate, but
  only the active one is evaluated on each camera frame.
- *Direction by indicator.* The active model is chosen by the indicator: in the reverse
  state the backward model drives, otherwise the forward model. The indicator can be changed
  with the on-screen direction button, with the gamepad or from a remote controller, and its
  value is also the command input of the active model, exactly as it was logged during data
  collection.
- *Change of direction.* On every change of direction the car stops for 0.5 s before the
  other model takes over.
- *Throttle sign.* The throttle is constrained to be non-negative when driving forward and
  non-positive when driving backward. This is necessary because some models have a linear
  throttle output, and with the ESC in forward/reverse mode a small throttle of the wrong
  sign would reverse the car in the middle of a run. The direction is therefore decided by
  the indicator, and the model only decides the speed.

Three throttle modes can be selected (@fig:session-driving):

- *Model.* The model controls both the steering and the throttle.
- *Fixed.* Every model drives at the same constant speed, adjustable from the gamepad, so
  that runs with different models compare their steering alone.
- *Manual.* The person holding the gamepad controls the throttle while the model steers.

#figure(
  grid(
    columns: 1,
    row-gutter: 6pt,
    image("../figures/autopilot_session_Screen_driving.jpg", width: 85%),
    [(a) Manual throttle mode, recurrent models, left-turn command],
    image("../figures/autopilot_with_inference.jpg", width: 85%),
    [(b) Model throttle mode, PilotNet, with its predicted and sent commands],
  ),
  caption: [The Autopilot Session screen during runs (screen recordings, landscape). The
    gamepad drawn in the middle shows which of its buttons are held.],
) <fig:session-driving>

In every mode, moving the gamepad's steering stick while the autopilot is active hands
control to the person; the models resume driving 0.3 s after the stick has returned to the
centre. In the Model and Fixed modes, the gamepad's throttle also hands control to the
person, whereas in the Manual mode the throttle belongs to the person anyway, so only the
steering does. The logic is given in @lst:takeover: the gamepad input is stored for every
event, and as long as the takeover lasts, the driving step (@sec:app-code-drive) sends it to the car
on every frame instead of the model's output.

#figure(
  ```java
  @Override
  protected void handleJoystickControl(Control control) {
    if (binding == null || !binding.autoSwitch.isChecked()) {
      super.handleJoystickControl(control);  // autopilot off: drive
      return;
    }
    humanControl = control;
    final boolean takesOver =
        control.getSteering() != 0
            || (throttleMode != ThrottleMode.MANUAL
                && control.getThrottle() != 0);
    if (takesOver) {
      humanUntilMs = Long.MAX_VALUE;         // until the stick is released
      super.handleJoystickControl(control);  // at once, not next frame
    } else if (humanUntilMs == Long.MAX_VALUE) {
      // the models resume TAKEOVER_RELEASE_MS (300 ms) after the release
      humanUntilMs = SystemClock.elapsedRealtime() + TAKEOVER_RELEASE_MS;
    }
  }

  private boolean isTakenOver() {
    return SystemClock.elapsedRealtime() < humanUntilMs;
  }
  ```,
  caption: [Takeover by the person on the Autopilot Session screen
    (`AutopilotSessionFragment`, comments shortened).],
) <lst:takeover>

When logging is enabled, the run is recorded in the same format as the data logger's
recordings, so that the training pipeline can read it. In addition, a log is written with
one row per processed frame, stating who drove it (the model, the person during a takeover,
or the pause after a change of direction) together with the model's prediction
(@sec:takeover-data). These logs are used in the evaluation of @ch:evaluation, and the
segments driven by the person can be extracted as new training data.

=== Running Sequence Models on the Phone <sec:app-seq>
OpenBot's autopilot passes a single camera frame to the model. The recurrent model of
@sec:rnn instead takes three frames, $(I_(t-6), I_(t-3), I_t)$, stacked along the colour
channels into one input with nine channels instead of three. The application therefore
treats such models as a separate model type and runs them in two places: the Autopilot Seq
screen, which drives with a single sequence model and was used to test these models on the
track, and the Autopilot Session screen (@sec:app-session), where a sequence model can be
selected for either direction.

The main requirement is that the model sees frames spaced in time as they were during
training. The training frames were recorded at 30 frames per second, so the offsets of 0, 3
and 6 frames correspond to ages of 0, 100 and 200 ms. On the phone, however, a new inference
starts only when the previous one has finished (@sec:app-pipeline), so the frames on which
successive inferences run are separated by the inference time rather than by 33 ms. A stack
built from the last three processed frames would therefore show the model more apparent
motion than it was trained on. Instead, every camera frame is written, together with its
timestamp, into a frame history: a ring buffer of the most recent frames that is filled on
the camera thread, independently of the inference. When the model runs, the frame whose age
is closest to each required age is taken from the history (@fig:frame-history). If the
history does not yet reach back far enough, as directly after the screen is opened, the
oldest available frame is repeated, so that the model sees a stationary car, as at the start
of a recording.

#figure(
  frame-history,
  caption: [Frame history of a sequence model. Every camera frame is recorded, but
    inference runs only on some of them (dots). The latest inference takes the frames
    closest to the ages used in training (shaded), not the frames of the previous
    inferences.],
) <fig:frame-history>

On the Autopilot Session screen, each direction that uses a sequence model has its own frame
history, and every camera frame is added to both. The history is not cleared when the
direction changes: the 0.5 s stop is longer than the 200 ms covered by the stack, so the
first stack after the stop contains only frames of the stationary car.

=== Development Environment and Build <sec:app-build>
The application is written in Java and is built with Gradle. The `android/` directory of the
repository is a single Gradle project that contains two applications, the robot application
used in this work and OpenBot's separate controller application, together with a shared
library. The main versions are given in @tab:app-build.

#figure(
  table(
    columns: (auto, auto),
    align: left,
    table.header([*Component*], [*Version*]),
    [Java Development Kit (JDK)], [17],
    [Gradle (wrapper)], [7.6.6],
    [Android Gradle Plugin], [7.4.2],
    [Kotlin], [1.8.0],
    [Compile SDK / target SDK / minimum SDK], [API level 33 / 32 / 21],
    [TensorFlow Lite (with GPU delegate)], [2.4.0],
    [CameraX], [1.0.0],
  ),
  caption: [Build environment of the Android application.],
) <tab:app-build>

The JDK version is fixed by the project: the Java and Kotlin sources are compiled for Java
17, and Gradle 7.6 cannot run on newer JDKs. On the development computer, whose default JDK
is newer, Gradle fails with the error "Unsupported class file major version 71", so JDK 17 is
selected explicitly before building by setting the `JAVA_HOME` environment variable to its
installation directory.

The application can be built in two ways:

- *Android Studio.* The `android/` directory is opened as a project and the `robot` run
  configuration is selected; Android Studio builds the application and installs it on a
  phone connected over USB.
- *Command line.* Inside `android/`, the command `./gradlew :robot:assembleDebug` builds the
  robot application alone and writes the installable package to
  `robot/build/outputs/apk/debug/robot-debug.apk`, which is then installed on the phone.
  `./gradlew checkStyle` verifies that the Java code follows the formatting of
  google-java-format, which the OpenBot project uses, and `./gradlew applyStyle` applies it.

== Web Application for Data and Training <sec:webapp>
Training a driving model involves many repeated steps: copying recordings from the phone,
splitting them into forward and backward data, building the training records, running the
training, inspecting the results and copying the selected model back to the phone.
Performing these steps by hand from the command line was slow and error-prone, so a web
application was developed on the training computer to perform them from a browser. Its use
in the data pipeline is described in @sec:data-processing.

The application is organised into the following pages:

- *Inbox.* Recordings uploaded by the phone arrive here. Each recording can be played back
  frame by frame together with its steering, throttle and command (@fig:web-visualize),
  which makes it possible to discard faulty recordings before they are used for training.
  From this page the recordings are split into a new session.
- *Sessions.* Lists every session with its recordings, their assignment to the training or
  test set and their forward and backward parts (@fig:web-sessions).
- *Train.* Selects the direction, the sessions, the model and its options, and shows the
  exact command that will be run. Training runs are queued and executed one at a time on the
  GPU, with the loss curves updated live.
- *Models.* Shows the metrics, loss curves and evaluation plots of each trained model, and
  publishes a selected checkpoint to the phone, from which the Android application downloads
  it (@fig:web-models).
- *Autopilot runs.* Receives the logs of the Autopilot Session screen, reports the number of
  takeovers per minute for each model, and extracts the person's takeovers as new
  recordings. Each run can be played back with the model's predictions next to the commands
  that were sent to the car, with the takeovers marked (@fig:web-takeover).

#figure(
  image("../figures/data_visualize_web.png", width: 95%),
  caption: [Playback of a recording in the web application: the camera frame, the steering
    and throttle at that moment, the command, and the steering and throttle over the whole
    recording.],
) <fig:web-visualize>

#figure(
  image("../figures/data_train_test_web.png", width: 95%),
  caption: [A session in the web application: each recording with its assignment to the
    training or test set and the forward runs it contains.],
) <fig:web-sessions>

#figure(
  image("../figures/training_model_web.png", width: 95%),
  caption: [A trained model in the web application: publishing it to the phone, its
    metrics, its training curves and its evaluation on the test set.],
) <fig:web-models>

#figure(
  image("../figures/takeover_screen.png", width: 95%),
  caption: [Playback of an autopilot run in the web application. Solid lines are the
    steering and throttle sent to the car and dashed lines the model's predictions; the
    shaded interval is a takeover, in which the person drove.],
) <fig:web-takeover>

The web application is built on the server that OpenBot's code provides for its training
pipeline: a Python server based on the aiohttp library, which announces itself on the local
network with zeroconf (mDNS) under the service name `_openbot-server._tcp`, so that the phone
finds it without any configuration, and which serves the trained models to the phone. This
work adds the web application as a new module of this server. Its main technical choices are
the following:

- *Server.* Python with aiohttp. The same server delivers the pages and a JSON interface
  under `/fb/api/`, with endpoints for the inbox, the sessions, training, the jobs, the
  models and the autopilot runs.
- *Front end.* Plain HTML, CSS and JavaScript modules, without a build step, with one module
  per page (inbox, sessions, train, jobs, models, model, runs) and a shared playback module.
- *Storage.* No database is used: recordings, sessions and models are folders on disk, and
  the state of the application, such as its settings, its jobs and the published models, is
  kept in small JSON files.
- *Training pipeline.* Training and every operation that changes the data run the existing
  command-line scripts as separate processes, each with its own log file and exit code. They
  run in their own process group, so a restart of the server does not stop a training run,
  and the jobs that train or move data are queued and run one at a time.
- *Interface with the phone.* The phone uploads each recording as a zip file with an HTTP
  `POST /upload` request, lists the published models with `GET /models`, and downloads every
  new or changed `.tflite` file over HTTP.


== Chapter Summary <sec:platform-summary>
This chapter described the platform on which the driving policies of this thesis are
trained and evaluated. A WLtoys 144001 RC car was converted into a smartphone-driven vehicle
by replacing its receiver board and servo with a standalone ESC and a standard servo, both
driven by an ESP32-S3 board that is mounted, together with the phone, on 3D-printed parts.
The firmware implements a simple text protocol, converts steering and throttle commands into
calibrated RC pulses with a narrow, controllable speed band, stops the car when the
heartbeat from the phone is lost, and shows turn signals and the reverse light on a rear
display. The OpenBot Android application was changed from differential drive to steering
and throttle, extended with a reverse command, an Autopilot Session screen that drives with
two models in both directions and supports takeovers by a person, and support for sequence
models with correctly spaced frames. A web application on the training computer manages
recordings, sessions, training runs and models. With this platform, all requirements of
@sec:requirements are met: the phone is the only sensor and computer, the car reverses on
command at a controllable speed, it stops when the link is lost, and the OpenBot software
and data format are reused.

#docx-note[
GHI CHÚ – THÔNG TIN CẦN BỔ SUNG CHO CHƯƠNG 3

+ Mục 3.2 (yêu cầu thiết kế R1–R6) là mục mới, suy ra từ nội dung báo cáo; sinh viên cần
  xác nhận.
+ Bảng linh kiện và chi phí (Mục 3.3.7): còn thiếu thông số servo (mô-men xoắn, tốc độ),
  pin (loại, dung lượng, điện áp) và cáp USB-C OTG.
+ Đo đạc hệ thống (nên bổ sung để tăng khối lượng thực nghiệm): độ trễ end-to-end từ lúc
  chụp khung hình đến lúc servo chấp nhận lệnh; độ trễ đường truyền serial; kiểm thử
  failsafe (rút cáp, tắt app) với thời gian dừng đo được.
]
