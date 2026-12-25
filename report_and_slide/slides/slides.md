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

<div class="part-no">1.1</div>

# Introduction

---
part: Motivation
---

# 1.1 Autonomous driving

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

# 1.1 Research platform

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

# 1.1 Research platform - pricing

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
<template #2-6>

# 1.1 Research platform - sensors and brains

<div class="cost-build">
  <div class="cost-computers">
    <div class="cost-card"><img src="/fig/rasbperi_nowatermark.jpg" /><div class="name">Raspberry Pi</div><div class="cost">≈ 2 million VND</div></div>
    <div class="cost-card"><img src="/fig/nvidia_jetson_nowatermark.jpg" /><div class="name">NVIDIA Jetson</div><div class="cost">&gt; ≈5 million VND</div></div>
  </div>
  <div class="cost-sensors">
    <div class="cost-card" :class="{ hidden: $clicks < 3 }"><img src="/fig/lidar.jpg" /><div class="name">LiDAR</div><div class="cost">&gt; ≈8 million VND</div></div>
    <div class="cost-card" :class="{ hidden: $clicks < 4 }"><img src="/fig/raspberry_camera.jpg" /><div class="name">Camera module</div><div class="cost">≈ 2 million VND</div></div>
    <div class="cost-card cost-more" :class="{ hidden: $clicks < 5 }">and other sensors such as radar, ultrasonic sensors, GPS sensor</div>
  </div>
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
[click] The computer is the most expensive part: Raspberry Pi and NVIDIA Jetson, with prices.
[click] Add a LiDAR.
[click] Add a camera.
[click] And other sensors: radar, ultrasonic sensors, GPS. Each sensor adds to the cost of the computer.
Prices: Raspberry Pi ~2 million VND, Jetson over 10 million VND, LiDAR over 8 million VND,
camera module ~2 million VND. TODO: sources of the prices.
-->

---
layout: hero
light: true
---

<div class="part-no">1.2</div>

# Related work

---
part: Related work
---

# 1.2 Related work: OpenBot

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

# 1.2 Why a smartphone?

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

# 1.2 Related work: DonkeyCar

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

# 1.2 Related work: NVIDIA PilotNet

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

# 1.3 Problem statement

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

# 1.4 Objectives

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
part: Outline
---

# Outline

<div class="toc">
  <div class="done"><span class="no">✓</span><div><b>Introduction & background</b>1.1 Introduction · 1.2 Related work · 1.3 Problem statement · 1.4 Objectives</div></div>
  <div class="next"><span class="no">02</span><div><b>Smartphone-based vehicle platform</b>2.1 System overview · 2.2 Vehicle · 2.3 Smartphone app</div></div>
  <div><span class="no">03</span><div><b>Driving policies</b>3.1 Data collection · 3.2 Data processing · 3.3 Training · 3.4 Model architecture</div></div>
  <div><span class="no">04</span><div><b>Results and evaluation</b>4.1 Training results · 4.2 Tests on the track · 4.3 Offline metrics vs. the track · 4.4 Inference speed</div></div>
  <div><span class="no">05</span><div><b>Extensions</b>5.1 Motivation · 5.2 Data and labels · 5.3 U-Net · 5.4 Obstacle detection and lane departure warning · 5.5 Tests on the phone and the car</div></div>
  <div><span class="no">06</span><div><b>Conclusion</b>6.1 Limitations and future work · 6.2 Conclusion</div></div>
</div>

<!--
DRAFT. Alternative, shorter grouping: Introduction/background · Implementation · Evaluation.
-->

---
layout: hero
light: true
---

<div class="part-no">02</div>

# Smartphone-based vehicle platform

---
part: Vehicle
---

# 2.1 System overview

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
part: Vehicle
---

# 2.2 Our car

<div class="flex justify-center items-center gap-4 mt-4">
  <img src="/fig/car_front.jpg" class="photo h-56" />
  <img src="/fig/car_back.jpg" class="photo h-56" />
  <img src="/fig/car_rear.jpg" class="photo h-56" />
</div>

---
part: Vehicle
---

<v-switch>
<template #0>

# 2.2 Vehicle - hardware

<div class="grid grid-cols-3 gap-6 mt-4">
  <figure class="plat"><img src="/fig/wltoys_car.jpg" class="contain" style="height: 14rem;" /><figcaption>WLtoys 144001, 1:14</figcaption></figure>
  <figure class="plat"><img src="/fig/hobbywing_esc.jpg" class="contain" style="height: 14rem;" /><figcaption>Brushed ESC</figcaption></figure>
  <figure class="plat"><img src="/fig/servo_RC.jpg" class="contain" style="height: 14rem;" /><figcaption>Steering servo</figcaption></figure>
</div>


</template>
<template #1>

# 2.2 Vehicle - assembly

<img src="/fig/assembly_car.jpg" class="photo h-96 mx-auto" />

</template>
<template #2>

# 2.2 Vehicle - 3D-printed parts

<div class="grid grid-cols-3 gap-4 mt-2">
  <img src="/fig/plate.jpg" class="photo h-36 w-full object-contain" />
  <img src="/fig/front_adapter.jpg" class="photo h-36 w-full object-contain" />
  <img src="/fig/rear_adapter.jpg" class="photo h-36 w-full object-contain" />
  <img src="/fig/phone_clamp_base.jpg" class="photo h-36 w-full object-contain" />
  <img src="/fig/display_stand.jpg" class="photo h-36 w-full object-contain" />
  <img src="/fig/tdisplay_case_bottom.jpg" class="photo h-36 w-full object-contain" />
</div>

<div class="lead mt-4 text-center">3D-printed parts</div>

</template>
<template #3>

# 2.2 Vehicle - firmware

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

</template>
<template #4>

# 2.2 Vehicle - smartphone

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

</div>
</div>

</template>
<template #5>

# 2.2 Vehicle - wiring

<img src="/fig/wiring.png" class="h-96 mx-auto object-contain" />

</template>
<template #6>

# 2.2 Vehicle - final product

<div class="flex justify-center">
  <DemoVideo src="/videos/assembly_demo.mp4" h="24rem" />
</div>

</template>
</v-switch>

<!--
DRAFT. One slide, each click swaps the content:
RC car, ESC, servo.
[click] Assembly: the chassis with the ESC and the steering servo installed (report Figure 3.7).
[click] 3D-printed parts: plate, front and rear adapters, phone clamp, display stand, T-Display case (build123d).
[click] Microcontroller: LilyGO T-Display-S3, powered by the phone over the same USB-C cable that carries the serial messages. Display faces backwards.
[click] The smartphone. All driving models run on the CPU; the app reads 1280x720 frames from the rear camera.
[click] Wiring (report Figure 3.13). The phone powers the T-Display-S3 over USB-C; the ESC's 6 V BEC powers the servo; all grounds connected.
[click] The finished car: status-display clip (check it is the one you want) and TODO a short clip of the whole car.
-->

---
part: Android app
---

# 2.3 Smartphone app

<div class="grid grid-cols-5 gap-8 items-center">
<div class="col-span-2">

- **Autopilot Session** added to the OpenBot app: a forward and a backward model, picked by the command
- **Autopilot log** and **takeover**: the person corrects the model, the run is logged frame by frame
- **Ackermann control** (steering + throttle) instead of tank control (left + right wheels)

</div>
<div class="col-span-3 grid grid-cols-2 gap-3">
  <img src="/fig/autopilot_session_screen.jpg" class="photo h-64 w-full object-contain" />
  <img src="/fig/autopilot_session_Screen_driving.jpg" class="photo h-64 w-full object-contain" />
</div>
</div>

<!--
DRAFT. Screenshots from the report. Could swap one for the takeover screen
(takeover_screen.png) or the phone-view video (/videos/full_track_phoneview.mp4).
-->

---
layout: hero
light: true
---

<div class="part-no">03</div>

# Driving policies

---
part: Data collection
---

# 3.1 Data collection: the track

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

# 3.1 Data collection: what is good data?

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

# 4.1 PilotNet · training and predictions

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
Predictions on the same 20 test frames: backup slide.
-->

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

# 5.1 Extensions - motivation

<div class="grid grid-cols-5 gap-8 items-center">
<div class="col-span-2">

- Two driver-assistance functions: **obstacle detection** and **lane departure warning**
- Camera only: the car, the firmware and the serial protocol stay unchanged
- One network, a small **U-Net**, with labels made **automatically**

</div>
<div class="col-span-3">
  <img src="/diagrams/adas-flow.svg" class="diagram h-96" />
</div>
</div>

<!--
Follows OpenBot-Fleet's self-supervised floor labels, so no frame was labelled by hand.
The same app could later sit behind the windshield of a real car; here it is tested only on
the RC car, on the indoor track.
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

- Split by whole recordings: every fifth recording is held out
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

<div class="lead text-center mt-6">8,968 frames labelled, none by hand. Every 50th label saved as an overlay to check for systematic errors.</div>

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

<div class="cards grid-cols-3">
  <div class="card"><h3>Vehicle platform</h3><p>Ackermann RC car with a phone mount and an ESP32-S3, ≈ $114.</p></div>
  <div class="card"><h3>Android app</h3><p>OpenBot app changed to steering and throttle, driving forward and in reverse.</p></div>
  <div class="card"><h3>Data collection</h3><p>650 recordings, ≈ 31 min, in morning, afternoon and evening light.</p></div>
  <div class="card"><h3>Policy learning</h3><p>CIL-Mobile-Fast, PilotNet and a recurrent model trained by imitation; a web app from recording to model on the phone.</p></div>
  <div class="card"><h3>Deployment and evaluation</h3><p>CIL-Mobile-Fast: 56/60 trials, all 40 forward, 4.8 ms per frame. Offline metrics did not predict the ranking on the track.</p></div>
  <div class="card"><h3>Extensions</h3><p>Obstacle stop 20/20, lane warning 10/10, U-Net 14.1 ms on the GPU, under the tested conditions.</p></div>
</div>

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

<div class="sub">Questions?</div>

<div class="mt-8 w-120">
<DemoVideo h="13rem" todo="(optional) Highlight reel playing during questions" />
</div>

---
layout: hero
light: true
---

<div class="part-no">··</div>

# Old slides

<div class="sub">Kept for reference, below the new draft</div>


---
part: Related work
---

# Related work

<div class="grid grid-cols-5 gap-8">
<div class="approach col-span-2">
  <img src="/fig/openbot_demo_image.jpg" class="contain" />
  <h3>OpenBot [1]</h3>
  <p>The phone provides camera, IMU, compute and WiFi; a 3D-printed, differential-drive body (left and right wheels set independently) costs about $50. Android app, training pipeline and firmware are open source.</p>
</div>
<div class="approach col-span-3">
  <img src="/fig/fleet_overview.png" class="contain" />
  <h3>OpenBot-Fleet [4]</h3>
  <p>The same phone-based robots, 72 of them in homes, with a cloud system for data and policies; point-goal navigation policies reach > 80% success in unseen homes.</p>
</div>
</div>

<div class="grid grid-cols-2 gap-6 mt-4">
  <div class="pc pro"><b>+</b> No onboard computer or camera: the phone does both, and keeps improving every year.</div>
  <div class="pc con"><b>−</b> Differential-drive robots driven by wheel speeds, not a car with steering.</div>
</div>

<div class="bridge">This work: <b>OpenBot's phone software</b> on <b>DonkeyCar's kind of vehicle</b>, an RC car with a steering servo and an ESC.</div>


<!--
[0:45] The phone as the computer. OpenBot is the base of this work; Fleet
scales it to 72 robots. Both are differential-drive robots. The gap: the phone approach on a
real car with steering, which is what this thesis builds.
-->

---
part: Goal
---

# Goal and research questions

<div class="lead mb-5">
An <b>Ackermann-steered RC car</b> that sees only through the phone's camera, computes only on the phone,
and learns <b>steering and throttle</b>, forward and in reverse, from demonstrations.
</div>

<div class="cards grid-cols-2">
  <div class="card"><h3>RQ1 · Feasibility</h3><p>Can it reliably drive an indoor track with junction turns and reversing, from about half an hour of data?</p></div>
  <div class="card"><h3>RQ2 · Temporal context</h3><p>Does a model that sees a short sequence of frames drive better than a single-frame model?</p></div>
  <div class="card"><h3>RQ3 · Evaluation</h3><p>Do offline metrics predict how well a model drives in closed loop?</p></div>
  <div class="card"><h3>RQ4 · Driver assistance</h3><p>Can the same single camera detect obstacles and lane departures well enough to stop or warn the car?</p></div>
</div>

<!--
[0:45] Built on the open-source OpenBot platform, extended from differential-drive robots
to a real car with steering. The car follows a high-level command: straight, left, right,
reverse. We come back to each question at the end.
-->

---
part: Outline
---

# Outline

<div class="toc">
  <div><span class="no">00</span><div><b>Introduction</b>Motivation, related work, goal and research questions</div></div>
  <div><span class="no">01</span><div><b>Smartphone-based platform</b>The car, firmware, Android app, web app</div></div>
  <div><span class="no">02</span><div><b>Learning to drive by imitation</b>Track, data, three models, turn-weighted loss</div></div>
  <div><span class="no">03</span><div><b>Evaluation on the track</b>320 closed-loop trials, offline metrics, speed on the phone</div></div>
  <div><span class="no">04</span><div><b>Driver assistance from one camera</b>Obstacle detection, lane departure warning</div></div>
  <div><span class="no">05</span><div><b>Conclusion</b>Answers to the research questions, limitations, future work</div></div>
</div>

<!--
[0:20] Just name the parts; don't read the subtitles.
-->

---
layout: hero
light: true
---

<div class="part-no">01</div>

# Smartphone-based platform

<div class="sub">The car · firmware · Android app · web app</div>

---
part: Platform
---

# The car

<div class="grid grid-cols-2 gap-8 items-center">
<div>

- **WLtoys 144001**, 1:14 scale RC car
- **Receiver board and servo replaced:** they accept no external signal
- **Hobbywing ESC** in forward/reverse mode and a **standard servo**
- **LilyGO T-Display-S3** (ESP32-S3) between phone and car
- **3D-printed** plate, adapters and phone clamp

<div class="stats grid-cols-2 mt-5">
  <div class="stat best"><div class="stat-num">≈ $114</div><div class="stat-label">2,970,000 VND, without the phone</div></div>
  <div class="stat"><div class="stat-num">1</div><div class="stat-label">sensor and computer: the phone</div></div>
</div>

</div>
<div class="grid grid-cols-1 gap-3">
  <img src="/fig/car_front.jpg" class="photo h-48 w-full object-cover" />
  <img src="/fig/car_rear.jpg" class="photo h-48 w-full object-cover" />
</div>
</div>

<!--
[1:00] The stock car has an integrated receiver board with no interface, and its 5-wire servo
can't take an external signal, so both were replaced: Hobbywing brushed ESC and a JX
PDI-1181MG servo. The ESC is in forward/reverse mode, because in F/B/R mode the first
reverse command only brakes, which the models don't expect. Parts designed in build123d.
The microcontroller is the most expensive electronic part only because of its display.
(Optional video: a close-up / walk-around of the car.)
-->

---
part: Platform
---

# Firmware and serial protocol

<div class="grid grid-cols-2 gap-8 items-center">
<div>

```text
h750      // heartbeat, 750 ms
i0,0      // indicators off
c-40,120  // a bit left, forward
i0,0,1    // reverse light on
c0,-80    // straight, reverse
```

- **Failsafe:** no heartbeat for 750 ms → the car stops
- **Indoor speed:** throttle mapped to a narrow pulse band
- **Rear display:** turn signals, reverse light, link status

</div>
<div>

<div class="grid grid-cols-3 gap-3">
  <figure class="plat"><img src="/fig/signal_left.jpg" class="tall" /><figcaption>Left signal</figcaption></figure>
  <figure class="plat"><img src="/fig/signal_right.jpg" class="tall" /><figcaption>Right signal</figcaption></figure>
  <figure class="plat"><img src="/fig/reverse_signal.jpg" class="tall" /><figcaption>Reverse light</figcaption></figure>
</div>

</div>
</div>

<!--
[1:00] Text protocol over USB-C at 115200 baud, one line per message; easy to test from a
serial terminal. The phone sends h750 every 250 ms, so one late message doesn't stop the car.
Throttle band: 1540-1565 µs forward and 1455-1425 µs reverse, starting where the motor
begins to turn, so full throttle is a slow jog.
The display helped during evaluation: you can read the model's command from the turn signals.
-->

---
part: Platform
---

# Android app: the Autopilot Session

<div class="grid grid-cols-5 gap-8 items-center">
<div class="col-span-2">

- **Steering + throttle** instead of OpenBot's left/right wheels
- **Indicator = model command:** −1 left, 0 straight, 1 right, 2 reverse
- **Two models**, forward and backward; the indicator picks one
- **Takeover:** the person steers, the model resumes on release

</div>
<div class="col-span-3">

<DemoVideo src="/videos/full_track_phoneview.mp4" h="20rem" />
<div class="caption text-center">Phone screen during a run: command, model prediction, sent command</div>

</div>
</div>

<!--
[1:30] Fork of the OpenBot robot app. Control changed from left/right to steering/throttle in
[-255, 255]; old OpenBot parts that still produce left/right are converted at one point.
Autopilot Session: both models loaded; the indicator decides which drives and is also the
model's command input, exactly as logged during data collection. 0.5 s stop on a change of
direction; throttle sign forced by the direction, the model only sets the speed.
Takeover: model resumes 0.3 s after the stick is released. Logging: who drove each frame,
prediction, inference time. Throttle modes Model / Fixed / Manual; evaluation used Model.
The clip is the phone screen while the recurrent model (rnn_final_seq0-3-6) drives with
Model throttle; the turn command (RIGHT cmd 1 / LEFT cmd -1) shows at the top left.
-->

---
part: Platform
---

# Web app: from recording to model on the phone

<div class="flow mb-5">
  <div><b>Inbox</b>phone uploads each recording; review it</div><span>›</span>
  <div><b>Sessions</b>split forward / backward, train / test</div><span>›</span>
  <div><b>Train</b>queued GPU jobs, live curves</div><span>›</span>
  <div><b>Models</b>metrics, plots, publish</div><span>›</span>
  <div><b>Phone</b>downloads the model automatically</div>
</div>

<img src="/fig/training_model_web.png" class="photo h-64 mx-auto" />

<!--
[0:45] Doing these steps by hand from the command line was slow and error-prone.
Built on OpenBot's Python server (aiohttp); the phone finds it on the LAN by mDNS
(_openbot-server._tcp), no configuration. Training runs as detached jobs, so restarting the
server doesn't kill a run. The Autopilot runs page extracts takeovers as new data.
CUT THIS SLIDE FIRST if you are short on time.
-->

---
layout: hero
light: true
---

<div class="part-no">02</div>

# Learning to drive by imitation

<div class="sub">Track · data · models · loss</div>

---
part: Learning
---

# Driving task and track

<div class="grid grid-cols-3 gap-8 items-center">
<div>

<img src="/fig/track_with_name.png" class="h-64 mx-auto" />

</div>
<div class="col-span-2">

<div class="lead mb-3">Indoor track with blue tape: a 2.5 m corridor and two side branches.</div>

| Manoeuvre | Command | Model |
|---|:-:|---|
| Corridor following, both directions | 0 | forward |
| Right turn into branch A | 1 | forward |
| Left turn into branch B | −1 | forward |
| Reversing out of A or B | 2 | backward |

<div class="grid grid-cols-2 gap-3 mt-4">
  <img src="/fig/track_01.jpg" class="photo h-24 object-cover w-full" />
  <img src="/fig/track_04.jpg" class="photo h-24 object-cover w-full" />
</div>

</div>
</div>

<!--
[0:45] Corridor 2.5 m x 0.3 m, branches 0.5 m x 0.2 m. The command picks the manoeuvre at a
junction. Forward and backward driving are two separate models.
-->

---
part: Learning
---

# Data collection

<div class="grid grid-cols-5 gap-8">
<div class="col-span-3">

<div class="cards grid-cols-2">
  <div class="card"><h3>Normal driving</h3><p>Clean laps of every manoeuvre.</p></div>
  <div class="card"><h3>Noise</h3><p>The app pushes the steering off; the label is the driver's correction.</p></div>
  <div class="card"><h3>Recovery</h3><p>Start near a wall or at an angle, drive back to the centre.</p></div>
  <div class="card"><h3>Takeover</h3><p>The model drives, the person corrects its failures (DAgger idea).</p></div>
</div>

<DemoVideo class="mt-4" h="9rem" todo="Driving with noise: the car is pushed off, the driver corrects" />

</div>
<div class="col-span-2 stats">
  <div class="stat best"><div class="stat-num">56,492</div><div class="stat-label">frames · 650 recordings · 23 sessions</div></div>
  <div class="stat"><div class="stat-num">31.4 min</div><div class="stat-label">19.9 min forward · 11.5 min backward</div></div>
  <div class="stat"><div class="stat-num">10,224</div><div class="stat-label">test frames, split per recording (20 %)</div></div>
</div>
</div>

<!--
[1:30] Behavioural cloning only sees the human's good path, but the model's own errors take it
elsewhere, so the data must show corrections. Noise: disturbances of 1-2 s, applied only to the
command sent to the car, not to the recorded one. Recovery recordings proved important: without
them a small error at the start of a turn ends in a collision. 2,297 training frames come from
takeovers. Recorded morning, afternoon and evening: lighting changes the track a lot.
Split per recording, not per frame: consecutive frames are near copies.
OpenBot's dataset was about 45,000 frames / 30 min, comparable.
-->

---
part: Learning
---

# Straight frames dominate → turn-weighted loss

<img src="/fig/dataset_steering_hist.png" class="h-40 mx-auto" />

<div class="grid grid-cols-2 gap-8 items-center mt-3">
<div class="stat">

$$
\mathcal{L} = w^2\,\Delta s^2 + \tfrac{1}{2}\left(\Delta s^2 + \Delta t^2\right), \quad w = |s| + 0.05
$$

</div>
<div>

- **43.4 %** of forward frames have steering exactly 0
- A turn error at full lock counts **≈ 440×** a straight one
- OpenBot's idea, written for steering and throttle

</div>
</div>

<!--
[0:45] With plain MSE a model gets a low loss by predicting ~0 steering everywhere and then
steers too little in turns. Full lock: w^2 = 1.10; straight: w^2 = 0.0025. The weight depends
only on |s|, so left and right count equally. The plain term keeps the throttle trained on
every frame.
-->

---
part: Learning
---

# Three driving models

<div class="tight">

| Model | Origin | Input frames | Command input | Parameters | Trained for |
|---|---|:-:|---|--:|---|
| **CIL-Mobile-Fast** | OpenBot [1], after CIL [6] | 1 | MLP 16-16 + raw command | 1,324,564 | forward, backward |
| **PilotNet** | OpenBot's implementation of NVIDIA's [5] | 1 | MLP 1-1 + raw command | 9,572,660 | forward |
| **Recurrent model** | DonkeyCar RNN [2], **extended here** | 3 (200 ms) | MLP 16-16 + raw command | 495,552 | forward, backward |

</div>

<div class="cards grid-cols-3 mt-6">
  <div class="card"><h3>CIL-Mobile-Fast</h3><p>OpenBot's fastest conditional model: the single-frame baseline.</p></div>
  <div class="card"><h3>PilotNet</h3><p>A second single-frame baseline, as in OpenBot, with about seven times as many parameters.</p></div>
  <div class="card"><h3>Recurrent model</h3><p>Sees a short sequence of frames, so it can perceive how the car moves.</p></div>
</div>

<!--
[0:45] All three output steering and throttle with a linear layer, so the throttle can be
negative and the same architecture works as the backward model. PilotNet was trained for
forward driving only. Next: one part per model, architecture, training and predictions.
-->

---
part: Learning
---

# Training procedure, common to all models

<div class="grid grid-cols-2 gap-8">
<div class="tight">

| Setting | Value |
|---|---|
| Optimiser | Adam, learning rate 3·10⁻⁴ |
| Batch size / max. epochs | 128 / 100 |
| Validation set | test recordings of the selected sessions |
| Early stopping | 20 epochs without a better validation loss |
| Checkpoint | lowest validation loss |
| Loss | turn-weighted, b = 0.05 |
| Hardware | NVIDIA RTX 3050 |

</div>
<div>

### Augmentation

- **Colour jitter:** hue, saturation, brightness, contrast; one change for all three frames of a sequence
- **Horizontal flip** (p = 0.5): steering negated, left and right commands swapped
- **Rotation** ±5°: the phone holder is not perfectly level

### Deployment

TensorFlow Lite with 8-bit weights (≈ 1 byte per parameter), on the phone's CPU with 4 threads.

</div>
</div>

<!--
[0:45] Learning rate, epochs and colour jitter follow OpenBot's training process; batch size,
b and the flip probability follow the defaults of its training code. No systematic search
and no ablation. The only addition is the rotation.
Dynamic-range quantisation: weights stored as 8-bit integers with a scale, activations stay
32-bit float; all results on the car were obtained with these converted files.
-->

---
part: Learning
---

# CIL-Mobile-Fast · architecture

<img src="/diagrams/cil-arch.svg" class="diagram h-40" />

<div class="grid grid-cols-5 gap-8 mt-5">
<div class="col-span-3 text-sm">

- **Image:** 5 conv layers (32, 32, 64, 64, 128 filters, stride 2), each with batch norm and dropout 0.2 → 1,792 features → 2 × FC 512
- **Command:** MLP 16-16, joined with the image features; the raw command is fed again before each FC 64
- **Output:** 2 linear units, so the throttle can be negative: the same network is the backward model

</div>
<div class="col-span-2 stats sm grid-cols-3">
  <div class="stat best"><div class="stat-num">1.32 M</div><div class="stat-label">parameters</div></div>
  <div class="stat"><div class="stat-num">1.35 MB</div><div class="stat-label">.tflite file</div></div>
  <div class="stat"><div class="stat-num">4.8 ms</div><div class="stat-label">per frame</div></div>
</div>
</div>

<!--
[0:45] OpenBot's lightweight variant of conditional imitation learning (Codevilla et al.),
designed to run in real time on a phone. Feeding the raw command before each later layer lets
it directly influence the decision until the output. 1,324,564 parameters including 5,376
batch-norm parameters.
-->

---
part: Learning
---

# PilotNet · architecture

<img src="/diagrams/pilotnet-ob-arch.svg" class="diagram h-40" />

<div class="grid grid-cols-5 gap-8 mt-5">
<div class="col-span-3 text-sm">

- **Image:** 3 conv 5×5 stride 2 (24, 36, 48) and 2 conv 3×3 (64, 64), batch norm, no dropout → 8,000 features → FC 1164 → FC 100
- **Command:** MLP 1-1, then FC 50; the raw command is fed again before FC 10 and the output
- **vs. NVIDIA's PilotNet:** adds the command, two outputs, batch norm and the FC 1164 layer

</div>
<div class="col-span-2 stats sm grid-cols-3">
  <div class="stat best"><div class="stat-num">9.57 M</div><div class="stat-label">parameters, 97 % in FC 1164</div></div>
  <div class="stat"><div class="stat-num">9.59 MB</div><div class="stat-label">.tflite file</div></div>
  <div class="stat"><div class="stat-num">10.8 ms</div><div class="stat-label">per frame</div></div>
</div>
</div>

<!--
[0:45] Used as provided by OpenBot, as a second single-frame baseline that differs mainly in
size. 9,572,660 parameters, matching the 9.6 M reported by OpenBot; 9,313,164 of them connect
the 8,000 image features to 1,164 units. In OpenBot's paper: 83 % vs 89 % success for
CIL-Mobile-Fast, but faster (60 vs 47 FPS).
-->

---
part: Learning
---

# Recurrent model · architecture

<img src="/diagrams/rnn-arch.svg" class="diagram h-60" />

<div class="grid grid-cols-5 gap-8 mt-4">
<div class="col-span-3 text-sm">

- **Per frame, shared weights:** 4 conv (24, 32, 32, 32, dropout 0.3), 2×2 max pool, FC 100
- **Time:** 2 × LSTM 128 (dropout 0.1) over the 3 frames, oldest first
- **Changes to DonkeyCar's pilot:** command input, every third frame (200 ms span), turn-weighted loss

</div>
<div class="col-span-2 stats sm grid-cols-3">
  <div class="stat best"><div class="stat-num">0.50 M</div><div class="stat-label">parameters</div></div>
  <div class="stat"><div class="stat-num">0.53 MB</div><div class="stat-label">.tflite file</div></div>
  <div class="stat"><div class="stat-num">12.0 ms</div><div class="stat-label">per frame</div></div>
</div>
</div>

<!--
[1:00] A single frame shows where the car is, not how it moves. Command branch identical to
CIL's; raw command before FC 128, 64, 10 and the linear output. 495,552 parameters, fewer than
CIL even with three frames, because each frame is reduced to 100 features. No batch norm.
Over 66 ms (consecutive frames) the car moves too little for the difference to be informative.
Input: one 96 x 256 x 9 tensor, frames stacked along the colour channels, separated inside the
model, so training and phone use the same input format.
-->

---
part: Learning
---

# Recurrent model · running it on the phone

<div class="grid grid-cols-2 gap-8 items-center">
<div>

<div class="lead mb-3">Inference runs only on some camera frames, so the last three <i>processed</i> frames are not 100 ms apart.</div>

- Every camera frame goes into a **frame history** (ring buffer), on the camera thread
- At inference, the frames **closest to 200, 100 and 0 ms old** are taken
- Too little history (just opened): the oldest frame is repeated, like a car standing still

</div>
<div>

<img src="/diagrams/frame-history.svg" class="diagram" />

</div>
</div>

<!--
[0:45] Stacking the last three processed frames would show the model more apparent motion
than it was trained on. On the Autopilot Session screen each direction with a sequence model
has its own history; the 0.5 s stop on a change of direction is longer than the 200 ms stack.
-->

---
layout: hero
light: true
---

<div class="part-no">03</div>

# Evaluation on the track

<div class="sub">Closed-loop trials · offline metrics · speed on the phone</div>

---
layout: hero
light: true
---

<div class="part-no">04</div>

# Driver assistance from one camera

<div class="sub">Obstacle detection · lane departure warning</div>

---
layout: hero
light: true
---

<div class="kicker">Appendix</div>

# Backup slides

<div class="sub">For questions</div>

---
part: Backup
---

# Dataset

| | Recordings | Training frames | Test frames | Duration |
|---|--:|--:|--:|--:|
| Forward | 428 | 29,762 | 6,000 | 19.9 min |
| Backward | 222 | 16,506 | 4,224 | 11.5 min |
| **Total** | **650** | **46,268** | **10,224** | **31.4 min** |

<div class="caption">Two recordings contain both directions and are counted in both rows. 2,297 training frames come from takeovers.</div>

---
part: Backup
---

# PilotNet · predictions on test frames

<img src="/fig/pilotnet_fwd_eval_samples.png" class="photo h-96 mx-auto" />
<div class="caption text-center">The same 20 forward test frames as for CIL-Mobile-Fast. Green: recorded command, orange: prediction.</div>

---
part: Backup
---

# PilotNet (OpenBot's implementation)

<img src="/diagrams/pilotnet-ob-arch.svg" class="diagram h-64" />

<div class="mt-4">

9,572,660 parameters; 9,313,164 (97 %) in the first fully connected layer (8,000 → 1,164).
In OpenBot's paper: 83 % vs 89 % success for CIL-Mobile-Fast, but faster (60 vs 47 FPS).

</div>

---
part: Backup
---

# Confidence intervals (night)

<div class="tight">

| Rate | Successes | 95 % Wilson CI |
|---|:-:|:-:|
| CIL-Mobile-Fast, total | 56/60 | 84.1 – 97.4 % |
| Recurrent, total | 50/60 | 72.0 – 90.7 % |
| CIL-Mobile-Fast, forward | 40/40 | 91.2 – 100 % |
| PilotNet, forward | 36/40 | 76.9 – 96.0 % |
| Recurrent, forward | 34/40 | 70.9 – 92.9 % |
| CIL-Mobile-Fast, backward | 16/20 | 58.4 – 91.9 % |
| Recurrent, backward | 16/20 | 58.4 – 91.9 % |
| PilotNet vs recurrent, forward (Fisher p) | 36 vs 34 / 40 | p = 0.737 |

</div>

---
part: Backup
---

# Offline results, all five models

| Model | Direction | Within 0.1 ↑ | Direction ↑ | Steering MAE ↓ | Throttle MAE ↓ |
|---|---|:-:|:-:|:-:|:-:|
| CIL-Mobile-Fast | forward | 37.6 % | 73.3 % | 0.197 | 0.161 |
| PilotNet | forward | 34.9 % | 71.2 % | 0.208 | 0.155 |
| Recurrent | forward | **42.9 %** | **77.4 %** | **0.183** | **0.150** |
| CIL-Mobile-Fast | backward | 40.9 % | 75.1 % | 0.216 | 0.142 |
| Recurrent | backward | **41.6 %** | **80.2 %** | **0.191** | **0.128** |

<div class="caption">Test split: 6,000 frames forward, 4,224 backward. Checkpoint = lowest validation loss.</div>

---
part: Backup
---

# U-Net segmentation accuracy and speed

<div class="grid grid-cols-2 gap-8">
<div class="tight">

| Data | Frames | Floor | Tape | Mean IoU |
|---|--:|--:|--:|--:|
| Val., obstacle runs | 1,699 | 0.920 | 0.747 | 0.843 |
| Val., driving data | 1,030 | 0.968 | 0.720 | 0.866 |
| Val., all | 2,729 | 0.940 | 0.741 | 0.852 |
| Unseen recording | 31 | 0.961 | 0.472 | 0.784 |

<div class="caption">Against the automatic labels, not hand labels.</div>

</div>
<div class="tight">

| Backend | Median | Frames/s | Skipped |
|---|--:|--:|--:|
| CPU, 4 threads | 35.1 ms | 17.8 | 39 % |
| **GPU** | **14.1 ms** | **27.9** | **7 %** |
| NPU | 19.2 ms | 23.5 | 22 % |

<img src="/diagrams/unet-arch.svg" class="diagram h-36 mt-4" />

</div>
</div>

---
part: Backup
---

# Driver-assistance flow

<img src="/diagrams/adas-flow.svg" class="diagram h-104" />

---
part: Backup
---

# Loss function: two simple models

<div class="lead mb-3">10 frames: <b>9 straight</b> (s = 0) and <b>1 sharp turn</b> (s = 1). Throttle predicted perfectly (Δt = 0).</div>

- **Model U (under-steers):** perfect on every straight (0), steers only 0.5 in the turn
- **Model W (wiggly):** predicts 0.2 on every straight, steers 0.9 in the turn

<div class="tight max-w-3xl mx-auto mt-4">

| | Plain MSE | Turn-weighted |
|---|--:|--:|
| Model U (under-steers) | **0.0125** (wins) | 0.0401 |
| Model W (wiggly, turns well) | 0.0185 | **0.0197** (wins) |

</div>

<div class="bridge">Plain MSE prefers the car that does not turn enough; the turn-weighted loss prefers the one that gets the turn right.</div>

<!--
Plain MSE (mean of 1/2 ds^2):
U: only the turn is wrong, 1/2 x 0.5^2 = 0.125, / 10 = 0.0125.
W: 9 x 1/2 x 0.2^2 = 0.18, turn 1/2 x 0.1^2 = 0.005, total 0.185, / 10 = 0.0185.
Turn-weighted:
U: turn 1.1025 x 0.25 + 0.125 = 0.4006, / 10 = 0.0401.
W: straights 9 x (0.0001 + 0.02) = 0.1809, turn 1.1025 x 0.01 + 0.005 = 0.0160, total 0.1969, / 10 = 0.0197.
Side effect: the loss accepts some wiggle on straights for good turns (the cil wiggle seen on the car).
-->
