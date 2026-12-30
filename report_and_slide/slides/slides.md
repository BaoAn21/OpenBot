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
Supervisor: <b>PhD Le Trong Nhan</b><br/>
Reviewer: <b>PhD Trinh Le Huy</b><br/>
<span class="small">Faculty of Computer Science and Engineering · Ho Chi Minh City University of Technology</span>
</div>

<!--
Chào thầy, (mọi người)
giới thiệu tên
trình bày về áp dụng deep learning, trên smartphone cho xe tự
-->

---
layout: hero
light: true
---

# Introduction

<!--
add note here
-->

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
Thị trường xe tự lái đang rất là phát triển, từ những công ty chuyên về chở khách thật(như tesla, waymo)
nói về xe cybercab mới ra mắt của tesla, không có vô lăng, chạy full 8 camera xung quanh.
và thân thiện hơn thì có robot giao hàng, hoạt động trong khu phố cụ thể, hoặc khuôn viên trường học
-->

---
part: Motivation
---

# Research platform

<div class="grid grid-cols-3 gap-x-6 gap-y-3">
  <figure class="platform-card"><img src="/fig/openbot_demo_image.jpg" /><h3>OpenBot · $50</h3><p>Smartphone (not included)</p></figure>
  <figure class="platform-card"><img src="/fig/donkeycar_trim.jpg" /><h3>DonkeyCar · $250</h3><p>Raspberry Pi</p></figure>
  <figure class="platform-card"><img src="/fig/deepracer_trim.jpg" /><h3>AWS DeepRacer · $400</h3><p>Intel Atom</p></figure>
  <figure class="platform-card"><img src="/fig/f1tenth_car.jpg" /><h3>F1TENTH</h3><p>NVIDIA Jetson · LiDAR</p></figure>
  <figure class="platform-card"><img src="/fig/duckietown_car.jpg" /><h3>Duckietown · ≈ $770</h3><p>NVIDIA Jetson</p></figure>
  <figure class="platform-card"><img src="/fig/MIT_racecar.jpg" /><h3>MIT RACECAR</h3><p>NVIDIA Jetson · LiDAR</p></figure>
</div>

<!--
còn về các thiết bị dùng để kiểm thử và nghiên cứu cũng có rất nhiều project, như ở đây.
chúng sử dụng sensors khá giống với những chiếc xe thương mại, là có camera, lidar, và 1 bộ não, thường sẽ là rasbperri hoặc nvidia jetson, chỉ có OpenBot mà em tìm thấy, họ xài smartphone, và đó cũng là project mà em dựa vào
-->

---
layout: hero
light: true
---

# Related work

<!--
add note here
-->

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
project em có thể nói là 1 bản fork của OpenBot, họ như là 1 framework, bao gồm đầy đủ các tính năng
-->

---
part: Related work
---

# Why a smartphone?

<div class="grid grid-cols-5 gap-8 items-center">
<div class="col-span-3">

- **Everywhere:** most people already own a smartphone, and old phones are cheap
- **AI on the phone is feasible:** CPU, GPU and NPU on one chip; here a driving model takes 4.8 ms per frame on the CPU and the segmentation network 14.1 ms on the GPU
- **Camera and sensors built in:** no separate computer or camera on the car
- **Reusable on a real car:** the same app, with the phone behind the windshield facing the road, can warn the driver; this thesis tests the idea as an extension (obstacle and lane departure warnings)

</div>
<div class="col-span-2 grid grid-cols-2 gap-6 items-center justify-items-center">
  <img src="/fig/xiaomi14T.jpg" class="h-40 object-contain" style="mix-blend-mode: multiply;" />
  <img src="/fig/smartphone_CPU.jpg" class="h-32 object-contain" style="mix-blend-mode: multiply;" />
  <img src="/fig/wifi_symbol.png" class="h-24 object-contain" style="mix-blend-mode: multiply;" />
  <img src="/fig/bluetooth_symbol.png" class="h-24 object-contain" style="mix-blend-mode: multiply;" />
</div>
</div>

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
  <img src="/fig/donkeycar_smallsize_demo.jpg" class="photo h-56 w-full object-contain" />
</div>
</div>

<!--
add note here

DRAFT. A Raspberry Pi or Jetson Nano and a wide-angle camera on an off-the-shelf 1:16-1:10
RC car, driving the steering servo and ESC by PWM. About $250 for a complete car. Grew out
of the DIY Robocars races. The recurrent model of this thesis comes from DonkeyCar's RNN.
-->
---
part: Related work
---

# Related work: NVIDIA PilotNet

<div class="grid grid-cols-5 gap-8 items-center">
<div class="col-span-3">

- **End-to-end driving:** one CNN maps the camera image directly to the steering, learned from human driving
- **OpenBot** and **DonkeyCar** follow the same idea; OpenBot's CIL-Mobile-Fast adds a command input and also predicts the throttle
- PilotNet is one of the three driving models compared in this thesis (with modification)

</div>
<div class="col-span-2">
  <img src="/fig/pilotnet_architecture.jpg" class="h-96 mx-auto object-contain" />
</div>
</div>

<!--
add note here

Bojarski et al., 2016: input 66x200 image, 5 convolutional layers, 3 fully connected layers.
-->
---
part: Contributions
---

# Contributions

1. **Driving models on the phone:** data from the phone's camera → training → conversion to TensorFlow Lite → running on the phone's CPU and GPU
2. **Phone-to-car control:** steering and throttle sent from the phone to the car's microcontroller, which drives the steering servo and the motor for autonomous driving
3. **Driver-assistance features on the phone:** obstacle and lane departure warnings from the single camera, a first step towards a real car
4. **Evaluation of the system:** 320 closed-loop trials on the track, and the inference time of each model on the phone

<!--
add note here

Driving models run on the CPU (4.8 ms CIL-Mobile-Fast); the segmentation network on the GPU
(14.1 ms).
-->
---
part: System
---

# System overview

<img src="/diagrams/system-architecture.svg" class="diagram h-96" />

<!--
add note here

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

<div class="toc" style="grid-template-columns: 1fr; gap: 0.55rem;">
  <div><span class="no">01</span><div><b>RC car platform</b>Follow real-car technique</div></div>
  <div><span class="no">02</span><div><b>AI on an edge device</b>The driving models run on the smartphone</div></div>
  <div><span class="no">03</span><div><b>Training the driving models</b>Data collection, processing and imitation learning</div></div>
  <div><span class="no">04</span><div><b>Evaluation</b>Closed-loop trials on the track and speed on the phone</div></div>
  <div><span class="no">05</span><div><b>Extensions</b>Obstacle and lane departure warnings from the camera</div></div>
  <div><span class="no">06</span><div><b>Conclusion</b>Limitations and future work</div></div>
</div>

<!--
add note here

DRAFT. Alternative, shorter grouping: Introduction/background · Implementation · Evaluation.
-->
---
layout: hero
light: true
---

<div class="part-no">01</div>

# RC car platform

<div class="sub">Follow real-car technique</div>

<!--
add note here
-->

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
add note here

Report 3.3. The stock 5-wire servo is driven directly by the receiver board, so both had to go.
F/R mode: a pulse below neutral reverses at once; in F/B/R mode the first reverse only brakes.
-->
---
part: Vehicle
---

# 1.2 Hardware

<div class="grid grid-cols-2 gap-6">
  <img src="/fig/assembly_car.jpg" class="photo h-52 w-full object-cover" />
  <img src="/fig/full_assembly_iso.jpg" class="photo h-52 w-full object-contain" />
</div>

- **ESC and servo** installed on the chassis in place of the stock receiver board
- **Microcontroller** (next slide) on a 3D-printed stand, linked to the phone by one USB-C cable
- **3D-printed** plate, adapters, phone clamp, display stand and case replace the body shell
- Parts cost 2,970,000 VND (≈ $114) without the phone

<!--
add note here

Report Figures 3.7 (chassis with ESC and servo) and 3.8 (CAD of the 3D-printed mount). Parts designed in build123d, printed by a service.
-->
---
part: Microcontroller
---

# 1.3 Microcontroller

<div class="grid grid-cols-5 gap-6 items-center">
<div class="col-span-2">

<img src="/fig/lilygo.jpg" class="h-44 mx-auto object-contain mb-3" />

- **LilyGO T-Display-S3** (ESP32-S3)
- Built-in 1.9-inch display: turn signals and reverse light at the rear of the car
- USB-C port: power and serial link to the phone
- PWM to the ESC (GPIO 1) and the servo (GPIO 10)

</div>
<div class="col-span-3">
  <img src="/fig/lilygo_pinmap.jpg" class="h-96 mx-auto object-contain" />
</div>
</div>

<!--
add note here

ESP32-S3 with 16 MB flash and a 170 x 320 ST7789 display. Most pins are taken by the display
and the buttons; the car needs only two, one for the servo and one for the ESC.
-->
---
part: Microcontroller
---

# 1.4 Connection to the phone

<div class="grid grid-cols-2 gap-8">
<div>

- **One USB-C cable:** the phone is the USB host and powers the board
- **Serial over USB** (the ESP32-S3's built-in USB, UART-style): 115200 baud
- The model's steering and throttle in \[−1, 1\] are multiplied by 255 and sent as one text line
- The first character of a line gives the message type
- Modified from Openbot original tank-style driving to ankerman-style driving

</div>
<div class="tight">

| Message | Sent | Meaning |
|---|---|---|
| `c<steering>,<throttle>` | every model output | Drive, both in \[−255, 255\] |
| `i<left>,<right>[,<reverse>]` | on a change | Turn signals, reverse light |
| `h750` | every 250 ms | Heartbeat |
| `f` | on request | Board replies with its robot type |

```text
h750      // heartbeat, 750 ms
i0,0      // indicators off
c-40,120  // slightly left, forward
i0,0,1    // reverse light on
c0,-80    // straight, reverse slowly
```

</div>
</div>

<!--
add note here

OpenBot's protocol sent left/right wheel speeds; it was changed to steering and throttle for
the Ackermann car. Unknown messages are ignored, so the protocol can be tested by hand from a
serial terminal. Report 3.4 and 3.5. The firmware is built with CDCOnBoot=cdc, so the
Arduino Serial object is the USB-C port; no UART pins or USB adapter are used.
-->
---
part: Microcontroller
---

# 1.5 Firmware: from command to pulse

<div class="grid grid-cols-2 gap-10">
<div>

- **50 Hz pulse** from the ESP32-S3's PWM: **GPIO 10** → servo, **GPIO 1** → ESC
- **Loop:** read serial → check heartbeat → write pulses
- **Steering:** −255…255 → measured stops, each side separately, so 0 is straight
- **Throttle:** narrow band where the motor just starts, so the car stays slow indoors
- **Failsafe:** no heartbeat for 750 ms → the car stops

</div>
<div class="tight">

| Signal | Pulse width |
|---|--:|
| Steering left stop | 1550 µs |
| Steering straight | 1320 µs |
| Steering right stop | 1080 µs |
| Throttle forward | 1540 – 1565 µs |
| Neutral | 1500 µs |
| Throttle reverse | 1455 – 1425 µs |

</div>
</div>

<!--
add note here

The board also starts in the stopped state, sending the neutral pulse from the moment it is
powered. 750 ms = three heartbeat periods, so one late message does not stop the car.
-->
---
part: Microcontroller
---

# 1.6 Wiring

<div class="grid grid-cols-5 gap-8 items-center">
<div class="col-span-2">

- **Phone → ESP32-S3:** one USB-C cable for power and serial
- **GPIO 1 → ESC:** throttle signal
- **GPIO 10 → servo:** steering signal
- **Battery → ESC**, which drives the motor
- **ESC's 6 V output → servo** power
- All grounds connected

</div>
<div class="col-span-3">
  <img src="/fig/wiring.png" class="h-96 w-full object-contain" />
</div>
</div>

<!--
add note here

Report Figure 3.13. The ESC's built-in battery eliminator circuit (BEC) gives the 6 V for the
servo, so no separate regulator is needed.
-->
---
part: Vehicle
---

# 1.7 Final

<div class="grid grid-cols-2 gap-6 mt-2">
  <img src="/fig/car_front.jpg" class="photo h-96 w-full object-cover" />
  <img src="/fig/car_rear.jpg" class="photo h-96 w-full object-cover" />
</div>

<!--
add note here

Report Figure 3.2, the final RC car: front view, and top rear three-quarter view.
-->
---
part: Vehicle
---

# Demo

<div class="flex justify-center">
  <DemoVideo src="/videos/assembly_demo.mp4" h="24rem" />
</div>

<!--
add note here
-->

---
layout: hero
light: true
---

<div class="part-no">02</div>

# AI on an edge device

<div class="sub">The driving models run on the smartphone</div>

<!--
add note here
-->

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

<!--
add note here
-->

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

<!--
add note here
-->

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
add note here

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
add note here

The throttle sign matters because some models have a linear throttle output and the ESC is in
forward/reverse mode. Fixed throttle: all models drive at the same speed, so runs compare
steering alone. Each run can be logged frame by frame for the evaluation.
-->
---
layout: hero
light: true
---

<div class="part-no">03</div>

# Training the driving models

<div class="sub">Data collection, processing and imitation learning</div>

<!--
add note here
-->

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
add note here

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
lái phải đều tay, không giật cục quá nhiều.
ghi hình ở mọi điều kiện ánh sáng, như hình là buổi sáng, có bóng đổ từ cửa sổ, 1 phần sẽ làm nhiễu model, và buổi tối  không có bóng đổ.
vì khi record sẽ phần lớn là đi thẳng, nên khi em record sẽ bật noise(giải thích) và đặt xe ở góc lạ, bẻ lái về
-->

---
part: Training computer
---

# 3.2 Training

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
em built 1 trang web ddown giản để cho quá trình training được dễ dàng hơn, em sẽ demo ở trang sau
-->

---
part: Data processing
---

# 3.3 Data processing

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
còn đây là giá trị khi map data xong,
có tổng cộng x record, vào sáng, sớm, kể cả record sau khi takeover qua 1 vài round training
về số liệu sáng tối thì có 1 chút lẫn
-->

---
part: Data processing
---

# 3.3 Data processing - Webapp

<div class="lead mb-4">The data processing steps can be done in a web app, which makes the training pipeline faster.</div>

- **Review** each uploaded recording: camera frames with steering, throttle and command
- **Split** recordings into sessions: forward / backward, train / test
- **Train** and **publish** the model to the phone from the same page

<div class="grid grid-cols-2 gap-6 mt-4">
  <img src="/fig/data_visualize_web.png" class="photo h-44 w-full object-contain" />
  <img src="/fig/data_train_test_web.png" class="photo h-44 w-full object-contain" />
</div>

<!--
có webapp để hỗ trợ việc training được nhanh hơn, 
data sau khi log sẽ được đẩy lên PC qua wifi nội bộ, em sẽ review là add những data này vào dataset, sau đó split train set và valid set, và train, model sau khi train sẽ tự động được đẩy xuống smartphone -> tăng cường kiểm thử
-->

---
part: Data processing
---

# 3.3 Data processing - Webapp demo

<div class="flex justify-center">
  <DemoVideo src="/fig/training_web_demo.mp4" h="26rem" />
</div>

<!--
thì đây là demo em thao tác với webapp, em có thể xem giá trị throttle steering
nhớ bật autopilot để demo
-->

---
part: Training
---

# 3.4 Training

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
giá trị mặc định của OpenBot, pc em có nvidia 3050, train khá nhanh
-->

---
part: Models
---

<v-switch>
<template #0>

# 3.5 Model architecture: overview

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

# 3.5 Model architecture: loss function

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

# 3.5 Model architecture: loss function example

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
tín hiệu xi nhan sẽ được truyền dần vào, tránh bị loãng
cùng chênh 0.2,
-->

---
part: Models
---

# 3.5 PilotNet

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
add note here

DRAFT skeleton. OpenBot's implementation of NVIDIA's PilotNet.
-->
---
part: Models
---

# 3.5 CIL-Mobile-Fast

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
add note here

DRAFT skeleton. OpenBot's fastest conditional model, after CIL.
-->
---
part: Models
---

# 3.5 Recurrent model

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
add note here

DRAFT skeleton. DonkeyCar's RNN, extended here with a command input and the turn-weighted loss.
-->
---
layout: hero
light: true
---

<div class="part-no">04</div>

# Evaluation

<div class="sub">Closed-loop trials on the track and speed on the phone</div>

<!--
add note here
-->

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
add note here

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
add note here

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
add note here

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

<!--
add note here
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
add note here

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
add note here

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

<!--
add note here
-->

---
part: Evaluation
---

# 4.2 Full track result - phone view

<div class="flex justify-center">
  <DemoVideo src="/videos/full_track_phoneview.mp4" h="24rem" />
</div>

<!--
add note here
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
add note here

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
add note here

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
add note here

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
add note here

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

<!--
add note here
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
add note here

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

<div class="sub">Obstacle and lane departure warnings from the camera</div>

<!--
add note here
-->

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
add note here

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
add note here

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
add note here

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
add note here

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
add note here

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
add note here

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
add note here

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

<!--
add note here
-->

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
add note here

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
add note here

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

<!--
add note here
-->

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
add note here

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
add note here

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
add note here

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

<!--
add note here
-->

---
part: Extensions
---

# 5.5 Extensions - demo

<div class="flex justify-center">
  <DemoVideo src="/videos/somehow_work_cut.mp4" h="24rem" />
</div>

<!--
add note here
-->

---
layout: hero
light: true
---

<div class="part-no">06</div>

# Conclusion

<div class="sub">Limitations and future work</div>

<!--
add note here
-->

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
add note here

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
add note here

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
add note here

[0:10] Don't read it; leave it up for a moment. Full list in the report.
-->
---
layout: hero
image: /fig/bg_car_rear.jpg
---

# Thank you

<!--
add note here
-->
