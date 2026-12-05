#import "../figures/architectures.typ": pilotnet-arch

= Background and Related Work <ch:background>

This chapter reviews the two open-source projects this thesis builds on, OpenBot and
DonkeyCar, and the learning methods behind their driving policies.

== Smartphones as robot brains

=== OpenBot <sec:openbot>
OpenBot @muller2021openbot uses the smartphone as the brain of a small robot. A
modern phone already has a good camera, an IMU, GPS, wireless connectivity and a
processor that can run neural networks in real time, so the robot body only has to
provide wheels, motors and a microcontroller. The reference body is 3D-printed, costs
about \$50, and drives four wheels as a differential-drive vehicle: the left and right
wheels are set independently.
An Arduino Nano on the body drives the motors, reads the wheel encoders, sonar and
battery voltage, and talks to the phone over a USB serial link.

#figure(
  image("../figures/openbot_demo_image.jpg", width: 85%),
  caption: [An OpenBot robot with a smartphone mounted on its body, and the OpenBot
    Playground for block-based programming on a laptop (image from the OpenBot project).],
) <fig:openbot>

The body is built from cheap, readily available parts @muller2021openbot:
- *Chassis.* A 3D-printed bottom plate holds the motors and electronics, and a top
  cover, fastened with six screws, carries the phone holder. Printing takes about
  23 hours on a consumer 3D printer (13.5 hours for the bottom plate and 9.5 hours for
  the top cover) and uses about 250 g of PLA, roughly \$5 of material.
- *Drive.* Four DC motors with wheels. The two motors on each side share one output of
  an L298N motor driver, so that the left and right sides can be driven independently.
- *Power.* Three USB-rechargeable 18650 lithium cells in series, which supply between
  9.6 and 12.6 V depending on their state of charge. The battery accounts for about
  30 % of the cost of the body.
- *Sensors.* Two LM393 optical speed sensors read encoder disks on the front wheels for
  wheel odometry, a sonar sensor gives a coarse estimate of the free space in front of
  the robot, and a voltage divider lets the microcontroller measure the battery voltage.
- *Phone mount.* A universal, spring-loaded holder on the top cover fits different
  phones, with an opening for the USB cable to the microcontroller.
- *Optional PCB.* A custom printed circuit board with two TI DRV8871 motor drivers and
  battery monitoring replaces the hand wiring and shortens assembly when several robots
  are built.

The finished robot measures 24 × 15 × 12 cm, weighs 0.7 kg, reaches 1.5 m/s and runs for
more than 45 minutes on one charge.

The authors give several reasons for using a phone instead of a dedicated onboard
computer:
- *Sensing.* A phone carries an HD camera, an IMU, GPS and further sensors that
  low-cost robots usually lack.
- *Computation.* Modern phones have powerful CPUs and GPUs, and some include dedicated
  accelerators for neural-network inference.
- *Communication.* WiFi, Bluetooth and mobile data are built in.
- *Renewal and cost.* Phones gain better cameras, processors and sensors every year,
  and second-hand phones are cheap enough to be given a second life as robot brains.
- *Software ecosystem.* Android provides the drivers for all phone sensors, maintained
  without any effort from the robotics community, and synchronises all sensors to one
  clock, which the authors describe as a major challenge for many existing robots.

The software stack has three parts:
- An *Android app* that connects to the body, shows the camera feed together with the
  predicted controls and the inference time, and records driving data while a person
  drives with a Bluetooth game controller. The data logger stores the camera images
  together with the phone's sensors (gyroscope, accelerometer, magnetometer, ambient
  light, barometer and GPS) and the readings of the body (wheel odometry, sonar distance
  and battery voltage). Trained networks run on the phone with TensorFlow Lite and can be
  switched at run time. Besides this autopilot, the app offers person following and
  point-goal navigation, described below.
- A *training pipeline* in Python and TensorFlow that turns the recorded sessions into
  training data, trains a driving policy and exports it to TensorFlow Lite.
- *Firmware* for the microcontroller, which converts the controls received over a simple
  text protocol into PWM signals for the motors, switches the indicator LEDs and sends
  the sensor readings back to the phone.

The driving policy is learned by imitation: it maps a camera image and a high-level
command (turn left, go straight, turn right) to the two wheel speeds, in the style of
conditional imitation learning (@sec:e2e). The network runs at 47 frames per second on
a Xiaomi Mi 9 and matches CIL on the paper's indoor navigation route. Because most
recorded frames are driven straight, it is trained with a loss that gives turns a higher
weight, and the checkpoint is selected with two task-specific metrics rather than with
the loss. Since a single phone camera cannot provide the off-centre views that
multi-camera setups use, noise is injected into the controls during data collection and
the human operator's recovery manoeuvres are recorded. The paper shows that such a policy runs on a range of phones, generalises to
other robot bodies and to obstacles not seen during training, and navigates indoor
environments.

The app uses these networks in several driving modes. The three that are relevant to
this thesis work as follows.

*Autopilot.* The autopilot drives the robot with the conditional imitation-learning
policy described above. The user selects a model, either one bundled with the app or one
added through its model management, together with the processor that runs it (CPU, GPU
or NNAPI) and the number of threads, and switches the autopilot on from the screen or the
game controller. Every camera frame is scaled to the input size of the network,
256 × 96 pixels for the bundled model, and passed to it together with the current
command, which the person sets with the indicator buttons. The network returns the left
and right wheel speeds, which are sent to the body. The screen shows the camera feed,
the predicted controls and the inference time. This mode is the starting point of this
thesis: its models are adapted to steering and throttle, and a new screen built on it
adds a backward model, human takeover and logging (@sec:app-session).

*Person following.* To follow a person, the app runs an object detector: SSD
@liu2016ssd with a MobileNet backbone @howard2017mobilenets, pretrained on the COCO
dataset @lin2014coco and quantised for faster inference on phone CPUs
@muller2021openbot. Later versions also offer YOLO detectors. Only detections of the
person class with a confidence of at least 50 % are kept. They are tracked across
frames, and the one with the highest confidence becomes the target. The robot follows it
by visual servoing. The horizontal offset of the bounding-box centre from the image
centre, normalised to [-1, 1], slows the wheels on the side towards which the robot has
to turn, so that the person stays in the middle of the image. The speed is also scaled
with the size of the bounding box, which serves as a rough estimate of distance: the
robot drives at full speed while the box covers less than a quarter of the image, slows
down as it grows, and stops when it covers more than three quarters. The paper reports
that all recent mid-range phones track a person at 10 frames per second or more. Other
COCO classes can be selected in the app instead of persons.

*Point-goal navigation.* In this mode the robot drives to a goal given relative to its
starting position, entered as a distance ahead and a distance to the left. The app tracks
the pose of the phone with ARCore @arcore, Google's augmented-reality framework, which
estimates the position and orientation of the device from the camera and the IMU
(visual-inertial odometry). At every frame, the distance to the goal and the angle
between the robot's heading and the direction of the goal are computed from the current
pose. They are passed to a navigation network, as the distance and the sine and cosine
of the angle, together with a 160 × 90 camera image. The network, a PilotNet-style model
(@sec:e2e) named PilotNet-Goal in the app, returns the wheel speeds. The robot stops and
announces that the goal is reached when it is within 15 cm of it.


== Small-scale self-driving cars

=== DonkeyCar <sec:donkeycar>
DonkeyCar @donkeycar is an open-source Python platform for self-driving RC cars,
usually at 1:16 or 1:10 scale. A Raspberry Pi or an NVIDIA Jetson Nano with a
wide-angle camera sits on an off-the-shelf RC car and drives its steering servo and
electronic speed controller through PWM, so unlike OpenBot it controls a real
Ackermann-steered car. A person drives the car around a track from a web page or a
gamepad while images and controls are recorded; a network is then trained on a
computer and copied back to the car to drive it. The project grew out of the DIY Robocars
races and is widely used for teaching and small-car racing.
@fig:donkeycar shows a typical build, with the Raspberry Pi and its camera mounted on a
3D-printed frame above the chassis.

#figure(
  image("../figures/donkeycar_demo_image.jpg", width: 50%),
  caption: [A DonkeyCar: an RC car carrying a Raspberry Pi and a camera on a 3D-printed
    mount (image from the DonkeyCar project).],
) <fig:donkeycar>

The software is organised around the following elements:
- *Parts.* Small Python components for the camera, the controller, the actuators, the
  pilot and the data recorder, which a vehicle loop calls in turn at a fixed rate, by
  default 20 Hz. New sensors or actuators are added as further parts.
- *Command-line tool.* Creates the application folder of a car, with its configuration
  file, and runs training on a computer.
- *Web controller and gamepad.* A web page served by the car lets it be driven from the
  browser of a phone or computer; a gamepad can be used instead.
- *Drive modes.* Three modes separate the human from the network: in _user_ mode the
  person steers and sets the throttle, in _local angle_ mode the network steers while the
  person sets the throttle, and in _local pilot_ mode the network does both.
- *Model export.* Trained models can be converted to TensorFlow Lite or TensorRT for
  faster inference on the car.
- *Simulator.* A Unity-based simulator allows data collection, training and testing
  without hardware.

A complete car costs about \$250 @muller2021openbot.

DonkeyCar offers several Keras network types on the same data: the basic *linear*
model regresses steering and throttle from one image, the *categorical* model predicts
them as bins, and others add sequences of frames (recurrent or 3D-convolutional
models), an IMU, or a behaviour input. Its *memory* model is the one most relevant here:
besides the current image, it is given the last three (steering, throttle) pairs. These
are the recorded controls during training and the model's own previous outputs while
driving, which gives the policy a short memory of what it was doing.

== End-to-end driving <sec:e2e>
End-to-end driving learns the mapping from sensor input to control commands directly,
instead of chaining hand-designed perception, planning and control stages. ALVINN
@pomerleau1989alvinn already steered a vehicle with a small neural network in 1989.
NVIDIA's PilotNet @bojarski2016pilotnet revived the idea with a convolutional network
that maps a single front-camera image to the steering command of a full-size car. Its
architecture is shown in @fig:pilotnet. The input is a 66 × 200 pixel image in the YUV
colour space, which a fixed normalisation layer scales before five convolutional layers:
three with 5 × 5 kernels and a stride of 2 (24, 36 and 48 filters), and two with 3 × 3
kernels and no stride (64 filters each). Three fully connected layers of 100, 50 and 10
units lead to a single output, the inverse turning radius $1 \/ r$, which makes the
command independent of the geometry of the car. The network has about 250,000
parameters and was trained with the mean squared error on about 72 hours of human
driving, sampled at 10 frames per second. To teach it to recover after drifting from the
centre of the lane, two additional cameras on the left and right of the car, together
with artificially shifted and rotated views, provided off-centre images whose steering
labels were adjusted to steer back. Frames on curves were over-represented to counter
the bias towards driving straight.

#figure(
  pilotnet-arch,
  caption: [Architecture of PilotNet @bojarski2016pilotnet. One camera image is mapped
    to the inverse turning radius $1 \/ r$.],
  placement: auto,
) <fig:pilotnet>

Both OpenBot's and DonkeyCar's networks follow this pattern: a stack of convolutional
layers followed by fully connected layers that output the controls.

CIL-Mobile-Fast, the OpenBot network used in this thesis as the single-frame model
(@sec:cil), follows the same pattern but differs from PilotNet in several respects:
- *Command input.* PilotNet sees only the image, so it can follow a road but cannot be
  told where to go. CIL-Mobile-Fast also receives a high-level command, processed by a
  small network and fused with the image features (see conditional imitation learning
  below).
- *Outputs.* PilotNet predicts the steering only. CIL-Mobile-Fast predicts two values,
  the left and right wheel speeds in OpenBot and the steering and throttle in this work,
  so it controls the speed as well.
- *Down-sampling.* PilotNet's last two convolutional layers keep the resolution, so the
  feature map passed to the fully connected layers grows with the input image. At
  OpenBot's input size of 256 × 96 pixels, PilotNet has 9.6 million parameters
  @muller2021openbot. CIL-Mobile-Fast uses a stride of 2 in all five convolutional
  layers (32, 32, 64, 64 and 128 filters), which reduces the image to 2 × 7 × 128
  features, and it has 1.3 million parameters.
- *Regularisation.* CIL-Mobile-Fast applies batch normalisation and dropout after every
  convolutional layer and every large fully connected layer. PilotNet is described
  without either.
- *Training data and loss.* PilotNet obtains recovery data from its side cameras and
  synthetic views and is trained with the plain mean squared error. OpenBot has a single
  phone camera, so it injects noise during data collection instead, and its loss gives
  turns a higher weight.

Trained on the same data and run on the same phone, OpenBot's network reached the goal
more often than PilotNet (89 % against 83 % success) with seven times fewer parameters,
although PilotNet ran faster (60 against 47 frames per second) @muller2021openbot.

This form of imitation learning, also called behavioural cloning, is supervised
regression on recorded (image, control) pairs. Its main weakness is distribution shift
@ross2011dagger: when driving, the policy sees the consequences of its own small
errors, states the human driver rarely produced, and the errors can compound. Offline
metrics on recorded data therefore do not fully predict how well a policy drives, and
policies have to be evaluated closed loop, on the vehicle.

*Conditional imitation learning.* Image-to-control alone cannot decide which way to go
at a junction. Codevilla et al. @codevilla2018cil add a high-level command as an extra
input and train the network to follow it; in their architecture each command selects
its own output branch. OpenBot uses a lighter form: the command passes through a small
network that is fused with the image features, and is fed again into the final layers.
In this thesis the command is the car's indicator state (left, right or reverse), set by
the driver during record computer. The OpenBot Android app is the basis
of the robot software: camera handling, the data logger and its recording format,
game-controller driving, model management and on-device inference with Tensor­
Flow Lite. The control rrding and by the user at run time.

*Temporal context.* A single image does not show how fast the car is moving or which
way it is already turning. Policies can be given that context by stacking several
frames, by recurrent layers, or, as in DonkeyCar's memory model, by feeding back their
own recent outputs. More history is not automatically better: a policy given its past
actions can learn to copy them instead of reading the image, the "copycat" problem
@wen2020copycat, and behaviour cloning in general tends to pick up spurious
correlations, such as staying still because the car was already still
@codevilla2019limitations. The same problem appears in this thesis, where the memory
model relies on its memory instead of the indicator (@ch:results).

== Elements adopted in this work <sec:adopted>
Neither platform is used unchanged. This section summarises what the system in this
thesis takes from each of them; the adaptations are described in the chapters referred
to.

=== From OpenBot
- *The smartphone as onboard computer.* The OpenBot Android app is the basis of the
  robot software: camera handling, the data logger and its recording format,
  game-controller driving, model management and on-device inference with TensorFlow
  Lite. The control representation was changed from wheel speeds to steering and
  throttle throughout the app, and new autopilot screens were added (@ch:app).
- *The serial link to the body.* The phone still sends text messages over USB serial
  to a microcontroller, but they carry steering and throttle and are handled by new
  firmware for an ESP32-S3 board (@ch:firmware).
- *The command input.* OpenBot's high-level command becomes the car's indicator state
  (left, right or reverse), which the driver sets while recording and which is given
  to the network as its command. The display of the microcontroller shows it as turn
  signals and a reverse light (@sec:fw-display).
- *The training pipeline.* Data preparation, image augmentation, training and export
  to TensorFlow Lite follow OpenBot's pipeline, extended with a web application for
  managing recorded sessions and training runs (@sec:webapp).
- *The network, loss and metrics.* The single-frame policy is OpenBot's
  CIL-Mobile-Fast network (@sec:cil). Its turn-weighted loss is applied to steering
  and throttle instead of the two wheel speeds (@sec:loss), and the checkpoint is
  selected and the closed-loop runs are evaluated with the paper's metrics
  (@ch:results). Instead of injecting noise, recovery data is collected from human
  takeovers during autonomous driving (@sec:takeover-data).

=== From DonkeyCar
- *The vehicle.* Following DonkeyCar, the robot is an off-the-shelf RC car with a
  steering servo and an electronic speed controller driven by PWM, controlled with
  steering and throttle, instead of OpenBot's differential-drive body (@ch:hardware).
- *The recurrent model.* The second policy of this thesis is adapted from DonkeyCar's
  RNN pilot, which processes a short sequence of frames with a shared convolutional
  network and LSTM layers; a command input, the turn-weighted loss and deployment on
  the phone were added (@sec:rnn).
- *The memory model.* DonkeyCar's memory pilot, which receives its own recent controls
  as an additional input, was brought into OpenBot's pipeline and app and conditioned
  on the indicator (`donkey_memory`).
