#import "../figures/overview.typ": system-overview, chapter-legend, closed-loop-chart

= Introduction <ch:intro>

This chapter introduces the thesis. @sec:motivation describes why a smartphone is used as
the only sensor and computer of a small autonomous car. @sec:related reviews the related
work: OpenBot, DonkeyCar and end-to-end driving. @sec:objectives states the objectives of
the thesis, @sec:scope its scope and @sec:limitations-intro its limitations.
@sec:contributions summarises the contributions, and @sec:structure gives the structure of
the thesis.

== Motivation <sec:motivation>
Although autonomous driving has advanced rapidly over the past decade, the vehicles used in
both industry and academic research remain expensive to build and operate. A typical
research vehicle perceives its surroundings through a suite of sensors,
including several LiDAR units, radars, surround-view cameras and a GPS/IMU unit, and even
small-scale research cars (@fig:research-car) carry a dedicated onboard computer, such as a
Raspberry Pi or an NVIDIA Jetson (@fig:onboard-computers), which can be hard to obtain and
adds to the cost.

// TODO(user): give the source of each photo in the captions of the next two figures.
#figure(
  image("../figures/donkeycar_with_lidar.jpg", width: 62%),
  caption: [A small-scale research car with a 2D LiDAR (RPLIDAR), a camera and a
    single-board computer.],
) <fig:research-car>

#figure(
  {
  set par(justify: false)
  grid(
    columns: 3,
    gutter: 8pt,
    align: horizon + center,
    image("../figures/rasbperi_nowatermark.jpg"),
    image("../figures/raspberry_with_camera.jpg"),
    image("../figures/nvidia_jetson_nowatermark.jpg"),
    [(a) Raspberry Pi], [(b) Raspberry Pi with a camera module],
    [(c) NVIDIA Jetson Orin Nano Developer Kit],
  )
  },
  caption: [Onboard computers commonly used on small-scale self-driving cars.],
) <fig:onboard-computers>

The camera, by contrast, is the least expensive automotive sensor while carrying the
most information about the scene, and it is the primary sense through which humans
drive. Whether cameras alone are sufficient for autonomous driving remains an open
question in industry: Waymo, which operates driverless robotaxis, combines LiDAR, radar
and cameras @waymo2024sixth, whereas Tesla has removed radar and ultrasonic sensors from
its vehicles and relies on eight cameras, without LiDAR or high-definition maps, for its
supervised driver-assistance system @tesla_vision @karpathy2021cvpr (@fig:waymo-tesla). In academic
research, early work on end-to-end learning, such as NVIDIA's PilotNet
@bojarski2016pilotnet, demonstrated that a single front-facing camera is sufficient to
learn a steering policy directly from human demonstrations. At the same
time, modern smartphones integrate a high-quality camera, an inertial measurement unit
and a processor capable of running neural networks in real time, which allows a phone to
serve as the complete sensing and computing unit of a small robot @muller2021openbot. A
smartphone mounted on a radio-controlled (RC) car therefore offers a low-cost platform on
which camera-only autonomous driving can be studied without dedicated sensors or
computers.

// TODO(user): give the source of both photos in the caption.
#figure(
  {
  set par(justify: false)
  grid(
    columns: 2,
    gutter: 10pt,
    align: horizon + center,
    image("../figures/waymo_car.png", height: 3.4cm),
    image("../figures/teslamodely.jpg", height: 3.4cm),
    [(a) Waymo: LiDAR, radar and cameras], [(b) Tesla Model Y: cameras only],
  )
  },
  caption: [Two approaches to sensing in industry: Waymo combines LiDAR, radar and cameras
    @waymo2024sixth, while Tesla relies on cameras, without radar, ultrasonic sensors or
    LiDAR @tesla_vision @karpathy2021cvpr.],
) <fig:waymo-tesla>

The difference shows in the cost (@tab:cost). Small self-driving platforms that carry their
own computer cost several hundred dollars: OpenBot lists a DonkeyCar with a Raspberry Pi at
\$250, the JetBot with an NVIDIA Jetson at \$250 and the AWS DeepRacer with an Intel Atom
computer at \$400 @muller2021openbot. When a smartphone takes the place of the computer
and the camera, the body only has to carry the actuators and a microcontroller, and
OpenBot's body costs \$50 without the smartphone @muller2021openbot. In this work, the
smartphone is not counted either. The user is assumed to own one already, or to use an old
phone, which still has a camera, an IMU and WiFi built in; OpenBot points out that
second-hand smartphones are sold cheaply and can be given a second life as a robot
@muller2021openbot. The car built in this work follows DonkeyCar in using an RC car with an
ESC and a steering servo, but it needs no Raspberry Pi and no camera, since the phone
provides both; only a small microcontroller is added (@ch:platform). Without the smartphone,
it costs about \$100.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, left, right),
    table.header([*Platform*], [*Onboard computer*], [*Cost*]),
    [AWS DeepRacer], [Intel Atom], [\$400],
    [DonkeyCar], [Raspberry Pi], [\$250],
    [JetBot], [NVIDIA Jetson], [\$250],
    [OpenBot], [Smartphone (not included)], [\$50],
    [This work], [Smartphone (not included)], [about \$100],
  ),
  caption: [Cost of small self-driving platforms. The first four rows are the retail costs
    reported by OpenBot @muller2021openbot; the cost of the smartphone is not included.],
) <tab:cost>

Motivated by these observations, this thesis investigates whether an RC car, which sees its environment solely through the monocular
camera of a smartphone and performs all computation on that phone, can learn to drive
around a track from human demonstrations. The vehicle
learns to predict steering and throttle directly from camera images, for both forward and reverse driving.

== Related work <sec:related>
This section reviews the two open-source platforms closest to this work, OpenBot and
DonkeyCar, and the end-to-end driving methods behind their driving policies.

=== OpenBot: smartphones as robot brains <sec:openbot>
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
- *Chassis.* A 3D-printed chassis, about \$5 of material, which holds the four wheels and
  the phone.
- *Drive.* Four DC motors with wheels, driven by an L298N motor driver.
- *Optional sensors.* LM393 optical speed sensors, which read encoder disks on the front
  wheels for wheel odometry, and a sonar sensor.
- *Optional PCB.* A custom printed circuit board with two TI DRV8871 motor drivers and
  battery monitoring replaces the hand wiring and shortens assembly when several robots
  are built.

The finished robot measures 24 × 15 × 12 cm, weighs 0.7 kg, reaches 1.5 m/s and runs for
more than 45 minutes on one charge.

The authors give the following reasons for using a phone instead of an onboard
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
  and battery voltage). Trained networks run on the phone with TensorFlow Lite.
- A *training pipeline* in Python and TensorFlow that turns the recorded sessions into
  training data, trains a driving policy and exports it to TensorFlow Lite.
- *Firmware* for the microcontroller, which converts the controls received over a simple
  text protocol into PWM signals for the motors, switches the indicator LEDs and sends
  the sensor readings back to the phone.


The app uses these networks in several driving modes.

*Autopilot.* The autopilot drives the robot with the conditional imitation-learning
network. The processor that runs the network (CPU, GPU or NNAPI) can be selected in the
app.

*Person following.* To follow a person, the app runs an object detector: SSD
@liu2016ssd with a MobileNet backbone @howard2017mobilenets, pretrained on the COCO
dataset @lin2014coco and quantised for faster inference on phone CPUs
@muller2021openbot.

*Point-goal navigation.* In this mode the robot drives to a goal given relative to its
starting position.

=== DonkeyCar: small-scale self-driving cars <sec:donkeycar>
DonkeyCar @donkeycar is an open-source Python platform for self-driving RC cars,
usually at 1:16 or 1:10 scale. A Raspberry Pi or an NVIDIA Jetson Nano with a
wide-angle camera sits on an off-the-shelf RC car (@fig:donkeycar) and drives its steering servo and
electronic speed controller through PWM. A person drives the car around a track from a web page or a
gamepad while images and controls are recorded; a network is then trained on a
computer and copied back to the car to drive it. The project grew out of the DIY Robocars
races and is widely used for teaching and small-car racing.

#figure(
  image("../figures/donkeycar_demo_image.jpg", width: 50%),
  caption: [A DonkeyCar: an RC car with a Raspberry Pi and a camera.],
) <fig:donkeycar>

DonkeyCar provides the following tools:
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
models), an IMU, or a behaviour input. Among them is an RNN model.

=== End-to-end driving <sec:e2e>
End-to-end driving learns the mapping from sensor input to control commands directly,
instead of chaining hand-designed perception, planning and control stages.

NVIDIA's PilotNet @bojarski2016pilotnet uses a convolutional network
that maps a single front-camera image to the steering command of a full-size car
(@fig:pilotnet). The input is a 66 × 200 pixel image in the YUV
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
the driver during recording and by the user at run time.

== Objectives <sec:objectives>
The aim of this thesis is to develop an RC car that uses a smartphone as its computer and
learns to drive around a track from camera images through imitation learning. To achieve this aim, the following objectives are defined:

+ *Vehicle platform.* Convert an Ackermann-steered RC car into an
  OpenBot-compatible robot, with a smartphone mount and an ESP32-S3 microcontroller that
  receives commands from the phone and drives the steering servo and the electronic
  speed controller (ESC).
+ *Android application.* Modify the OpenBot Android application to control the car by
  steering and throttle instead of left and right wheel speeds, and extend its features to
  forward and reverse driving.

+ *Data collection.* Prepare a test track and record driving demonstrations on it with
  the application's data-logging function, pairing each camera image with the steering,
  throttle and a command signal given by the human driver.
+ *Policy learning.* Train end-to-end driving policies by imitation learning, with
  OpenBot's conditional imitation learning network CIL-Mobile-Fast @muller2021openbot
  @codevilla2018cil, OpenBot's implementation of PilotNet and a recurrent model, supported
  by a small web application that simplifies running the training pipeline.
+ *Deployment and evaluation.* Deploy the trained models on the smartphone with
  TensorFlow Lite and evaluate them in closed loop on the track, in addition to offline
  metrics.
+ *Extensions.* Run the driving models on a newer runtime, LiteRT, and add camera-based
  driver assistance to the car: an obstacle stop and a lane departure warning based on a
  network that segments the floor and the lane tape.

== Scope <sec:scope>
The work is limited to one vehicle and one environment. A single car, the WLtoys 144001 of
@ch:platform, is driven by a single phone, a Xiaomi 14T. The driving models use only the
phone's rear camera and the high-level command; the other sensors of the phone are recorded
by the data logger but are not used as model inputs. All data were recorded and all models
were evaluated on one indoor track, a corridor marked with blue tape with two side branches
(@sec:driving-task), and the car learns four manoeuvres on it: following the corridor in
both directions, the right turn into one branch, the left turn into the other, and
reversing out of either branch.

The driving policies are learned by supervised imitation learning from human
demonstrations, with recordings under steering noise, recovery recordings and takeover
data added to the normal driving (@sec:data-collection). Reinforcement learning and
training in simulation are not used. Three end-to-end models are compared, two
single-frame models provided by OpenBot and a recurrent model adapted from DonkeyCar
(@sec:models). The models run on the phone with TensorFlow Lite on its CPU, and the
extensions of @ch:extensions run them with LiteRT. The driving models follow the track and
the command but do not react to obstacles; the obstacle stop of @ch:extensions only stops
the car and does not steer around an obstacle.

Certain areas are explicitly excluded from the scope of this thesis. The car carries no
LiDAR, depth camera or stereo camera: the camera of the phone is its only sensor for
driving, which is the premise of this work. No map is built and no simultaneous
localisation and mapping (SLAM) is used, since the models map each camera frame directly to
the steering and the throttle. High speeds are excluded for safety: the firmware limits the
throttle to a narrow band of pulse widths, so that even full throttle stays at a speed that
can be controlled indoors (@sec:fw-actuators). Only a single car is used, and multi-robot
setups are not considered. Driving outdoors, in other rooms or among moving obstacles is
also outside the scope.

== Limitations <sec:limitations-intro>
The evaluation of this thesis has several limitations, which are discussed in
@sec:learning-discussion and @sec:limitations. Each driving model was trained once, and each
of the six track segments was driven ten times per model on one evening, under one lighting
condition. The models drove with the throttle they predicted, so they also drove at
different speeds, and the distance driven before a failure was not recorded. The obstacle
detection and the lane departure warning have not yet been evaluated on the car, and the
obstacle detection measures the free floor in rows of the image rather than in centimetres,
since the camera has not been calibrated.

== Contributions <sec:contributions>
The thesis makes two main contributions.

*A recurrent driving model compared with OpenBot's networks.* The driving networks of
OpenBot see a single camera frame, which shows where the car is relative to the track but
not how it is moving. This thesis studies whether temporal context helps. A recurrent model
processes three camera frames, 100 ms apart, with a shared convolutional network and two
LSTM layers, receives the same high-level command as OpenBot's networks and is trained with
the same turn-weighted loss. It is compared with OpenBot's CIL-Mobile-Fast and PilotNet on
the same dataset of 56,492 frames recorded on the track, offline on held-out test
recordings and in 160 closed-loop trials on the car, driving forward and in reverse
(@ch:learning). The recurrent model was the best model on every offline metric but the
weakest on the track: it completed 41 of 60 trials, against 56 of 60 for CIL-Mobile-Fast,
and it needed 54 ms per frame on the phone, against 20 ms (@fig:intro-results). The offline
metrics therefore did not predict the driving result.

#figure(
  closed-loop-chart,
  caption: [Closed-loop results: successful trials out of ten per segment. S1 and S2 are the
    straights, S3 the right turn, S4 the left turn, and S5 and S6 reversing out of the two
    branches. PilotNet was trained for forward driving only.],
) <fig:intro-results>

*Obstacle detection and lane departure warning with a single camera.* The car carries no
LiDAR, depth camera, stereo camera or ultrasonic sensor: the camera of the phone is its only
sensor. From this single camera, a small U-Net segments every frame into floor, lane tape
and everything else (@fig:intro-unet). Its training labels are generated automatically from
a monocular depth estimate, following OpenBot-Fleet @muller2024fleet, so no frame had to be
labelled by hand. On the phone, the mask drives an obstacle detection, which stops the car
when the free floor in front of it becomes too short, and a lane departure warning, which
warns when the car is about to cross the lane tape. Both run in OpenBot Pilot, a new
application that runs the models with LiteRT on the phone's CPU, GPU or NPU
(@ch:extensions).

// TODO(user): replace with the preview of the final U-Net once Chapter 4 is finished, and
// add a screenshot of the OpenBot Pilot app with the obstacle stop or the lane departure
// warning on screen.
#figure(
  image("../figures/unet_preview_rows.png", width: 100%),
  caption: [Floor and lane-tape segmentation on validation frames: camera image (left),
    automatically generated label (middle) and prediction of the U-Net (right). Floor is
    green, lane tape blue and everything else red.],
) <fig:intro-unet>

// TODO(user): add the measured results of the obstacle detection and the lane departure
// warning to this paragraph once they exist.

Both contributions rest on a platform built for this work: an RC car with Ackermann
steering, converted so that the phone drives it, with new firmware for its microcontroller
and an extended OpenBot Android application (@ch:platform).

== Thesis structure <sec:structure>
The remainder of the thesis is organised as follows (@fig:system-overview).

#figure(
  {
    system-overview
    v(4pt)
    chapter-legend
  },
  caption: [Overview of the system. The colours mark the chapter that describes each part;
    the dashed parts are the extensions of @ch:extensions.],
) <fig:system-overview>

*Chapter 2 – Learning to Drive from Camera Images.* This chapter describes the track and
the driving task, the collection and processing of the dataset, the three driving models,
their loss function and their training, and evaluates the models offline and in closed loop
on the track. It presents the first contribution.

*Chapter 3 – Vehicle Platform and On-Device Deployment.* This chapter describes the car and
its conversion for phone control, the firmware of the microcontroller, the Android
application on the phone, the web application for data and training, and the inference
speed of the driving models on the phone.

*Chapter 4 – Extensions.* This chapter describes OpenBot Pilot, the floor and lane-tape
segmentation with automatically generated labels, and the obstacle detection and lane
departure warning on the phone. It presents the second contribution.

*Chapter 5 – Conclusion and Future Work.* The last chapter summarises the results of the
thesis, its limitations and the directions for future work.

The appendices list selected source code (@ch:appendix-code) and further test predictions
(@ch:appendix-eval).
