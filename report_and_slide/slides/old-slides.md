<!--
Old draft slides, moved out of slides.md on 2026-12-25 so they are not in the
exported deck. Not loaded by Slidev; copy a slide back into slides.md to use it.
-->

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

