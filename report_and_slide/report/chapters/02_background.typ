= Background and Related Work <ch:background>

This chapter reviews the two open-source projects this thesis builds on, OpenBot and
DonkeyCar, and the learning methods behind their driving policies.

== Smartphones as robot brains

=== OpenBot <sec:openbot>
OpenBot @muller2021openbot uses the smartphone as the brain of a small robot. A
modern phone already has a good camera, an IMU, GPS, wireless connectivity and a
processor that can run neural networks in real time, so the robot body only has to
provide wheels, motors and a microcontroller. The body is 3D-printed, costs
about \$50, and drives four wheels as a differential-drive vehicle: the left and right
wheels are set independently.
An Arduino Nano on the body drives the motors, reads the wheel encoders, sonar and
battery voltage, and talks to the phone over a USB serial link.

#figure(
  image("../figures/openbot_demo_image.jpg", width: 85%),
  caption: [OpenBot project.],
) <fig:openbot>

The body is built from cheap, readily available parts @muller2021openbot:
- *Chassis.* A 3D-printed chasis \$5 of material, holding 4 wheels and phone
- *Drive.* Four DC motors with wheels with L298N motor driver.
- *Optional sensors.* Optional LM393 optical speed sensors read encoder disks on the front wheels for
  wheel odometry, a sonar sensor.
- *Optional PCB.* A custom printed circuit board with two TI DRV8871 motor drivers and
  battery monitoring replaces the hand wiring and shortens assembly when several robots
  are built.

The finished robot measures 24 × 15 × 12 cm, weighs 0.7 kg, reaches 1.5 m/s and runs for
more than 45 minutes on one charge.

The authors give reasons for using a phone instead of a onboard
computer:
- *Sensing.* A phone carries an HD camera, an IMU, GPS and further sensors that
  low-cost robots usually lack.
- *Computation.* Modern phones have powerful CPUs and GPUs, and some include dedicated
  accelerators for neural-network inference.
- *Communication.* WiFi, Bluetooth and mobile data are built in.
- *Renewal and cost.* Phones gain better cameras, processors and sensors every year,
  and second-hand phones are cheap enough to be given a second life as robot brains.
- *Software ecosystem.* Android provides the drivers for all phone sensors, maintained
  without any effort from the robotics community.

The software stack has three parts:
- An *Android app* that connects to the body, shows the camera feed together with the
  predicted controls and the inference time, and records driving data while a person
  drives with a Bluetooth game controller. The data logger stores the camera images
  together with the phone's sensors (gyroscope, accelerometer, magnetometer, ambient
  light, barometer and GPS) and the readings of the body (wheel odometry, sonar distance
  and battery voltage). Trained networks run on the phone with TensorFlow Lite 
- A *training pipeline* in Python and TensorFlow that turns the recorded sessions into
  training data, trains a driving policy and exports it to TensorFlow Lite.
- *Firmware* for the microcontroller, which converts the controls received over a simple
  text protocol into PWM signals for the motors, switches the indicator LEDs and sends
  the sensor readings back to the phone.


The app uses these networks in several driving modes. T

*Autopilot.* The autopilot drives the robot with the conditional imitation-learning.
processor that runs it (CPU, GPU
or NNAPI) 

*Person following.* To follow a person, the app runs an object detector: SSD
@liu2016ssd with a MobileNet backbone @howard2017mobilenets, pretrained on the COCO
dataset @lin2014coco and quantised for faster inference on phone CPUs
@muller2021openbot.

*Point-goal navigation.* In this mode the robot drives to a goal given relative to its
starting position,


== Small-scale self-driving cars

=== DonkeyCar <sec:donkeycar>
DonkeyCar @donkeycar is an open-source Python platform for self-driving RC cars,
usually at 1:16 or 1:10 scale. A Raspberry Pi or an NVIDIA Jetson Nano with a
wide-angle camera sits on an off-the-shelf RC car and drives its steering servo and
electronic speed controller through PWM. A person drives the car around a track from a web page or a
gamepad while images and controls are recorded; a network is then trained on a
computer and copied back to the car to drive it. The project grew out of the DIY Robocars
races and is widely used for teaching and small-car racing.
@fig:donkeycar shows a typical build, with the Raspberry Pi and its camera mounted on a
3D-printed frame above the chassis.

#figure(
  image("../figures/donkeycar_demo_image.jpg", width: 50%),
  caption: [A DonkeyCar: an RC car with a Raspberry Pi and a camera.],
) <fig:donkeycar>

- *Command-line tool.* Creates the application folder of a car, with its configuration
  file, and runs training on a computer.
- *Web controller and gamepad.* A web page served by the car lets it be driven from the
  browser of a phone or computer; a gamepad can be used instead.
- *Simulator.* A Unity-based simulator allows data collection, training and testing
  without hardware.

A complete car costs about \$250 @muller2021openbot.

DonkeyCar offers several Keras network types: the basic *linear*
model regresses steering and throttle from one image (similar to OpenBot), the *categorical* model predicts
them as bins, and others add sequences of frames (recurrent or 3D-convolutional
models), an IMU, or a behaviour input. A memory model, and a rnn model

== End-to-end driving <sec:e2e>
End-to-end driving learns the mapping from sensor input to control commands directly,
instead of chaining hand-designed perception, planning and control stages.

NVIDIA's PilotNet @bojarski2016pilotnet has idea with a convolutional network
that maps a single front-camera image to the steering command of a full-size car. Its
architecture is shown in @fig:pilotnet. The input is a 66 × 200 pixel image in the YUV
colour space, which a fixed normalisation layer scales before five convolutional layers:
three with 5 × 5 kernels and a stride of 2 (24, 36 and 48 filters), and two with 3 × 3
kernels and no stride (64 filters each). Three fully connected layers of 100, 50 and 10
units lead to a single output. The network has about 250,000
parameters and was trained with the mean squared error on about 72 hours of human
driving, sampled at 10 frames per second. 

#figure(
  image("../figures/pilotnet_architecture.jpg", width: 50%),
  caption: [Architecture of PilotNet.],
  placement: auto,
) <fig:pilotnet>

Both OpenBot's and DonkeyCar's networks follow this pattern: a stack of convolutional
layers followed by fully connected layers that output the controls.

CIL-Mobile-Fast, the OpenBot network used in this thesis as the single-frame model
(@sec:cil), follows the same pattern but differs from PilotNet in several respects:
- *Command input.* PilotNet sees only the image, so it can follow a road but cannot be
  told where to go. CIL-Mobile-Fast also receives a high-level command, processed by a
  small network and fused with the image features.
- *Outputs.* PilotNet predicts the steering only. CIL-Mobile-Fast predicts two values,
  the left and right wheel speeds in OpenBot and the steering and throttle in this work,
  so it controls the speed as well.
- *Down-sampling.* PilotNet's last two convolutional layers keep the resolution, so the
  feature map passed to the fully connected layers grows with the input image. At
  OpenBot's input size of 256 × 96 pixels, PilotNet has 9.6 million parameters
  @muller2021openbot. CIL-Mobile-Fast uses a stride of 2 in all five convolutional
  layers (32, 32, 64, 64 and 128 filters), which reduces the image to 2 × 7 × 128
  features, and it has 1.3 million parameters.

Trained on the same data and run on the same phone, OpenBot's network reached the goal
more often than PilotNet (89 % against 83 % success) with seven times fewer parameters,
although PilotNet ran faster (60 against 47 frames per second) @muller2021openbot.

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
  CIL-Mobile-Fast network (@sec:cil). Its turn-weighted loss is written for the
  steering and the throttle instead of the two wheel speeds (@sec:loss), the checkpoint
  with the lowest validation loss is kept, and the closed-loop runs are evaluated with
  the paper's metrics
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
