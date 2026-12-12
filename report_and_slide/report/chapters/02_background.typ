#import "../template.typ": ai-added, ai-inline, docx-note

= Background and Related Work <ch:background>

This chapter reviews the background on which the thesis builds. @sec:classical describes
the classical, hand-designed approach to line following and the experience with it in the
previous phase of this thesis. @sec:e2e introduces end-to-end driving, and @sec:il the imitation learning setting and its main difficulty, the
distribution shift between training and deployment. @sec:cil-bg and @sec:temporal discuss
two extensions of the basic approach that are studied in this thesis: conditioning the
policy on a high-level command, and giving it a short history of frames. @sec:eval-bg
reviews how driving policies are evaluated. @sec:platforms surveys small-scale platforms
for learning-based driving, in particular OpenBot and DonkeyCar, on which this work is
based, and @sec:phone-inference discusses on-device inference on smartphones.
@sec:adopted summarises which elements are adopted in this work, and @sec:bg-summary
concludes the chapter.

== Classical Computer Vision for Line Following <sec:classical>
Before deep learning, camera-based lane following was usually built as a chain of
hand-designed stages: the lane markings are detected in the image with features chosen by
an engineer, a path is derived from them, and a controller steers the vehicle along the
path. NVIDIA describes this explicit decomposition into lane marking detection, path
planning and control as the alternative to its end-to-end network, and motivates the
end-to-end approach by the wish to avoid recognising human-designated features, such as
lane markings, and writing a collection of "if, then, else" rules based on them
@bojarski2016pilotnet.

In the previous phase of this thesis, two such classical methods were implemented to follow
a line of coloured tape on the floor with the camera of a phone, using a reduced build of
the OpenCV library on the phone. The robot of that phase was a different, differential-drive
robot.

*Colour-based method.* This method follows the computer vision autopilot of DonkeyCar
@donkeycar and consists of four steps:

+ *Region of interest.* A horizontal band of the image in front of the robot is selected;
  its position and height are parameters.
+ *Colour threshold.* The band is converted to the HSV colour space, and a threshold on hue,
  saturation and value separates the colour of the tape from the floor, which gives a
  binary mask (@fig:stage2-colour).
+ *Histogram.* The mask is summed column by column; the peak of this histogram is where most
  tape pixels lie.
+ *Steering.* The steering command is computed from the offset between the peak and the
  centre of the image.

// TODO(user): the photo in (a) shows a small sparkle mark in its bottom-right corner (the
// mark of an image edited with Gemini); use the original photo if you still have it.
#figure(
  {
  set par(justify: false)
  grid(
    columns: 2,
    gutter: 10pt,
    align: horizon + center,
    image("../figures/stage2_line_path.jpg", height: 5.5cm),
    image("../figures/stage2_line_mask.png", height: 5.5cm),
    [(a) Camera image of the tape line], [(b) Binary mask after the HSV threshold],
  )
  },
  caption: [Colour-based line following in the previous phase of this thesis.],
) <fig:stage2-colour>

*Edge-based method.* This method uses the edges of the line, or of the corridor, instead of
its colour:

+ *Region of interest.* As in the colour-based method.
+ *Edge detection.* The Canny detector marks the pixels where the brightness changes
  abruptly.
+ *Line segments.* The probabilistic Hough transform joins these edge pixels into straight
  segments, each given by its end points $(x_1, y_1, x_2, y_2)$.
+ *Line selection.* Segments whose direction $theta = op("atan2")(y_2 - y_1, x_2 - x_1)$
  differs too much from the robot's direction of travel are discarded, and the longest
  remaining segment, of length $L = sqrt((x_2 - x_1)^2 + (y_2 - y_1)^2)$, is used as the
  guide (@fig:stage2-edges).

#figure(
  image("../figures/stage2_edge_steps.png", width: 100%),
  caption: [Edge-based line detection tested in Python on a synthetic image: (1) Canny
    edges, (2) line segments found by the Hough transform (red), (3) segments kept by the
    direction filter (green).],
) <fig:stage2-edges>

The experiments of that phase showed the limits of both methods. The colour threshold was
accurate and stable as long as the environment was controlled, but it was strongly affected
by the intensity of the light and by colour noise from the surroundings. The edge-based
method needs no special coloured tape and can use the edge of a wall or a kerb, but it was
sensitive to environmental noise such as shadows and cluttered backgrounds. Both methods, as
designed, also follow a single line and have no notion of which way to go at a junction.
These limits motivate the learning-based approach of this phase, in which the mapping from
images to controls is learned from demonstrations (@sec:e2e), and in which changes of
lighting and the choice at a junction can be covered by the training data and by a command
input. A colour threshold of this kind is still used in @ch:extensions, but only offline, to
generate training labels for a segmentation network.

== End-to-End Driving <sec:e2e>
End-to-end driving learns the mapping from sensor input to control commands directly,
instead of chaining hand-designed perception, planning and control stages. In a
modular pipeline, each stage, such as lane detection, localisation, path planning and a
feedback controller, is designed and tuned separately, and errors of one stage propagate to
the next. An end-to-end policy instead is a single function, usually a neural network,
trained to output the controls that a human driver would have produced for the same
input.

The idea dates back to ALVINN @pomerleau1989alvinn, a small fully connected
network that steered a vehicle on roads from low-resolution camera and laser range images in
the late 1980s, and to DAVE @muller2005dave, which learned obstacle avoidance for a small
off-road robot from a pair of cameras. NVIDIA's PilotNet @bojarski2016pilotnet revived the
approach with a deep convolutional network that maps a single front-camera image to the
steering command of a full-size car (@fig:pilotnet). The input is a 66 × 200 pixel image in
the YUV colour space, which a fixed normalisation layer scales before five convolutional
layers: three with 5 × 5 kernels and a stride of 2 (24, 36 and 48 filters), and two with
3 × 3 kernels and no stride (64 filters each). Three fully connected layers of 100, 50 and
10 units lead to a single output. The network has about 250,000 parameters and was trained
with the mean squared error on about 72 hours of human driving, sampled at 10 frames per
second. Later analysis showed that the trained network attends to road features
such as lane markings and road edges without being told to @bojarski2017explaining.

#figure(
  image("../figures/pilotnet_architecture.jpg", width: 50%),
  caption: [Architecture of PilotNet @bojarski2016pilotnet.],
) <fig:pilotnet>

Both OpenBot's and DonkeyCar's networks, which are used in this thesis, follow this
pattern: a stack of convolutional layers followed by fully connected layers that output the
controls.

CIL-Mobile-Fast, the OpenBot network used in this thesis as the single-frame model
(@sec:cil), follows the same pattern but differs from PilotNet in several respects:

- *Command input.* PilotNet sees only the image, so it can follow a road but cannot be told
  where to go. CIL-Mobile-Fast also receives a high-level command, processed by a small
  network and fused with the image features.
- *Outputs.* PilotNet predicts the steering only. CIL-Mobile-Fast predicts two values, the
  left and right wheel speeds in OpenBot and the steering and throttle in this work, so it
  controls the speed as well.
- *Down-sampling.* PilotNet's last two convolutional layers keep the resolution, so the
  feature map passed to the fully connected layers grows with the input image. At OpenBot's
  input size of 256 × 96 pixels, PilotNet has 9.6 million parameters @muller2021openbot.
  CIL-Mobile-Fast uses a stride of 2 in all five convolutional layers (32, 32, 64, 64 and
  128 filters), which reduces the image to 2 × 7 × 128 features, and it has 1.3 million
  parameters.

Trained on the same data and run on the same phone, OpenBot's network reached the goal more
often than PilotNet (89 % against 83 % success) with seven times fewer parameters, although
PilotNet ran faster (60 against 47 frames per second) @muller2021openbot.

== Imitation Learning and Distribution Shift <sec:il>
Training a driving policy from human demonstrations is an instance of imitation learning.
In its simplest form, behavioural cloning (BC), the demonstrations are treated as a
supervised dataset of observation–action pairs $(o_i, a_i)$, and a policy $pi_theta$ is
trained to minimise a loss $ell(pi_theta (o_i), a_i)$ over the dataset. This is exactly the
setting of PilotNet and of the models in this thesis, where the observation is a camera
image (and a command) and the action is the steering and throttle.

Behavioural cloning suffers from a well-known mismatch between training and deployment
@pomerleau1989alvinn @ross2011dagger @ross2010efficient. The policy is trained only on
states visited by the human driver, who stays close to the ideal path. When the policy
drives, its own small errors move the vehicle into states that the driver never visited,
for example closer to the edge of the track or at an angle to it. In such states the
policy's predictions are less reliable, its errors grow, and they compound over time. Ross
and Bagnell showed that, in the worst case, the expected error of behavioural cloning grows
quadratically with the length of the task, rather than linearly as in ordinary supervised
learning @ross2010efficient. This effect is also called covariate shift.

Several practical remedies have been proposed, and they are used in this thesis:

- *Recovery data.* Already ALVINN @pomerleau1989alvinn synthesised training images of the
  vehicle shifted and rotated away from the road centre, labelled with the steering that
  brings it back. PilotNet used additional side cameras for the same purpose
  @bojarski2016pilotnet. In this thesis, recovery situations are recorded directly by
  placing the car in unusual positions (@sec:recovery).
- *Noise injection.* DART @laskey2017dart injects noise into the demonstrator's commands
  during data collection, so that the demonstrations contain the demonstrator's corrections
  from slightly perturbed states, while the recorded labels remain the demonstrator's
  intended actions. OpenBot uses the same idea @muller2021openbot, and it is used in this
  thesis (@sec:noise).
- *Dataset aggregation (DAgger).* DAgger @ross2011dagger lets the learned policy drive,
  collects the states it visits, asks the expert for the correct action in these states,
  and retrains on the aggregated dataset. Iterating this procedure provably reduces the
  compounding of errors. The takeover data of this thesis (@sec:takeover-data) follow this
  idea in a practical form: a person corrects the policy only when it is about to fail.

== Conditional Imitation Learning <sec:cil-bg>
Image-to-control alone cannot decide which way to go at a junction: the same image can be
followed by a left turn or by driving straight, depending on the driver's intention.
Codevilla et al. @codevilla2018cil add a high-level command as an extra input and train the
network to follow it; in their architecture each command selects its own output branch.
At test time, the command is given by a route planner or by a user, which makes
the policy controllable.

OpenBot uses a lighter form: the command passes through a small network that is fused with
the image features, and is fed again into the final layers @muller2021openbot. In this
thesis the command is the car's indicator state (left, right or reverse), set by the driver
during recording and by the user at run time (@sec:app-control).

Conditional imitation learning inherits the limitations of behavioural cloning. Codevilla
et al. later showed that its performance degrades for longer routes and denser traffic,
that it is sensitive to dataset bias, and that results vary considerably between training
runs with different random seeds @codevilla2019limitations. The latter observation is
relevant for the interpretation of the results of this thesis, in which each model was
trained only once (@sec:threats).

== Temporal Models for Driving <sec:temporal>
A single image shows where the vehicle is relative to the road, but not how it is moving.
Models that see several frames can, in principle, infer the speed and yaw rate of the
vehicle and react to them. Xu et al. @xu2017fcnlstm combined a fully convolutional network
with an LSTM @hochreiter1997lstm to predict future vehicle motion from large-scale dashcam
video, and showed that temporal context improves prediction. DonkeyCar @donkeycar offers
several temporal pilots for small cars, including a recurrent model that applies the same
convolutional network to each of a few consecutive frames and combines the per-frame
features with LSTM layers, and a 3D-convolutional model.

Temporal models have costs, too. They need more computation per decision, which is
critical on a phone, and they can learn to rely on the past actions implicitly contained in
the frame history rather than on the scene, a form of causal confusion. Whether temporal
context helps a small car on an indoor track is one of the questions studied in this thesis
(RQ2).

== Offline and Closed-Loop Evaluation <sec:eval-bg>
A driving policy can be evaluated in two ways. In offline evaluation, the policy's
predictions are compared with the recorded human actions on held-out test data, using
metrics such as the mean squared or absolute error. Offline evaluation is cheap and
repeatable, but it only measures how well the policy imitates the driver on the driver's own
states. In closed-loop (online) evaluation, the policy drives the vehicle, and success is
measured by whether it completes a route, how far it drives between failures, or how often a
person must intervene.

Because of the distribution shift discussed in @sec:il, the two can disagree. Codevilla et
al. @codevilla2018offline systematically compared offline metrics with closed-loop driving
performance in simulation and found that the commonly used prediction error correlates only
weakly with driving quality; metrics that focus on the sign of the steering or that weight
errors by the speed correlate better, but none is a reliable substitute for closed-loop
testing. OpenBot reports the same for its real robots and proposes two steering metrics,
which are used in this thesis (@sec:offline-eval) @muller2021openbot. The closed-loop
protocol of this thesis follows OpenBot's, adapted to the track and manoeuvres of this work
(@sec:closed-loop).

== Small-Scale Platforms for Learning-Based Driving <sec:platforms>
Small-scale vehicles make it possible to collect data, train and test policies on real
hardware at low cost and low risk. Representative platforms are summarised in
@tab:platforms; OpenBot and DonkeyCar, on which this work is based, are described in more
detail below.

#figure(
  {
  set text(size: 0.85em)
  set par(justify: false)
  table(
    columns: (1.1fr, 1fr, 1fr, 1.3fr, 1.2fr),
    align: left,
    table.header([*Platform*], [*Vehicle*], [*Onboard computer*], [*Main sensors*],
      [*Typical use*]),
    [OpenBot @muller2021openbot], [3D-printed differential-drive body], [Smartphone],
      [Phone camera and sensors, wheel odometry, sonar], [Navigation, person following,
      education],
    [DonkeyCar @donkeycar], [1:16–1:10 RC car], [Raspberry Pi / Jetson Nano],
      [Wide-angle camera (optional IMU, LiDAR)], [Racing, teaching],
    [F1TENTH @okelly2020f1tenth], [1:10 RC car], [NVIDIA Jetson], [2D LiDAR, depth camera,
      IMU], [Autonomous racing, control, RL],
    [Duckietown @paull2017duckietown], [Small differential-drive robot],
      [Raspberry Pi / Jetson Nano], [Monocular camera], [Autonomy education],
    [AWS DeepRacer @balaji2020deepracer], [1:18 car], [Onboard Intel CPU], [Camera(s),
      optional LiDAR], [Reinforcement learning, sim-to-real],
    [MIT RACECAR @karaman2017racecar], [1:10 RC car], [NVIDIA Jetson], [LiDAR, cameras,
      IMU], [Education, research],
    [This work], [1:14 RC car (Ackermann)], [Smartphone], [Phone camera only], [Imitation
      learning, forward and reverse],
  )
  },
  caption: [Representative small-scale platforms for learning-based driving.],
) <tab:platforms>

=== OpenBot <sec:openbot>
OpenBot @muller2021openbot uses the smartphone as the brain of a small robot
(@fig:openbot). A modern phone already has a good camera, an IMU, GPS, wireless
connectivity and a processor that can run neural networks in real time, so the robot body
only has to provide wheels, motors and a microcontroller. The body is 3D-printed, costs
about \$50, and drives four wheels as a differential-drive vehicle: the left and right
wheels are set independently. An Arduino Nano on the body drives the motors, reads the
wheel encoders, sonar and battery voltage, and talks to the phone over a USB serial link.

// TODO(user): give the source of the photo (docx note 5).
#figure(
  image("../figures/openbot_demo_image.jpg", width: 85%),
  caption: [OpenBot project @muller2021openbot.],
) <fig:openbot>

The body is built from cheap, readily available parts @muller2021openbot:

- *Chassis.* A 3D-printed chassis, about \$5 of material, which holds the four wheels and
  the phone.
- *Drive.* Four DC motors with wheels, driven by an L298N motor driver.
- *Optional sensors.* LM393 optical speed sensors, which read encoder disks on the front
  wheels for wheel odometry, and a sonar sensor.
- *Optional PCB.* A custom printed circuit board with two TI DRV8871 motor drivers and
  battery monitoring replaces the hand wiring and shortens assembly when several robots are
  built.

The finished robot measures 24 × 15 × 12 cm, weighs 0.7 kg, reaches 1.5 m/s and runs for
more than 45 minutes on one charge.

The authors give the following reasons for using a phone instead of an onboard computer:

- *Sensing.* A phone carries an HD camera, an IMU, GPS and further sensors that low-cost
  robots usually lack.
- *Computation.* Modern phones have powerful CPUs and GPUs, and some include dedicated
  accelerators for neural-network inference.
- *Communication.* WiFi, Bluetooth and mobile data are built in.
- *Renewal and cost.* Phones gain better cameras, processors and sensors every year, and
  second-hand phones are cheap enough to be given a second life as robot brains.
- *Software ecosystem.* Android provides the drivers for all phone sensors, maintained
  without any effort from the robotics community.

The software stack has three parts:

- An *Android app* that connects to the body, shows the camera feed together with the
  predicted controls and the inference time, and records driving data while a person drives
  with a Bluetooth game controller. The data logger stores the camera images together with
  the phone's sensors (gyroscope, accelerometer, magnetometer, ambient light, barometer and
  GPS) and the readings of the body (wheel odometry, sonar distance and battery voltage).
  Trained networks run on the phone with TensorFlow Lite.
- A *training pipeline* in Python and TensorFlow that turns the recorded sessions into
  training data, trains a driving policy and exports it to TensorFlow Lite.
- *Firmware* for the microcontroller, which converts the controls received over a simple
  text protocol into PWM signals for the motors, switches the indicator LEDs and sends the
  sensor readings back to the phone.

The app uses these networks in several driving modes. In autopilot mode, the robot is
driven by the conditional imitation-learning network; the processor that runs the network
(CPU, GPU or NNAPI) can be selected in the app. For person following, the app runs an
object detector: SSD @liu2016ssd with a MobileNet backbone @howard2017mobilenets, pretrained
on the COCO dataset @lin2014coco and quantised for faster inference on phone CPUs
@muller2021openbot. In point-goal navigation mode, the robot drives to a goal given relative
to its starting position.

=== DonkeyCar <sec:donkeycar>
DonkeyCar @donkeycar is an open-source Python platform for self-driving RC cars, usually at
1:16 or 1:10 scale. A Raspberry Pi or an NVIDIA Jetson Nano with a wide-angle camera sits on
an off-the-shelf RC car (@fig:donkeycar) and drives its steering servo and electronic speed
controller through PWM. A person drives the car around a track from a web page or a gamepad
while images and controls are recorded; a network is then trained on a computer and copied
back to the car to drive it. The project grew out of the DIY Robocars races and is widely
used for teaching and small-car racing.

// TODO(user): give the source of the photo (docx note 5).
#figure(
  image("../figures/donkeycar_demo_image.jpg", width: 50%),
  caption: [A DonkeyCar: an RC car with a Raspberry Pi and a camera @donkeycar.],
) <fig:donkeycar>

DonkeyCar provides the following tools:

- *Command-line tool.* Creates the application folder of a car, with its configuration
  file, and runs training on a computer.
- *Web controller and gamepad.* A web page served by the car lets it be driven from the
  browser of a phone or computer; a gamepad can be used instead.
- *Simulator.* A Unity-based simulator allows data collection, training and testing
  without hardware.

A complete car costs about \$250 @muller2021openbot. DonkeyCar offers several Keras network
types: the basic linear model regresses steering and throttle from one image (similar to
OpenBot), the categorical model predicts them as bins, and others add sequences of frames
(recurrent or 3D-convolutional models), an IMU, or a behaviour input. Among them are a
memory model and an RNN model.

=== Other Platforms <sec:other-platforms>
F1TENTH @okelly2020f1tenth and the MIT RACECAR @karaman2017racecar are 1:10-scale cars with
an NVIDIA Jetson and a LiDAR, aimed at autonomous racing and control education; their
sensor suites are closer to full-size research vehicles and correspondingly more expensive.
Duckietown @paull2017duckietown is an education platform of small camera-only robots driving
in a miniature city with standardised road tiles. AWS DeepRacer @balaji2020deepracer is a
1:18-scale car designed for reinforcement learning in simulation and transfer to the real
car. Compared with these platforms, the vehicle of this thesis has the smallest sensor
suite, a single phone camera, and no computer other than the phone (@fig:other-platforms).

// TODO(user): give the source of each photo in the caption.
#figure(
  {
  set par(justify: false)
  grid(
    columns: 3,
    gutter: 8pt,
    align: horizon + center,
    image("../figures/f1tenth_car.jpg", height: 3.2cm),
    image("../figures/deepracer.jpg", height: 3.2cm),
    image("../figures/duckietown_car.jpg", height: 3.2cm),
    [(a) F1TENTH], [(b) AWS DeepRacer], [(c) Duckietown],
  )
  },
  caption: [Other small-scale platforms for learning-based driving: (a) an F1TENTH car with
    its LiDAR @okelly2020f1tenth, (b) the AWS DeepRacer @balaji2020deepracer, (c) a robot in
    Duckietown @paull2017duckietown.],
) <fig:other-platforms>

== Deep Learning Inference on Smartphones <sec:phone-inference>
Running a driving policy on a phone requires the network to process each camera frame
within a few tens of milliseconds. Mobile deep learning frameworks such as TensorFlow Lite
convert a trained model into a compact format and execute it on the phone's CPU, or delegate
it to the GPU or to a dedicated neural processing unit through Android's Neural Networks
API (NNAPI). Architectures designed for mobile devices, such as MobileNets
@howard2017mobilenets, reduce computation with depthwise-separable convolutions, and
quantisation to 8-bit integers further reduces model size and latency @jacob2018quant.
Benchmarks of mobile AI accelerators show large differences between phones and between
delegates @ignatov2019aibench, so that the speed of a model must be measured on the target
device.

TensorFlow Lite is also the runtime of OpenBot: a network trained with TensorFlow on a
computer is converted into a compact `.tflite` file, which the Android application loads and
runs on the phone, and the processor that runs it, the CPU, the GPU or the NNAPI, can be
selected in the application @muller2021openbot. The robot application of this thesis keeps
this runtime in the version used by OpenBot, TensorFlow Lite 2.4.0 (@sec:app-build). LiteRT,
a newer runtime, loads the same `.tflite` files; it is used by the application of
@ch:extensions, which can run a model on the CPU, the GPU or the NPU of the phone
(@sec:pilot). In this thesis, the models are converted with their weights stored as 8-bit
integers (@sec:deployment) and run on the CPU of a Xiaomi 14T, and their inference time is
measured as part of the evaluation (@sec:speed).

== Elements Adopted in This Work <sec:adopted>
Neither platform is used unchanged. This section summarises what the system in this thesis
takes from each of them; the adaptations are described in the chapters referred to.

From OpenBot:

- *The smartphone as onboard computer.* The OpenBot Android app is the basis of the robot
  software: camera handling, the data logger and its recording format, game-controller
  driving, model management and on-device inference with TensorFlow Lite. The control
  representation was changed from wheel speeds to steering and throttle throughout the app,
  and new autopilot screens were added (@sec:android).
- *The training pipeline.* Data preparation, image augmentation, training and export to
  TensorFlow Lite follow OpenBot's pipeline, extended with a web application for managing
  recorded sessions and training runs (@sec:webapp).
- *The single-frame models and the evaluation protocol.* CIL-Mobile-Fast and
  OpenBot's PilotNet implementation are used as provided (@sec:architectures), and the
  offline metrics and closed-loop protocol follow OpenBot (@sec:eval-method).

From DonkeyCar:

- *The vehicle.* Following DonkeyCar, the robot is an off-the-shelf RC car with a steering
  servo and an electronic speed controller driven by PWM, controlled with steering and
  throttle, instead of OpenBot's differential-drive body (@sec:hardware).
- *The recurrent model.* The third policy of this thesis is adapted from DonkeyCar's RNN
  pilot, which processes a short sequence of frames with a shared convolutional network and
  LSTM layers. In this work, its loss function is changed and a command input is added
  (@sec:rnn).

== Chapter Summary <sec:bg-summary>
This chapter introduced end-to-end driving, in which a single network maps camera images to
controls, and its training by imitation learning. The main difficulty of imitation
learning, the distribution shift between the driver's states and the policy's own states,
motivates the noise-injected, recovery and takeover data used in this thesis, and it also
explains why offline metrics can be poor predictors of closed-loop driving. Conditional
imitation learning makes a policy controllable at junctions, and temporal models give it
information about the vehicle's motion. Among the small-scale platforms reviewed, OpenBot
provides the smartphone-based software stack and DonkeyCar the RC-car vehicle concept and
the recurrent pilot, which this thesis combines.
