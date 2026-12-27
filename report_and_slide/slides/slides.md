---
theme: default
title: Deep Learning on Smartphones for Autonomous Vehicles
info: Graduation thesis defense, Tran Cao Bao An (2370297)
transition: slide-left
colorSchema: light
mdc: true
fonts:
  provider: none
  sans: Inter Variable
  mono: JetBrains Mono
layout: hero
light: true
---

<!--
DRAFT deck built from the report. 20-minute talk.

Style: HCMUT navy/blue. layouts/hero.vue = photo slides (title, part dividers, thank you);
slide-top.vue / slide-bottom.vue = header and footer on every other slide. Put
`part: <name>` in a slide's frontmatter to show the part name in the header.

Time budget (sum ≈ 20 min, without long videos):
  Intro (1-3)            2:00
  Part 1 Platform        5:00
  Part 2 Learning        4:30
  Part 3 Evaluation      4:30
  Part 4 Driver assist   2:30
  Wrap-up                1:30
Every video costs time: keep clips at 10-20 s, or cut a slide (candidates: web app,
inference speed, recurrent model) if the demos run long.

Video placeholders: <DemoVideo todo="..." />. When a clip is ready, put it in
public/videos/ (H.264, see README) and change it to <DemoVideo src="/videos/clip.mp4" />.

[0:30] Introduce yourself and the title in one sentence:
"I built a small RC car whose only sensor and only computer is a smartphone, and it
learns to drive from my demonstrations."
-->

<div class="logo-chip"><img src="/hcmut_logo.png" /></div>

<div class="kicker">Master's thesis</div>

# Deep Learning Application on Smartphones for Autonomous Vehicles

<div class="people">
Student: <b>Tran Cao Bao An</b> (2370297)<br/>
Supervisor: <b>Dr. Le Trong Nhan</b><br/>
Reviewer: <b>TODO</b><br/>
Committee: <b>TODO</b><br/>
<span class="small">Faculty of Computer Science and Engineering · Ho Chi Minh City University of Technology</span>
</div>

---
layout: hero
light: true
---

# Introduction

---
part: Motivation
---

# Autonomous driving

<div class="grid grid-cols-4 gap-5 mt-8 intro-big">
  <figure class="intro-card"><img src="/fig/waymo_car.jpg" /><h3>Robotaxi · Waymo</h3><ul class="facts"><li>Since <b>2009</b> (Google project)</li><li><b>≈ 4,000</b> robotaxis, <b>500,000</b> paid rides a week</li></ul></figure>
  <figure class="intro-card"><img src="/fig/tesla_cybercab_robotaxi.jpg" /><h3>Robotaxi · Cybercab</h3><ul class="facts"><li>Public rides since <b>Sep 2026</b></li><li><b>≈ 1,760</b> Cybercabs in Austin, Dallas, Miami</li></ul></figure>
  <figure class="intro-card"><img src="/fig/avride_shipping_robot.jpg" /><h3>Delivery · Avride</h3><ul class="facts"><li>Since <b>2017</b></li><li>Sidewalk robots in Jersey City, Austin, Dallas</li></ul></figure>
  <figure class="intro-card"><img src="/fig/rdog_robot.jpg" /><h3>Delivery · R-dog</h3><ul class="facts"><li>Robot.com (Kiwibot), since <b>2017</b></li><li><b>1.7 M</b> robot tasks done</li></ul></figure>
</div>




<!--
[0:40] Set the scene before the problem. Self-driving is no longer only research:
robotaxis carry passengers, and small robots, closer to the car of this thesis, deliver
on city sidewalks. Waymo: driverless robotaxis with LiDAR, radar and cameras. Cybercab: Tesla's two-seat
robotaxi without steering wheel or pedals, cameras only, carrying passengers in Austin since
3 Sep 2026 (Dallas since 19 Nov). Avride: sidewalk robots delivering Uber Eats orders in
Jersey City since Feb 2025. R-dog: Robot.com's legged delivery robot, still a concept,
deployment planned for 2027. Then: all of them must see the
road and decide how to drive - which is what this thesis studies, on a small car with
only a phone.
-->

---
part: Motivation
---

<v-switch at="0">
<template #0>

# Research platform

<div class="grid grid-cols-3 gap-x-6 gap-y-3">
  <figure class="platform-card"><img src="/fig/openbot_demo_image.jpg" /><h3>OpenBot</h3><p>Smartphone</p></figure>
  <figure class="platform-card"><img src="/fig/donkeycar_trim.jpg" /><h3>DonkeyCar</h3><p>Raspberry Pi / Jetson Nano</p></figure>
  <figure class="platform-card"><img src="/fig/deepracer_trim.jpg" /><h3>AWS DeepRacer</h3><p>onboard Intel CPU</p></figure>
  <figure class="platform-card"><img src="/fig/f1tenth_car.jpg" /><h3>F1TENTH</h3><p>NVIDIA Jetson · LiDAR</p></figure>
  <figure class="platform-card"><img src="/fig/duckietown_car.jpg" /><h3>Duckietown</h3><p>Raspberry Pi / Jetson Nano</p></figure>
  <figure class="platform-card"><img src="/fig/MIT_racecar.jpg" /><h3>MIT RACECAR</h3><p>NVIDIA Jetson · LiDAR</p></figure>
</div>

</template>
<template #1>

# Research platform - pricing

<div class="price-table">

| Platform | Onboard computer | Cost |
|---|---|--:|
| Duckietown (Duckiebot) | NVIDIA Jetson | ≈ $770 |
| AWS DeepRacer | Intel Atom | $400 |
| DonkeyCar | Raspberry Pi | $250 |
| JetBot | NVIDIA Jetson | $250 |
| OpenBot | Smartphone (not included) | $50 |

<div class="lead text-center mt-3">Pricing of each platform</div>

</div>

</template>
</v-switch>

<!--
[0:30] Small-scale cars on which learning-based driving is studied on real hardware at low
cost and low risk. Most carry their own computer (Raspberry Pi, Jetson, Intel); OpenBot uses
a smartphone instead.
[click] Prices of these platforms:
[1:00] Small self-driving platforms carry their own computer and cost $250-$770.
If the phone is the camera and the computer, the body only needs actuators and a
microcontroller. The phone is not counted: you already own one, or use an old one.
Classical computer vision (tried in the previous phase) breaks when the lighting or the
obstacles change; learning-based driving learns the mapping from images to controls.
-->

---
layout: hero
light: true
---

# Related work

---
part: Related work
---

# Related work: OpenBot

<div class="grid grid-cols-12 gap-6 items-center">
<div class="col-span-4">

<div class="lead mb-4">A framework that turns a <b>smartphone</b> into the brain of a small robot car.</div>

It includes:

- **Android app** for driving, data logging and running the model
- **Firmware** for the microcontroller that drives the motors
- **Data pipeline:** collection, processing and training
- **Model code:** single-frame architectures

</div>
<div class="col-span-5">
  <img src="/fig/openbot_car.jpg" class="photo w-full object-contain" />
</div>
<div class="col-span-3 grid grid-cols-2 gap-2">
  <img src="/fig/OpenBot_mainscreen.jpg" class="photo h-36 w-full object-contain" />
  <img src="/fig/screenshot_openbot.jpg" class="photo h-36 w-full object-contain" />
  <img src="/fig/screenshot_openbot_2.jpg" class="photo h-36 w-full object-contain" />
  <img src="/fig/screenshot_openbot_autopilot.jpg" class="photo h-36 w-full object-contain" />
</div>
</div>

<!--
DRAFT. OpenBot: the phone gives camera, IMU, compute and WiFi; the body is a ~$50
3D-printed differential-drive robot. Everything is open source. This work reuses the app,
the training pipeline and the CIL-Mobile-Fast model, and changes them for a car with steering.
-->

---
part: Related work
---

# Why a smartphone?

<div class="lead mt-6">

- Everyone already owns a smartphone
- Built-in camera, IMU, GPS, WiFi, Bluetooth, ...
- Strong CPU, GPU and NPU

</div>

<img src="/fig/bluetooth_symbol.png" class="scatter" style="top: 18rem; left: 6rem; height: 6rem;" />
<img src="/fig/xiaomi14T.jpg" class="scatter" style="top: 6.5rem; right: 13rem; width: 11rem;" />
<img src="/fig/wifi_symbol.png" class="scatter" style="top: 8rem; right: 3.5rem; width: 7.5rem;" />
<img src="/fig/smartphone_CPU.jpg" class="scatter" style="top: 17rem; left: 16rem; height: 8rem;" />

<!--
DRAFT. OpenBot's argument for the phone as the robot's brain. Our phone: Xiaomi 14T
(Dimensity 8300-Ultra, Mali-G615 GPU, NPU 780).
-->

---
part: Related work
---

# Related work: DonkeyCar

<div class="grid grid-cols-5 gap-8 items-center">
<div class="col-span-2">

<div class="lead mb-4">A framework for autonomous RC cars on a <b>Raspberry Pi</b>, written fully in <b>Python</b>.</div>

- **Simulation environment** for collecting data and testing without the car
- **Data collection and training pipeline**
- **Model architectures:** single-frame, recurrent (RNN), multi-frame (3D CNN), memory, categorical, ...

</div>
<div class="col-span-3 grid grid-cols-2 gap-3">
  <img src="/fig/donkeycar_trim.jpg" class="photo h-56 w-full object-contain" />
</div>
</div>

<!--
DRAFT. A Raspberry Pi or Jetson Nano and a wide-angle camera on an off-the-shelf 1:16-1:10
RC car, driving the steering servo and ESC by PWM. About $250 for a complete car. Grew out
of the DIY Robocars races. The recurrent model of this thesis comes from DonkeyCar's RNN.
-->

---
part: Related work
---

# Related work: NVIDIA PilotNet

<div class="lead mb-5">Both <b>OpenBot</b> and <b>DonkeyCar</b> build on NVIDIA's idea of an end-to-end self-driving car, using single camera to control throttle and steering.</div>

<div class="grid grid-cols-2 gap-8 items-center">
  <img src="/fig/nvidia_car_test.jpg" class="photo h-64 w-full object-cover" />
  <img src="/fig/nvidia_result.jpg" class="h-64 mx-auto object-contain" />
</div>


<!--
DRAFT. NVIDIA (Bojarski et al., 2016) trained one CNN from a 66x200 image to the steering of
a real car, from human driving, without hand-made lane detection or path planning.
OpenBot and DonkeyCar both follow this pattern; OpenBot's CIL-Mobile-Fast adds a command
input and predicts two outputs. Right image: NVIDIA's follow-up paper ("Explaining how a deep
neural network trained with end-to-end learning steers a car"), the image regions that most
affect PilotNet's steering highlighted in green.
-->

---
part: Problem
---

# Problem statement

- **Feasibility.** Can a smartphone-only RC car with Ackermann steering, trained by imitation learning on about half an hour of driving data, reliably complete the manoeuvres of an indoor track, including turns at junctions and reversing?
- **Temporal context.** Does a model that sees a short sequence of frames, and can therefore perceive the motion of the car, drive better than a model that sees a single frame?
- **Evaluation.** Do offline metrics computed on recorded test data predict how well a model drives in closed loop on the real track?
- **Single-camera driver assistance.** Can the phone's single camera, with a segmentation network trained only on automatically generated labels, detect obstacles and lane departures reliably enough to stop or warn the car?

<!--
DRAFT. The car predicts steering and throttle from images, forward and in reverse, and
follows a command given by the user: straight, left, right, reverse.
-->

---
part: Objectives
---

# Objectives

- **Vehicle platform.** Ackermann RC car made OpenBot-compatible: phone mount, ESP32-S3 driving the steering servo and ESC.
- **Android app.** OpenBot app changed to steering and throttle, and extended to forward and reverse driving.
- **Data collection.** A test track and recorded demonstrations: camera image with steering, throttle and command.
- **Policy learning.** CIL-Mobile-Fast, PilotNet and a recurrent model trained by imitation, with a web app for the pipeline.
- **Deployment and evaluation.** Models run on the phone with TensorFlow Lite, tested in closed loop on the track and offline.
- **Extensions.** Obstacle detection and lane departure warning from the single camera: a first step to a driver assistant.

<!--
DRAFT. Full text of each objective is in the report (Objectives section). Read only the titles.
-->

---
part: System
---

# System overview

<img src="/diagrams/system-architecture.svg" class="diagram h-96" />

<!--
[1:00] Four parts.
Phone: camera -> crop to 256x96 -> TFLite model -> steering/throttle -> USB serial.
ESP32-S3: turns commands into servo/ESC pulses, stops the car if the link is lost, rear display.
Vehicle: WLtoys 144001.
Training computer: receives recordings over WiFi, trains on the GPU, publishes models,
which the phone downloads automatically.
-->

---
part: Outline
---

# Outline

<div class="toc">
  <div><span class="no">01</span><div><b>Vehicle</b></div></div>
  <div><span class="no">02</span><div><b>Smartphone</b></div></div>
  <div><span class="no">03</span><div><b>Training</b></div></div>
  <div><span class="no">04</span><div><b>Results and evaluation</b></div></div>
  <div><span class="no">05</span><div><b>Extensions</b></div></div>
  <div><span class="no">06</span><div><b>Conclusion</b></div></div>
</div>

<!--
DRAFT. Alternative, shorter grouping: Introduction/background · Implementation · Evaluation.
-->

---
layout: hero
light: true
---

<div class="part-no">01</div>

# Vehicle

---
part: Vehicle
---

# 1.1 Vehicle

<div class="grid grid-cols-3 gap-6 mt-2">
  <figure class="plat"><img src="/fig/wltoys_car.jpg" class="contain" style="height: 9rem;" /><figcaption>WLtoys 144001</figcaption></figure>
  <figure class="plat"><img src="/fig/hobbywing_esc.jpg" class="contain" style="height: 9rem;" /><figcaption>Brushed ESC (Hobbywing)</figcaption></figure>
  <figure class="plat"><img src="/fig/servo_RC.jpg" class="contain" style="height: 9rem;" /><figcaption>Steering servo (JX PDI-1181MG)</figcaption></figure>
</div>

- **WLtoys 144001:** 1:14 RC car, four-wheel drive, brushed motor
- **ESC:** drives the motor from a 50 Hz pulse (1000–2000 µs), forward/reverse mode; its 6 V output powers the servo
- **Servo:** steers the front wheels from the same 50 Hz pulse

<!--
Report 3.3. The stock 5-wire servo is driven directly by the receiver board, so both had to go.
F/R mode: a pulse below neutral reverses at once; in F/B/R mode the first reverse only brakes.
-->

---
part: Vehicle
---

# 1.1 Vehicle - assembly

<img src="/fig/assembly_car.jpg" class="photo h-96 mx-auto" />

<!--
Report Figure 3.7: the chassis with the ESC and the steering servo installed.
-->

---
part: Microcontroller
---

# 1.2 Microcontroller

<div class="grid grid-cols-5 gap-6 items-center">
<div class="col-span-2">

<img src="/fig/lilygo.jpg" class="h-44 mx-auto object-contain mb-3" />

- **LilyGO T-Display-S3** (ESP32-S3)
- USB-C serial link to the phone
- PWM to the ESC (GPIO 1) and the servo (GPIO 10)
- Display: turn signals, reverse light

</div>
<div class="col-span-3">
  <img src="/fig/lilygo_pinmap.jpg" class="h-96 mx-auto object-contain" />
</div>
</div>

<!--
One USB-C cable from the phone: power and serial link, 115200 baud, one text line per message.
c<steering>,<throttle> drive (both -255..255); i<left>,<right>[,<reverse>] indicators;
h<ms> heartbeat; f feature request.
Steering pulse 1550 / 1320 / 1080 us (left / straight / right). Throttle limited to
1540-1565 us forward and 1455-1425 us reverse (neutral 1500), so full throttle stays slow
indoors.
Failsafe: the phone sends h750 every 250 ms; after 750 ms without one, the board stops the car.
Display: chevrons as turn signals, REVERSE badge, steering/throttle bars, PHONE / NO LINK.
-->

---
part: Vehicle
---

# 1.3 Mounting and wiring

<div class="grid grid-cols-2 gap-8 items-center mt-2">
  <img src="/fig/full_assembly_iso.jpg" class="photo h-52 w-full object-contain" />
  <img src="/fig/wiring.png" class="h-52 w-full object-contain" />
</div>

- **3D-printed parts** replace the body shell: mounting plate, front and rear adapters, phone clamp base, display stand, case
- **Wiring:** the phone powers the ESP32-S3 over USB-C; the battery powers the ESC, whose 6 V output powers the servo; all grounds shared
- Parts cost 2,970,000 VND (≈ $114), without the phone

<!--
Designed in build123d, printed by a service. Plate and adapters based on the DonkeyCar design;
the adapters use the original body mounts, so the chassis needed no change.
-->

---
part: Vehicle
---

# 1.4 Final

<div class="grid grid-cols-2 gap-6 mt-2">
  <img src="/fig/car_front.jpg" class="photo h-96 w-full object-cover" />
  <img src="/fig/car_rear.jpg" class="photo h-96 w-full object-cover" />
</div>

<!--
Report Figure 3.2, the final RC car: front view, and top rear three-quarter view.
-->

---
part: Vehicle
---

# Demo

<div class="flex justify-center">
  <DemoVideo src="/videos/assembly_demo.mp4" h="24rem" />
</div>

---
layout: hero
light: true
---

<div class="part-no">02</div>

# Smartphone

---
part: Smartphone
---

# 2.1 Xiaomi 14T

<div class="grid grid-cols-5 gap-8 items-center">
<div class="col-span-2">
  <img src="/fig/xiaomi14T.jpg" class="h-80 mx-auto object-contain" />
</div>
<div class="col-span-3 tight">

| Component | Xiaomi 14T |
|---|---|
| System-on-chip | MediaTek Dimensity 8300-Ultra, 4 nm |
| CPU | 8 cores, up to 3.35 GHz |
| GPU | Arm Mali-G615 MC6 |
| NPU | MediaTek NPU 780 |
| RAM | 12 GB LPDDR5X |
| Rear main camera | 50 MP, Sony IMX906 |

- The only sensor and the only computer on the car
- All driving models run on the CPU

</div>
</div>

---
part: Smartphone
---

# 2.2 Data logger

<div class="grid grid-cols-5 gap-8 items-center">
<div class="col-span-3">

- **Data Collection** screen: manual driving with a Bluetooth gamepad
- The data logger records camera frames, steering and throttle, the indicator (command) and the phone's sensors
- Each recording is compressed and uploaded to the training computer when logging stops
- **Noise:** random disturbance added to the steering sent to the car, not to the recorded one, so the recordings contain the driver's corrections

</div>
<div class="col-span-2">
  <img src="/fig/OpenBot_mainscreen.jpg" class="photo h-96 mx-auto object-contain" />
</div>
</div>

---
part: Smartphone
---

# 2.3 Autopilot pipeline

<div class="grid grid-cols-2 gap-8 items-center">
<div>

1. **Camera:** 1280 × 720, about 30 frames per second
2. **Frame selection:** a frame is skipped while the previous one is still being processed
3. **Preprocessing:** the top third (240 of 720 rows) is cropped, the rest scaled to **256 × 96**, as in the recordings
4. **Driving model:** TensorFlow Lite, image + indicator as command → steering, throttle

</div>
<div>
  <img src="/fig/autopilot_with_inference.jpg" class="photo w-full object-contain" />
</div>
</div>


<!--
Inference runs on a background thread, so commands are never delayed by a queue of old frames.
Model outputs are in [-1, 1], multiplied by 255 for device units.
-->

---
part: Smartphone
---

# 2.4 Autopilot Session

<div class="grid grid-cols-5 gap-8 items-center">
<div class="col-span-2">

- **Two models**, forward and backward; the indicator picks the active one and is its command
- **Takeover:** the gamepad's steering stick hands control to the person; the model resumes 0.3 s after release

</div>
<div class="col-span-3 grid grid-cols-2 gap-3">
  <img src="/fig/autopilot_session_screen.jpg" class="photo h-64 w-full object-contain" />
  <img src="/fig/autopilot_session_Screen_driving.jpg" class="photo h-64 w-full object-contain" />
</div>
</div>

<!--
The throttle sign matters because some models have a linear throttle output and the ESC is in
forward/reverse mode. Fixed throttle: all models drive at the same speed, so runs compare
steering alone. Each run can be logged frame by frame for the evaluation.
-->

---
part: Data collection
---

# 2.5 Data collection: the track

<v-switch>
<template #0>

<div class="flex justify-center gap-4 mt-2">
  <img src="/fig/track_01.jpg" class="photo h-64" />
  <img src="/fig/track_03.jpg" class="photo h-64" />
  <img src="/fig/track_04.jpg" class="photo h-64" />
  <img src="/fig/track_06.jpg" class="photo h-64" />
</div>

</template>
<template #1>

<div class="flex justify-center items-center gap-10">
  <img src="/diagrams/track-dimensions.svg" class="diagram" style="height: 24rem;" />
  <div>
    <div class="grid grid-cols-2 gap-4">
      <figure class="plat"><img src="/fig/forward_diagram.png" class="contain" style="height: 13rem;" /><figcaption>Forward path</figcaption></figure>
      <figure class="plat"><img src="/fig/backward_diagram.png" class="contain" style="height: 13rem;" /><figcaption>Backward path</figcaption></figure>
    </div>

<div class="mt-4">

- Indoor track, **blue tape**
- **Corridor** 2.5 m × 0.3 m
- **Two branches** 0.5 m × 0.2 m
- Manoeuvres: corridor, right turn, left turn, reverse

</div>
  </div>
</div>

</template>
</v-switch>

<!--
Track photos first, whole, nothing on top.
[click] Dimensions and the paths driven (report Figure 4.2). Branch A is the upper side branch,
entered with a right turn when driving up the corridor; branch B is the lower one, entered with
a left turn when driving down the corridor.
-->

---
part: Data collection
---

# 2.5 Data collection: what is good data?

- **Consistent driving.** Drive the track the same way every lap, so the model learns one clear behaviour.
- **Varied conditions.** Record in different light (morning, afternoon, evening) and with objects in different places.
- **Recovery recordings.** Enough recordings that start off course and bring the car back to the centre.

<div class="grid grid-cols-2 gap-6 mt-6">
  <img src="/fig/morning_ride.png" class="photo w-full" />
  <img src="/fig/night_ride_1.png" class="photo w-full" />
</div>

<!--
DRAFT. Recovery matters: without it, a small error at the start of a turn ends in a collision.
-->

---
layout: hero
light: true
---

<div class="part-no">03</div>

# Training

---
part: Training computer
---

# 3.1 Training computer

<div class="grid grid-cols-5 gap-8 items-center">
<div class="col-span-2">

- **Web application:** recordings arrive in its inbox and are split into sessions
- **Training:** TensorFlow on the GPU, one run at a time
- **Publishing:** a checkpoint is published as a `.tflite` model
- The phone finds the server on the local network by itself and downloads every new model

</div>
<div class="col-span-3">
  <img src="/fig/training_model_web.png" class="photo w-full object-contain" />
</div>
</div>

<!--
Built on OpenBot's training server (aiohttp, zeroconf); the phone finds it by its mDNS service
_openbot-server._tcp. The web application's pages are shown in 3.2.
-->

---
part: Data processing
---

# 3.2 Data processing

<v-switch>
<template #0>

<img src="/fig/dataset_processed_with_images.png" class="h-96 mx-auto object-contain" />

</template>
<template #1>

<div class="tight max-w-3xl mx-auto mt-6">

| Data | Recordings | Training frames | Test frames | Duration |
|---|--:|--:|--:|--:|
| Forward | 428 | 29,762 | 6,000 | 19.9 min |
| Backward | 222 | 16,506 | 4,224 | 11.5 min |
| **Total** | **650** | **46,268** | **10,224** | **31.4 min** |

</div>

<div class="tight max-w-3xl mx-auto mt-6">

| Lighting | Frames | Share | Duration |
|---|--:|--:|--:|
| Morning, daylight from the windows | 21,330 | 37.8 % | 11.9 min |
| Afternoon, dim daylight | 14,904 | 26.4 % | 8.3 min |
| Evening, room lighting | 20,258 | 35.9 % | 11.3 min |
| **Total** | **56,492** | **100 %** | **31.4 min** |

</div>

</template>
<template #2>

<div class="tight max-w-2xl mx-auto mt-6">

| Command | Forward frames | Backward frames |
|---|--:|--:|
| −1 (left) | 8,841 (24.7 %) | – |
| 0 (straight) | 16,321 (45.6 %) | – |
| 1 (right) | 10,530 (29.4 %) | – |
| 2 (reverse) | 70 (0.2 %) | 20,730 (100 %) |
| **Total** | **35,762** | **20,730** |

</div>

</template>
<template #3>

<img src="/fig/dataset_steering_hist.png" class="h-80 mx-auto object-contain" />

<div class="lead mt-3 text-center"><b>43.4 %</b> of forward and <b>30.6 %</b> of backward frames have steering exactly 0.</div>

</template>
</v-switch>

<!--
DRAFT. One slide, each click swaps the content:
Processed training samples (report Figure 4.8): frame, time, steering, throttle and command
in device units, and the targets divided by 255.
[click] Size of the dataset (Table 4.1), and frames per lighting condition (by recording time, checked on the frames: sessions 28-31 are stamped 17:00 but show morning daylight). Split per recording, not per frame. 2,297 training
frames come from takeovers.
[click] Frames per command (Table 4.2). Forward and backward rows overlap: a recording can hold both directions.
[click] Steering labels (Figure 4.6). No label between 0 and ±0.12: the gamepad's flat region.
Peaks at full lock on both sides.
-->

---
part: Data processing
---

# 3.2 Data processing - Webapp

<div class="lead mb-4">The data processing steps can be done in a web app, which makes the training pipeline faster.</div>

- **Review** each uploaded recording: camera frames with steering, throttle and command
- **Split** recordings into sessions: forward / backward, train / test
- **Train** and **publish** the model to the phone from the same page

<div class="grid grid-cols-2 gap-6 mt-4">
  <img src="/fig/data_visualize_web.png" class="photo h-44 w-full object-contain" />
  <img src="/fig/data_train_test_web.png" class="photo h-44 w-full object-contain" />
</div>

<!--
DRAFT. Doing these steps by hand from the command line was slow and error-prone. The phone
uploads each recording to the training computer when logging stops; the web app runs the
existing scripts as background jobs.
-->

---
part: Data processing
---

# 3.2 Data processing - Webapp demo

<div class="flex justify-center">
  <DemoVideo src="/fig/training_web_demo.mp4" h="26rem" />
</div>

---
part: Training
---

# 3.3 Training

<div class="tight max-w-3xl mx-auto mt-4">

| Setting | Value |
|---|---|
| Optimiser | Adam, learning rate 3·10⁻⁴ |
| Batch size | 128 |
| Maximum epochs | 100 |
| Early stopping patience | 20 epochs (validation loss) |
| Checkpoint selection | Lowest validation loss |
| Loss | Turn-weighted, b = 0.05 |
| Augmentation | Colour jitter, horizontal flip (p = 0.5), rotation ±5° |
| Hardware | NVIDIA RTX 3050 |

</div>

<!--
DRAFT. Report Table 4.7. Same settings for all three models.
-->

---
part: Models
---

<v-switch>
<template #0>

# 3.4 Model architecture: overview

- **Imitation learning.** The model learns to copy a human driver: from each camera frame it predicts the steering and throttle the person gave.
- **Conditional imitation learning.** The model also gets a high-level command, similar to turning indicator signal, so the same image can lead to different actions: go straight or take turn

<div class="flex justify-center items-center gap-12 mt-4">
  <img src="/fig/track_with_name.png" class="h-60" />
  <div class="tight">

| Command | Meaning |
|:-:|---|
| −1 | turn left |
| 0 | straight |
| 1 | turn right |
| 2 | reverse |

  </div>
</div>

</template>
<template #1>

# 3.4 Model architecture: loss function

<div class="max-w-3xl mx-auto mt-6">

- Most recorded frames are **straight**
- Plain MSE: a model steering too little in turns still gets a low loss
- The loss must **force the model to learn the steering** in turns

<div class="stat mt-8">

$$
\mathcal{L} = w^2\,\Delta s^2 + \tfrac{1}{2}\left(\Delta s^2 + \Delta t^2\right), \quad w = |s| + 0.05
$$

</div>

</div>

</template>
<template #2>

# 3.4 Model architecture: loss function example

<div class="lead mb-3">The model makes the <b>same steering error (0.2)</b> on a straight frame and in a sharp turn.<br/>Throttle is assumed predicted perfectly, so <b>Δt = 0</b> and only the steering error counts.</div>

<div class="tight max-w-2xl mx-auto mt-2">

| | Straight frame | Sharp turn frame |
|---|--:|--:|
| Label s | 0 | 1 |
| Prediction | 0.2 | 0.8 |
| Error Δs | 0.2 | 0.2 |
| w = \|s\| + 0.05 | 0.05 | 1.05 |
| w² | 0.0025 | 1.1025 |
| Turn term w²·Δs² | **0.0001** | **0.0441** |
| Plain term ½·Δs² | 0.02 | 0.02 |
| **Loss** | **0.0201** | **0.0641** |

<div class="caption text-center mt-2">Same error, 441× larger turn term in the turn</div>

</div>

</template>
</v-switch>

<!--
DRAFT. One slide, each click swaps the content:
Imitation learning and conditional imitation learning. k = 0 for the single-frame models; the
recurrent model sees frames 200, 100 and 0 ms in the past.
[click] Turn-weighted loss. Full lock w^2 = 1.10, straight w^2 = 0.0025: an error in a sharp
turn counts about 440 times as much. The plain term keeps throttle trained on every frame.
[click] Loss example: the same 0.2 error on a straight frame and in a sharp turn.
Command signal: on the phone it also picks which model drives: 2 = backward model.
-->

---
part: Models
---

# 3.4 PilotNet

<div class="grid grid-cols-3 gap-8 items-center">
<div class="col-span-2">
<img src="/diagrams/pilotnet-ob-arch.svg" class="diagram h-80" />
</div>
<div>

- **1** input frame
- Command: MLP 1-1 + raw command
- **9,572,660** parameters
- Trained forward only

</div>
</div>

<!--
DRAFT skeleton. OpenBot's implementation of NVIDIA's PilotNet.
-->

---
part: Models
---

# 3.4 CIL-Mobile-Fast

<div class="grid grid-cols-3 gap-8 items-center">
<div class="col-span-2">
<img src="/diagrams/cil-arch.svg" class="diagram h-80" />
</div>
<div>

- **1** input frame
- Command: MLP 16-16 + raw command
- **1,324,564** parameters
- Forward and backward

</div>
</div>

<!--
DRAFT skeleton. OpenBot's fastest conditional model, after CIL.
-->

---
part: Models
---

# 3.4 Recurrent model

<div class="grid grid-cols-3 gap-8 items-center">
<div class="col-span-2">
<img src="/diagrams/rnn-arch.svg" class="diagram h-80" />
</div>
<div>

- **3** input frames (200, 100, 0 ms ago)
- Command: MLP 16-16 + raw command
- **495,552** parameters
- Forward and backward

</div>
</div>

<!--
DRAFT skeleton. DonkeyCar's RNN, extended here with a command input and the turn-weighted loss.
-->

---
layout: hero
light: true
---

<div class="part-no">04</div>

# Results and evaluation

---
part: Evaluation
---

# 4.1 CIL-Mobile-Fast · training

<div class="grid grid-cols-[3rem_1fr_1fr_1fr] gap-2 items-center">
  <div class="text-xs font-bold text-right" style="color: var(--brand)">fwd</div>
  <img src="/fig/cil_fwd_loss.png" class="h-44 mx-auto object-contain" /><img src="/fig/cil_fwd_angle.png" class="h-44 mx-auto object-contain" /><img src="/fig/cil_fwd_direction.png" class="h-44 mx-auto object-contain" />
  <div class="text-xs font-bold text-right" style="color: var(--brand)">bwd</div>
  <img src="/fig/cil_bwd_loss.png" class="h-44 mx-auto object-contain" /><img src="/fig/cil_bwd_angle.png" class="h-44 mx-auto object-contain" /><img src="/fig/cil_bwd_direction.png" class="h-44 mx-auto object-contain" />
</div>
<div class="caption text-center">Loss · steering within 0.1 · steering direction, training and validation</div>


<!--
[0:45] Early stopping ended both runs; the kept checkpoint is the lowest validation loss.
Validation steering-within-0.1 kept rising after the kept epoch: forward 43.4 % at the last
epoch (63), backward 45.2 % at epoch 67. The backward model trains faster because the
backward data is smaller.
-->

---
part: Evaluation
---

# 4.1 CIL-Mobile-Fast · predictions on test frames

<div class="grid grid-cols-3 gap-6 items-center">
<div class="col-span-2">

<img src="/fig/cil_fwd_eval_samples.png" class="photo" />
<div class="caption">20 random forward test frames. Green: recorded command, orange: prediction (tilt = steering, length = throttle). Red title: wrong steering direction.</div>

</div>
<div>

- **Steering within 0.1:** 37.6 % forward, 40.9 % backward
- **Right steering direction:** 73.3 % forward, 75.1 % backward
- **Steering MAE:** 0.197 forward, 0.216 backward

</div>
</div>

<div class="tight mt-3">

| Direction | Epochs | Best epoch | Per epoch | Total | Within 0.1, train / val |
|---|:-:|:-:|:-:|:-:|:-:|
| Forward | 63 | 43 | 17 s | 18 min | 48.7 % / 37.6 % |
| Backward | 72 | 52 | 11 s | 14 min | 41.3 % / 40.9 % |

</div>

<!--
[0:45] Test split: 6,000 frames forward, 4,224 backward. Throttle MAE 0.161 forward, 0.142
backward. The predicted forward throttle stays between 0.35 and 0.66 on 90 % of the test
frames whatever the target: no model learned the throttle beyond its average.
-->

---
part: Evaluation
---

# 4.1 PilotNet · training

<div class="grid grid-cols-3 gap-2">
  <img src="/fig/pilotnet_fwd_loss.png" /><img src="/fig/pilotnet_fwd_angle.png" /><img src="/fig/pilotnet_fwd_direction.png" />
</div>
<div class="caption text-center">Loss · steering within 0.1 · steering direction, training and validation (forward only)</div>

<div class="tight max-w-3xl mx-auto mt-4">

| Epochs / best epoch | Time | Loss, train / val | Within 0.1 | Direction | Steering MAE |
|:-:|:-:|:-:|:-:|:-:|:-:|
| 79 / 59 | 17 s per epoch, 23 min | 0.014 / 0.085 | 34.9 % | 71.2 % | 0.208 |

</div>

<!--
[0:45] It fits the training data much more closely than it generalises: training loss 0.014
against validation loss 0.085. Worse than CIL-Mobile-Fast on the three steering metrics,
slightly better on throttle MAE. Validation steering-within-0.1 kept rising to 40.0 % at the
last epoch (79). Predicted throttle stays between 0.29 and 0.70 on 90 % of forward test frames.
-->

---
part: Evaluation
---

# 4.1 PilotNet · predictions on test frames

<div class="grid grid-cols-3 gap-6 items-center">
<div class="col-span-2">

<img src="/fig/pilotnet_fwd_eval_samples.png" class="photo" />
<div class="caption">The same 20 forward test frames as for CIL-Mobile-Fast. Green: recorded command, orange: prediction.</div>

</div>
<div>

- **Steering within 0.1:** 34.9 % forward
- **Right steering direction:** 71.2 % forward
- **Steering MAE:** 0.208 forward

</div>
</div>

---
part: Evaluation
---

# 4.1 Recurrent model · training

<div class="grid grid-cols-[3rem_1fr_1fr_1fr] gap-2 items-center">
  <div class="text-xs font-bold text-right" style="color: var(--brand)">fwd</div>
  <img src="/fig/rnn_fwd_loss.png" class="h-44 mx-auto object-contain" /><img src="/fig/rnn_fwd_angle.png" class="h-44 mx-auto object-contain" /><img src="/fig/rnn_fwd_direction.png" class="h-44 mx-auto object-contain" />
  <div class="text-xs font-bold text-right" style="color: var(--brand)">bwd</div>
  <img src="/fig/rnn_bwd_loss.png" class="h-44 mx-auto object-contain" /><img src="/fig/rnn_bwd_angle.png" class="h-44 mx-auto object-contain" /><img src="/fig/rnn_bwd_direction.png" class="h-44 mx-auto object-contain" />
</div>
<div class="caption text-center">Loss · steering within 0.1 · steering direction, training and validation</div>


<!--
[0:45] About three times as long per epoch as the single-frame models: each sample has three
frames that go through the CNN.
-->

---
part: Evaluation
---

# 4.1 Recurrent model · predictions on test frames

<div class="grid grid-cols-3 gap-6 items-center">
<div class="col-span-2">

<img src="/fig/rnn_fwd_eval_samples.png" class="photo" />
<div class="caption">The same 20 forward test frames as for CIL-Mobile-Fast. Green: recorded command, orange: prediction.</div>

</div>
<div>

- **Steering within 0.1:** 42.9 % forward, 41.6 % backward
- **Right steering direction:** 77.4 % forward, 80.2 % backward
- **Steering MAE:** 0.183 forward, 0.191 backward

</div>
</div>

<div class="tight mt-3">

| Direction | Epochs | Best epoch | Per epoch | Total | Within 0.1, train / val |
|---|:-:|:-:|:-:|:-:|:-:|
| Forward | 75 | 55 | 52 s | 65 min | 50.0 % / 42.9 % |
| Backward | 47 | 27 | 35 s | 27 min | 42.3 % / 41.6 % |

</div>

<!--
[0:45] The best model on every offline metric, in both directions. Throttle MAE 0.150 forward,
0.128 backward. Keep in mind for the evaluation: best offline did not mean best on the track.
-->

---
part: Evaluation
---

# 4.2 Full track result

<div class="flex justify-center">
  <DemoVideo src="/videos/full_track.mp4" h="24rem" />
</div>

---
part: Evaluation
---

# 4.2 Full track result - phone view

<div class="flex justify-center">
  <DemoVideo src="/videos/full_track_phoneview.mp4" h="24rem" />
</div>

---
part: Evaluation
---

# 4.2 Testing session

<div class="max-w-3xl mx-auto">
<div class="tight">

| Segment | Manoeuvre | Command | Model |
|:-:|---|:-:|---|
| S1 | Straight, up the corridor past branch A | 0 | forward |
| S2 | Straight, down the corridor past branch B | 0 | forward |
| S3 | Right turn into branch A | 1 | forward |
| S4 | Left turn into branch B | −1 | forward |
| S5 | Reversing out of branch A | 2 | backward |
| S6 | Reversing out of branch B | 2 | backward |

</div>
</div>

<div class="mt-5">

- **320 trials** on the car: 10 per segment and model, at night and in the morning
- A trial **fails** when the car crosses the tape or hits an obstacle
- PilotNet: forward segments only

</div>

<!--
[0:45] Offline = predicting recorded frames; the prediction doesn't change what it sees next.
Closed loop = the model drives, so its own commands decide its next frames.
All trials in Model throttle mode, same phone and car.
-->

---
part: Evaluation
---

# 4.2 Results at night

<div class="max-w-3xl mx-auto mt-4">

| Model | S1 | S2 | S3 | S4 | S5 | S6 | Total |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| CIL-Mobile-Fast | **10** | **10** | **10** | **10** | 8 | 8 | **56/60** |
| PilotNet | **10** | 6 | **10** | **10** | – | – | 36/40 |
| Recurrent | 9 | 9 | 8 | 8 | **9** | 7 | 50/60 |

<div class="lead mt-6">

- Only CIL-Mobile-Fast completed **every forward trial**
- Reversing (S5, S6): CIL and recurrent equal, **16/20** each
- PilotNet: all 4 failures on the straight **S2**

</div>
</div>

<!--
[1:15] The headline result. Reversing: CIL and recurrent equal, 16/20 each. PilotNet: all 4
failures on the straight S2. Models drove at their own predicted speed.
-->

---
part: Evaluation
---

# 4.2 Result in morning

<div class="max-w-3xl mx-auto mt-4">

<div class="lead mb-3">Morning, daylight from a window</div>

| Model | S1 | S2 | S3 | S4 | S5 | S6 | Total |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| CIL-Mobile-Fast | 10 | 10 | 7 | 10 | 8 | 9 | **54/60** |
| PilotNet | 10 | 6 | 6 | 9 | – | – | 31/40 |
| Recurrent | 10 | 10 | 7 | 10 | 8 | 9 | **54/60** |

<div class="lead mt-6">

- The right turn **S3** becomes the weakest segment

</div>
</div>

<!--
[1:00] Morning: CIL and recurrent tie at 54/60. S3 drops (night -> morning: CIL 10 -> 7,
recurrent 8 -> 7, PilotNet 10 -> 6), likely the window light at that junction.
With 10 trials per segment, most differences could be chance. Two-sided test; trials treated
as independent, which is an approximation.
-->

---
part: Evaluation
---

# 4.3 Offline metrics did not predict the ranking

<div class="grid grid-cols-2 gap-8 items-center">
<div class="tight">

### Offline, forward test split

| Model | Within 0.1 ↑ | Direction ↑ | MAE ↓ |
|---|:-:|:-:|:-:|
| CIL-Mobile-Fast | 37.6 % | 73.3 % | 0.197 |
| PilotNet | 34.9 % | 71.2 % | 0.208 |
| Recurrent | **42.9 %** | **77.4 %** | **0.183** |

### On the track, forward

| CIL-Mobile-Fast | PilotNet | Recurrent |
|:-:|:-:|:-:|
| **40/40** | 36/40 | 34/40 |

</div>
<div>

- **Best offline ≠ best on the track.** The recurrent model wins every offline metric, in both directions, but not on the track, as OpenBot and Codevilla et al. also found.
- **Bigger is not better.** PilotNet has 7× the parameters, fits the training data much closer, and drives worse.

</div>
</div>

<!--
[1:00] Answer to RQ3. A few points on the test split don't carry over: in closed loop the
model's own errors decide which frames it sees next.
PilotNet: training loss 0.014 vs validation loss 0.085.
Backward offline (recurrent also best): 41.6 % / 80.2 % vs CIL 40.9 % / 75.1 %.
No model learned the throttle beyond its average.
-->

---
part: Evaluation
---

# 4.3 PilotNet demo

<div class="flex justify-center">
  <DemoVideo src="/videos/pilot_net_failure.mp4" h="24rem" />
</div>

---
part: Evaluation
---

# 4.4 Inference speed on the phone

<div class="max-w-2xl mx-auto mt-4">

| Model | Parameters | Median time per frame |
|---|--:|--:|
| CIL-Mobile-Fast | 1.32 M | **4.8 ms** |
| PilotNet | 9.57 M | 10.8 ms |
| Recurrent | 0.50 M | 12.0 ms |

</div>

<div class="lead mt-8">

All three keep up with the **30 FPS camera** (Xiaomi 14T, CPU, median per frame).

Size does not predict speed: the recurrent model is the **smallest but slowest**, because it
runs its CNN on three frames.

</div>

<!--
[0:30] 95th percentiles: 14.4 / 20.7 / 17.8 ms; skipped frames 0.2 / 0.7 / 0.3 %.
PilotNet ≈ 69 M multiply-accumulates per frame vs ≈ 36 M for CIL, close to their time ratio.
In OpenBot's paper PilotNet ran faster than CIL; on this phone it's slower.
-->

---
layout: hero
light: true
---

<div class="part-no">05</div>

# Extensions

---
part: Extensions
---

# 5.1 Extensions - introduction

- An extra **safety system** for the car, from the **camera only**
- The car, the firmware and the serial protocol stay unchanged
- Two features:
  - **Lane departure warning:** warns when the car is about to cross the lane tape
  - **Obstacle detection:** warns or brakes when the floor in front of the car is blocked

<!--
The same app could later sit behind the windshield of a real car; here it is tested only on
the RC car, on the indoor track.
-->

---
part: Extensions
---

<v-switch>
<template #0>

# 5.1 Extensions - first approaches: lane

<div class="grid grid-cols-2 gap-6 mt-2 mb-4">
  <img src="/fig/stage2_line_path.jpg" class="photo h-72 w-full object-cover" />
  <img src="/fig/stage2_line_mask.png" class="photo h-72 w-full object-cover" />
</div>

- OpenCV, hand-tuned colour or edge thresholds
- Breaks when the light or colours change; needs a visible line

</template>
<template #1>

# 5.1 Extensions - first approaches: object detection

<div class="flex gap-10 items-start justify-center mt-2">
<img src="/fig/object_detection_mobileNet.jpg" class="photo h-96" />
<div class="mt-8">

- SSD MobileNet, pretrained on COCO
- Detects only the object classes it was trained on

</div>
</div>

</template>
</v-switch>

<!--
Lane: previous phase of the thesis, report section 2.1 - colour threshold strongly affected by
light intensity and colour noise, edges by shadows and clutter.
[click] Detector: OpenBot's person following, SSD with MobileNet, pretrained on COCO.
-->

---
part: Extensions
---

# 5.1 Extensions - our approach

<div class="grid grid-cols-5 gap-8 items-center">
<div class="col-span-2">

- One small **U-Net** labels every pixel: **floor**, **lane tape** or other
- Labels made **automatically**

</div>
<div class="col-span-3">
  <img src="/diagrams/adas-flow.svg" class="diagram h-96" />
</div>
</div>

<!--
Follows OpenBot-Fleet's self-supervised floor labels, so no frame was labelled by hand.
The colour threshold is still used, but only offline, to make the tape labels; on a road
without any line, the lane warning has nothing to see.
-->

---
part: Extensions
---

# 5.2 Extensions - data

<div class="max-w-3xl mx-auto mt-4">

| Source | Recordings | Labelled frames |
|---|--:|--:|
| Obstacle recordings: car driven towards obstacles on the track | 47 | 3,873 |
| Driving data: every 20th frame | 1,093 | 5,095 |
| **Total** | | **8,968** |

<div class="lead mt-6">

- Every fifth recording goes to the validation set, the rest to training
- **6,239** training frames, **2,729** validation frames

</div>
</div>

<!--
Obstacle recordings were made with the Data Collection screen, which stores full 1280x720
frames. The driving data stores only the 256x96 crop, so those frames are labelled from the crop.
The driving data adds the whole track under its different lighting conditions.
-->

---
part: Extensions
---

<v-switch>
<template #0>

# 5.2 Extensions - automatic labels

<div class="grid grid-cols-2 gap-8 items-center">
<div>

1. **Depth:** Depth Anything V2 estimates inverse depth
2. **Rough floor:** depth gradient vs. a flat floor, as in OpenBot-Fleet
3. **GrabCut** snaps the border to the image
4. **Lane tape:** blue pixels on the floor
5. **Crop** like the driving models: 256 × 96

</div>
<div>

<img src="/fig/floor_label_steps.png" class="photo" />
<div class="caption">Frame, inverse depth, gradient ratio, floor mask after GrabCut</div>

</div>
</div>

</template>
<template #1>

# 5.2 Extensions - label examples

<div class="grid grid-cols-4 gap-3 mt-4">
  <img src="/fig/label_check_4970.png" class="photo" />
  <img src="/fig/label_check_8005.png" class="photo" />
  <img src="/fig/label_check_12020.png" class="photo" />
  <img src="/fig/label_check_2275.png" class="photo" />
</div>
<div class="caption text-center mt-2">Crop (top) and automatic label (bottom): red other, green floor, blue lane tape</div>


</template>
</v-switch>

<!--
Differences from OpenBot-Fleet: Depth Anything V2 (Large) instead of MiDaS, the gradient
threshold is relative to what a flat floor gives at each row, and the lane tape is a third class.
Flat floor: inverse depth grows evenly from the horizon down; anything standing up has ~0
vertical gradient. Horizon measured at 70 of 360 rows. GrabCut may move the border at most 6 px.
Blue is only counted on the floor, so blue objects and the tape roll are not lane tape.
[click] Label examples.
-->

---
part: Extensions
---

# 5.3 Extensions - U-Net architecture

<div class="grid grid-cols-5 gap-8 items-center">
<div class="col-span-3">
  <img src="/diagrams/unet-arch.svg" class="diagram h-80" />
</div>
<div class="col-span-2">

- **Input:** the same 256 × 96 crop as the driving models
- **Encoder:** 3 stages, 16 / 32 / 64 filters, each two 3×3 convolutions + max pool
- **Bottleneck:** 128 filters
- **Decoder:** upsample, concatenate the encoder stage (skip connection), two convolutions
- **Output:** 1×1 convolution, softmax over **3 classes** per pixel
- **489,443** parameters

</div>
</div>

<!--
OpenBot-Fleet also uses a U-Net to segment the floor. Batch normalisation and ReLU after each
convolution. Same input as the driving models, so the phone can feed one image to both.
-->

---
part: Extensions
---

# 5.3 Extensions - U-Net training

<div class="grid grid-cols-2 gap-8 items-center">
<div>

- **Loss:** per-pixel cross-entropy, lane tape weighted ×5 (only ~2 % of pixels)
- **Optimiser:** Adam, learning rate 10⁻³, batch 32, at most 60 epochs
- **Early stopping:** 15 epochs, lowest validation loss kept
- **Augmentation:** flips, brightness, contrast, saturation, small hue change
- Stopped after **32** epochs, kept epoch **17**: validation loss 0.129, pixel accuracy **95.6 %**

</div>
<div class="grid grid-cols-1 gap-2">
  <img src="/fig/unet_loss.png" class="h-48 mx-auto object-contain" />
  <img src="/fig/unet_accuracy.png" class="h-48 mx-auto object-contain" />
</div>
</div>

<!--
Learning rate reduced when the validation loss has not improved for 5 epochs. Hue change kept
small (±0.03) so the tape stays blue. Converted to TensorFlow Lite without quantisation:
1.96 MB.
-->

---
part: Extensions
---

<v-switch>
<template #0>

# 5.3 Extensions - predictions

<img src="/fig/unet_preview_rows.png" class="photo h-96 mx-auto" />
<div class="caption text-center">Validation frames: camera image, automatic label, prediction</div>

</template>
<template #1>

# 5.3 Extensions - unseen recording

<div class="grid grid-cols-1 gap-2 max-w-3xl mx-auto">
  <img src="/fig/unet_unseen_1226.png" class="w-full" />
  <img src="/fig/unet_unseen_1244.png" class="w-full" />
</div>
<div class="caption text-center mt-2">A recording not used for training, the car approaching a box: camera image, prediction</div>

</template>
</v-switch>

---
part: Extensions
---

# 5.3 Extensions - segmentation accuracy

<div class="max-w-3xl mx-auto mt-4">

| Data | Frames | Floor IoU | Tape IoU | Mean IoU | Stop line error |
|---|--:|--:|--:|--:|--:|
| Validation, obstacle recordings | 1,699 | 0.920 | 0.747 | 0.843 | 4.8 rows |
| Validation, driving data | 1,030 | 0.968 | 0.720 | 0.866 | 2.3 rows |
| **Validation, all** | 2,729 | **0.940** | 0.741 | **0.852** | 3.9 rows |
| Recording not used for training | 31 | 0.961 | 0.472 | 0.784 | 3.8 rows |

<div class="lead mt-6">

- Floor segmented best, thin lane tape worst
- Measured against the **automatic labels**, not hand labels

</div>
</div>

<!--
IoU: pixels both prediction and label assign to the class / pixels either assigns to it.
Stop line error: in every column, the row where the drivable area ends, prediction vs label,
averaged; rows of 96. 95th percentiles 26 / 9 / 18 / 9 rows. On the unseen recording,
window reflections on the shiny floor are partly predicted as tape (tape IoU 0.472).
-->

---
part: Extensions
---

# 5.4 Extensions - obstacle detection

<div class="grid grid-cols-2 gap-8 items-center">
<div>

- Runs in **OpenBot Pilot**, a new Kotlin app (LiteRT), same serial protocol
- Watches a **corridor**: the middle 40 % of the mask's columns
- Counts free rows (floor or tape) from the bottom; an obstacle must block **6 rows**
- **Fewer than 30 of 96 rows free** for 100 ms → stop
- Modes: off, **warn** ("OBSTACLE AHEAD"), **brake** ("OBSTACLE STOP")
- The ESC has no brake: a short **reverse pulse** stops the car

</div>
<div>

<img src="/fig/app_lane_and_object_warning_crop.jpg" class="photo" />
<div class="caption text-center">Obstacle and lane departure warning, mask in the corner</div>

</div>
</div>

<!--
Free rows of the corridor = 10th percentile over its columns, so a few noisy columns can't
decide. Drives on after 400 ms above 30 rows. Brake mode sets every forward throttle to zero,
from a model or the gamepad; steering unchanged, reversing still possible.
Reverse pulse: 400 ms at full throttle, scaled by the speed, ends early if the stop is released.
Distances in mask rows, not cm: the camera isn't calibrated.
-->

---
part: Extensions
---

# 5.4 Extensions - lane departure warning

<div class="grid grid-cols-2 gap-8 items-center">
<div>

- At least **30 tape pixels** in the bottom 16 rows of the middle quarter
- Shows **"◀ LANE"** or **"LANE ▶"** for the side with more tape, held 0.5 s
- Muted while an **indicator** is on: the car crosses the line on purpose
- Only warns, does not steer

</div>
<div>

<img src="/fig/app_lane_warning_crop.jpg" class="photo" />
<div class="caption text-center">Lane departure warning on the phone</div>

</div>
</div>

---
part: Extensions
---

# 5.5 Extensions - inference time on the phone

<div class="max-w-3xl mx-auto mt-4">

| Backend | Median | 90th perc. | Frames/s | Skipped frames |
|---|--:|--:|--:|--:|
| CPU, 4 threads | 35.1 ms | 42.7 ms | 17.8 | 39 % |
| **GPU** | **14.1 ms** | **17.3 ms** | **27.9** | **7 %** |
| NPU | 19.2 ms | 23.7 ms | 23.5 | 22 % |

<div class="lead mt-6">

- Only the **GPU** keeps up with the 30 FPS camera
- About **28×** the operations of CIL-Mobile-Fast: it runs on the full 256 × 96 image

</div>
</div>

<!--
Measured with the app's logging: only the U-Net loaded, switching CPU -> GPU -> NPU in one run,
25-59 s each, first 2 s after a switch left out. 99th percentiles 60.2 / 20.8 / 29.3 ms.
Thermal status stayed 0; battery 39.9 -> 41.5 C. About 1,000 M multiply-accumulates per frame.
-->

---
part: Extensions
---

<v-switch>
<template #0>

# 5.5 Extensions - tests on the car

<div class="grid grid-cols-2 gap-8">
<div>

<div class="tight mb-5">

| Test | Result |
|---|:-:|
| Obstacle stop, light on | **10/10** |
| Obstacle stop, light off | **10/10** |
| Lane warning, correct side | **10/10** |

</div>

- Obstacles never seen in training: a laundry basket and a bag
- Medium speed: stops **≈ 3 cm** before the obstacle
- High speed: still touches it slightly

</div>
<div>

<DemoVideo src="/videos/obstacle_avoidance_phoneview.mp4" h="20rem" />

</div>
</div>

</template>
<template #1>

# 5.5 Extensions - tests on the car

<div class="grid grid-cols-2 gap-4 max-w-4xl mx-auto">
  <figure class="plat"><img src="/fig/light_segment_crop.jpg" class="contain" style="height: 11rem;" /><figcaption>Light on, approaching</figcaption></figure>
  <figure class="plat"><img src="/fig/light_on_braking_crop.jpg" class="contain" style="height: 11rem;" /><figcaption>Light on, obstacle stop</figcaption></figure>
  <figure class="plat"><img src="/fig/light_off_approaching_crop.jpg" class="contain" style="height: 11rem;" /><figcaption>Light off, approaching</figcaption></figure>
  <figure class="plat"><img src="/fig/night_segment_obstacle_app_crop.jpg" class="contain" style="height: 11rem;" /><figcaption>Light off, obstacle stop</figcaption></figure>
</div>

</template>
</v-switch>

<!--
Driven by hand, brake mode. Light off: only weak light from another room. For the lane
warning the car was driven onto the tape with the indicator off.
[click] Screens from the obstacle tests.
-->

---
part: Extensions
---

# 5.5 Extensions - practical issues

<div class="grid grid-cols-2 gap-6 mt-2">
  <figure class="plat"><img src="/fig/miss_detect_object_crop.jpg" class="contain" style="height: 13rem;" /><figcaption>Small white box not detected</figcaption></figure>
  <figure class="plat"><img src="/fig/false_warning_crop.jpg" class="contain" style="height: 13rem;" /><figcaption>Stop where steering would suffice</figcaption></figure>
</div>

<div class="mt-4">

- **Small, low obstacles** are missed: few in the training data, and runs under 6 rows are ignored by design
- The **corridor** is fixed straight ahead and does not bend with the steering
- **Distances in mask rows**, not cm: the same threshold at every speed
- Labels are **not checked** frame by frame: their errors are learned too

</div>

<!--
(a) 80 of 96 rows count as free around the small box, the car would not stop.
(b) Next to the sofa: the sofa fills the corridor, so the stop is correct by the rule, but
the car could have steered gently right and driven on. Calibrating the camera would allow a
speed-dependent threshold.
-->

---
part: Extensions
---

# 5.5 Extensions - demo

<div class="flex justify-center">
  <DemoVideo src="/videos/object_demo.mp4" h="24rem" />
</div>

---
part: Extensions
---

# 5.5 Extensions - demo

<div class="flex justify-center">
  <DemoVideo src="/videos/somehow_work_cut.mp4" h="24rem" />
</div>

---
layout: hero
light: true
---

<div class="part-no">06</div>

# Conclusion

---
part: Wrap-up
---

# 6.1 Limitations and future work

<div class="grid grid-cols-2 gap-8">
<div class="card">

### Limitations

- Each model **trained once**, 10 trials per segment
- Models drove at **their own speed**
- **One indoor track**, one car, one phone
- Obstacle stop measured in **image rows**, not cm

</div>
<div class="card">

### Future work

- More seeds and trials, Fixed throttle, an ablation study
- A **rear camera** for reversing
- Obstacle corridor that **bends with the steering**
- Larger tracks, other rooms, outdoors

</div>
</div>

<!--
[0:45] Be upfront: these are the threats to validity from the report. Also: no ablation of
the loss, the data types or the frame spacing; distance between failures not recorded.
Rear camera: the phone looks forward while the car backs up.
-->

---
part: Wrap-up
---

# 6.2 Conclusion

- **Vehicle platform:** Ackermann RC car with a phone mount and an ESP32-S3, ≈ $114
- **Android app:** OpenBot app changed to steering and throttle, driving forward and in reverse
- **Data collection:** 650 recordings, ≈ 31 min, in morning, afternoon and evening light
- **Policy learning:** CIL-Mobile-Fast, PilotNet and a recurrent model trained by imitation; a web app from recording to model on the phone
- **Deployment and evaluation:** CIL-Mobile-Fast: 56/60 trials, all 40 forward, 4.8 ms per frame; offline metrics did not predict the ranking on the track
- **Extensions:** obstacle stop 20/20, lane warning 10/10, U-Net 14.1 ms on the GPU, under the tested conditions

<!--
[1:00] Also: a larger network (PilotNet) was not better. Source: github.com/BaoAn21/OpenBot.
-->

---
part: References
---

# References

<ol class="reflist">
  <li>M. Müller, V. Koltun. OpenBot: Turning Smartphones into Robots. <i>ICRA</i>, 2021.</li>
  <li>Donkey Car contributors. Donkey Car: An Open Source DIY Self Driving Platform for Small Scale Cars. donkeycar.com, 2017.</li>
  <li>B. Balaji et al. DeepRacer: Autonomous Racing Platform for Experimentation with Sim2Real Reinforcement Learning. <i>ICRA</i>, 2020.</li>
  <li>M. Müller, S. Brahmbhatt, A. Deka, Q. Leboutet, D. Hafner, V. Koltun. OpenBot-Fleet: A System for Collective Learning with Real Robots. arXiv:2405.07515, 2024.</li>
  <li>M. Bojarski et al. End to End Learning for Self-Driving Cars. arXiv:1604.07316, 2016.</li>
  <li>F. Codevilla, M. Müller, A. López, V. Koltun, A. Dosovitskiy. End-to-end Driving via Conditional Imitation Learning. <i>ICRA</i>, 2018.</li>
  <li>F. Codevilla, A. M. López, V. Koltun, A. Dosovitskiy. On Offline Evaluation of Vision-based Driving Models. <i>ECCV</i>, 2018.</li>
  <li>O. Ronneberger, P. Fischer, T. Brox. U-Net: Convolutional Networks for Biomedical Image Segmentation. <i>MICCAI</i>, 2015.</li>
  <li>L. Yang et al. Depth Anything V2. <i>NeurIPS</i>, 2024.</li>
</ol>

<!--
[0:10] Don't read it; leave it up for a moment. Full list in the report.
-->

---
layout: hero
image: /fig/bg_car_rear.jpg
---

# Thank you
