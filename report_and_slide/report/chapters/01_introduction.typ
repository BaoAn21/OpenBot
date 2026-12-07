= Introduction <ch:intro>

== Motivation
Autonomous driving has advanced rapidly over the past decade, yet the vehicles used in
both industry and academic research remain expensive to build and operate. A typical
research vehicle perceives its surroundings through a suite of complementary sensors,
including several LiDAR units, radars, surround-view cameras and a GPS/IMU unit, and even
small-scale research cars carry a dedicated onboard computer, such as a Raspberry Pi or an
NVIDIA Jetson, which can be hard to obtain and adds to the cost.

The camera, by contrast, is the least expensive automotive sensor while carrying the
most information about the scene, and it is the primary sense through which humans
drive. Whether cameras alone are sufficient for autonomous driving remains an open
question in industry: Waymo, which operates driverless robotaxis, combines LiDAR, radar
and cameras @waymo2024sixth, whereas Tesla has removed radar and ultrasonic sensors from
its vehicles and relies on eight cameras, without LiDAR or high-definition maps, for its
supervised driver-assistance system @tesla_vision @karpathy2021cvpr. In academic
research, early work on end-to-end learning demonstrated that a single front-facing camera
is sufficient to learn a steering policy directly from human demonstrations,
with PilotNet @bojarski2016pilotnet a research paper from Nvidia team.
At the same
time, modern smartphones integrate a high-quality camera, an inertial measurement unit
and a processor capable of running neural networks in real time, which allows a phone to
serve as the complete sensing and computing unit of a small robot @muller2021openbot. A
smartphone mounted on a radio-controlled (RC) car therefore offers a low-cost platform on
which camera-only autonomous driving can be studied without dedicated sensors or
computers.

Motivated by these observations, this thesis investigates whether a RC car, which sees its environment solely through the monocular
camera of a smartphone and performs all computation on that phone, can learn to drive
around a track from human demonstrations. The vehicle
learns to predict steering and throttle directly from camera images, with
high-level commands, for both forward and reverse driving.

== Objectives
The aim of this thesis is to develop a RC car that uses a smartphone as computer and learns to drive around a track from camera images through
imitation learning. To achieve this aim, the following objectives are defined:

+ *Vehicle platform.* Convert an Ackermann-steered RC car into an
  OpenBot-compatible robot, with a smartphone mount and an ESP32-S3 microcontroller that
  receives commands from the phone and drives the steering servo and the electronic
  speed controller (ESC).
+ *Android Application* Modify the OpenBot Android application
, to control the car by steering and throttle instead of
  left and right wheel speeds, and extend its command set with turn indicators and
  reverse driving.

+ *Data collection.* Prepare a test track and record driving demonstrations on it with
  the application's data-logging function, pairing each camera image with the steering,
  throttle and high-level command given by the human driver.
+ *Policy learning.* Train end-to-end driving policies by imitation learning, with the
  conditional imitation learning network `cil_mobile_fast` @muller2021openbot
  @codevilla2018cil, and rnn model, supported by a small web application that
  simplifies running the training pipeline.
+ *Deployment and evaluation.* Deploy the trained models on the smartphone with
  TensorFlow Lite and evaluate them in closed loop on the track, in addition to offline
  metrics.

== Contributions
The main contributions of this thesis are:

- *An Ackermann-steering extension of OpenBot.* The OpenBot Android application and its
  serial protocol are extended from differential drive to steering-and-throttle control,
  with turn-indicator and reverse commands. Together with new firmware for an ESP32-S3
  board that drives a steering servo and an ESC, this allows RC car to
  be driven by a smartphone, with the phone as the only sensor and computer on the
  vehicle.
- *A camera-only driving dataset and training pipeline.* Driving demonstrations recorded
  on a purpose-built track, organised into sessions, and a pipeline that turns them into
  training data for end-to-end policies, accompanied by a lightweight web interface for
  running it.
- *A closed-loop evaluation of camera-only imitation learning on a real vehicle.*
  Three models, OpenBot's conditional imitation learning model CIL-Mobile-Fast, OpenBot's
  implementation of PilotNet and a recurrent model adapted from DonkeyCar, are trained on
  this data, deployed on the phone and evaluated on the physical track. CIL-Mobile-Fast
  completed 56 of 60 trials, including every forward trial, while the recurrent model,
  although best on the offline metrics, completed only 41 of 60.

== Thesis outline
The remainder of the thesis is organised as follows:
- @ch:background reviews OpenBot, DonkeyCar and the related work on end-to-end driving.
- @ch:hardware describes the vehicle and the modifications made to it.
- @ch:firmware describes the firmware of the microcontroller and its serial protocol.
- @ch:app describes the Android application on the phone and the web application on the
  training computer.
- @ch:dataset describes the track, the collection of the driving data and its processing.
- @ch:training describes the driving models and how they are trained.
- @ch:results presents the offline and closed-loop evaluation of the models.
- @ch:conclusion concludes the thesis and outlines future work.
