= Hardware Platform <ch:hardware>

This chapter describes the vehicle used throughout this thesis: an RC car whose parts
were replaced so that it can be driven by a smartphone.
@sec:base-car introduces the base vehicle, @sec:mods the modifications made to it, and
@sec:electronics the control electronics and their wiring. The firmware running on the
microcontroller is described in @ch:firmware.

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

== Base vehicle <sec:base-car>
The platform is a WLtoys 144001 (@fig:wltoys), a 1:14-scale four-wheel-drive RC car with
a brushed DC motor. The original car is controlled by its 2.4 GHz handheld transmitter
through an integrated receiver board, which offers no interface for an external
controller. In addition, its 5-wire steering servo cannot be controlled by an external
signal.

The WLtoys 144001 is built as a high-speed car, and at its full speed it cannot be driven
safely on an indoor track. Its speed was therefore tuned down for this project: the
firmware converts the throttle command into a narrow band of pulse widths close to
neutral, so that even full throttle stays at a speed that can be controlled indoors
(@sec:fw-actuators).

#figure(
  image("../figures/wltoys_car.jpg", width: 50%),
  caption: [The WLtoys 144001.],
) <fig:wltoys>

== Modifications <sec:mods>

=== Electronic speed controller
The original receiver/ESC board was replaced by a standalone brushed ESC, which accepts
the standard 50 Hz RC servo signal (1000–2000 µs, 1500 µs = neutral) and can therefore be
driven directly by a microcontroller pin. It has two wires that power the motor, two wires
for the battery, a built-in BEC with a 6 V output, which can power the steering servo, a
power switch, and a signal wire that is connected to the microcontroller. It supports
LiPo and NiMH batteries. The ESC has three running modes:
- *F/B/R (forward, brake, reverse).* When a reverse signal is applied, the ESC brakes
  first and only then drives in reverse.
- *F/B (forward, brake).* The ESC drives forward and brakes, but does not reverse.
- *F/R (forward, reverse).* Normal forward and reverse driving. This is the mode used in
  this project.

#figure(
  image("../figures/hobbywing_esc.jpg", height: 4.2cm),
  caption: [Brushed ESC.],
) <fig:esc>

@fig:esc-connection shows how the ESC is connected: the motor and the battery are plugged
into its power leads, and its signal lead goes to the RC receiver. In this project the
microcontroller takes the place of the receiver (@sec:electronics).

#figure(
  image("../figures/ESC-connection.png", width: 90%),
  caption: [Connection of the brushed ESC to the motor, the battery and an RC receiver.],
) <fig:esc-connection>


=== Steering
On the stock car the steering servo is driven directly by the receiver board, so it
does not accept a standard servo signal and had to be replaced together with that
board. It was replaced by a 3-wire servo (@fig:servo), a standard three-wire
metal-gear servo that is controlled by the same 50 Hz pulse signal as the ESC. The servo
had to be calibrated on the car before use.

#figure(
  image("../figures/servo_RC.jpg", height: 4.2cm),
  caption: [Steering servo.],
) <fig:servo>


#figure(
  image("../figures/assembly_car.jpg", width: 75%),
  caption: [The chassis with the ESC and the steering servo installed.],
) <fig:assembly-car>

=== 3D-printed parts
The parts were designed with build123d, a Python library for code-based CAD modelling,
and exported with the cadgen tool. The CAD files were then sent to a 3D printing service.

The car's body shell was removed and replaced by 3D-printed parts that carry all added
components (@fig:assembly). The individual parts are shown in @fig:printed-parts:
- *Mounting plate.* A flat plate that replaces the body shell and on which all other
  parts sit. It is based on the DonkeyCar design, adjusted for different screws and
  mounting components.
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

== Microcontroller <sec:electronics>
A LilyGO T-Display-S3 (@fig:tdisplay), an ESP32-S3 development board with a built-in
1.9-inch LCD display, connects the phone to the actuators. The phone powers the board and
exchanges serial messages with it over a single USB-C cable. The board generates the PWM
signals for the ESC (GPIO 1) and the steering servo (GPIO 10), while the drive battery
powers the ESC and, through its BEC, the servo; all grounds are shared (@fig:wiring). The display
faces backwards and acts as the car's turn signals and reverse light (@fig:car-rear).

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


