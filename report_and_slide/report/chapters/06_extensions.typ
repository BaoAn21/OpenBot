#import "../template.typ": ai-added, ai-inline, docx-note

= Extensions <ch:extensions>

== Introduction <sec:ext-intro>
The platform of @ch:platform drives the car with the models of @ch:learning, but it leaves
two things open. First, the Android application uses TensorFlow Lite 2.4.0
(@tab:app-build), and all models of @ch:learning were run on the phone's CPU. Second, the
car has no notion of safety of its own: the driving models only imitate the person, and
nothing stops the car when an obstacle appears in front of it or warns when it is about to
leave its lane. This chapter extends the platform in these two directions while keeping
the car, the firmware and the serial protocol unchanged.

The first extension is OpenBot Pilot, a new Android application that runs the driving
models of @ch:learning on LiteRT 2.x, a newer runtime that loads the same `.tflite` files,
and can run them on the phone's CPU, GPU or NPU (@sec:pilot). The second is camera-based driver assistance. A
small U-Net segments every camera frame into floor, lane tape and everything else
(@sec:unet). Its training labels are generated automatically, following the self-supervised
floor labels of OpenBot-Fleet @muller2024fleet, so no frame had to be labelled by hand. On
the phone, the mask drives an obstacle detection and a lane departure warning (@sec:adas).
Both use only the image of the phone's single camera: the car carries no LiDAR, depth
camera, stereo camera or ultrasonic sensor.

The contributions of this chapter are the OpenBot Pilot application (@sec:pilot); the
automatic labelling pipeline and the floor and lane-tape segmentation network
(@sec:unet); and the obstacle detection and the lane departure warning on the phone, whose rules
are checked against their Python reference by unit tests (@sec:adas). @sec:ext-results
presents the results, @sec:ext-issues the practical issues, and @sec:ext-summary summarises
the chapter.

== OpenBot Pilot: the Driving Models on LiteRT <sec:pilot>

=== Purpose and Scope
The original application is still needed for recording: its data logger, its recording
format and its upload to the web application (@sec:webapp) are the basis of the dataset of
@ch:learning. Upgrading its runtime would put this pipeline at risk. A separate
application was therefore written that only drives. Recording, data logging and uploads
stay in the original application, which keeps TensorFlow Lite 2.4.0. The two applications
can be installed side by side (`org.openbot` and `org.openbot.pilot`), but only one of them
can hold the USB link to the microcontroller at a time.

OpenBot Pilot drives the car exactly like the Autopilot Session screen of the original
application (@sec:app-session), with the same models. The trained `.tflite` files that the
web application publishes are copied to the phone and loaded without being exported again:
the inputs of a model are found by its `serving_default` signature. Both kinds of models of
@ch:learning are supported: single-frame models such as CIL-Mobile-Fast and PilotNet, and
frame-stack models such as the recurrent model.

=== Architecture of the Application
The application is written in Kotlin, with Jetpack Compose for its screen. Its build
environment is given in @tab:pilot-build and its code is organised into the packages of
@tab:pilot-packages.

#figure(
  table(
    columns: (auto, auto),
    align: left,
    table.header([*Component*], [*Version*]),
    [Android Gradle Plugin], [9.5.3],
    [Kotlin], [2.4.21],
    [Compile SDK / target SDK], [API level 37 / 36],
    [LiteRT (CPU, GPU and MediaTek NPU runtime)], [2.4.1],
    [CameraX], [1.7.0],
    [usb-serial-for-android], [3.12.0],
  ),
  caption: [Build environment of OpenBot Pilot.],
) <tab:pilot-build>

#figure(
  {
  set par(justify: false)
  table(
    columns: (auto, 1fr),
    align: left,
    table.header([*Package*], [*Contents*]),
    [`vehicle`], [USB serial link, the vehicle protocol with its heartbeat, and the control
      command],
    [`input`], [Mapping of the gamepad's axes and buttons],
    [`camera`], [CameraX preview and the 1280 × 720 frames for the models],
    [`model`], [Preprocessing of the camera frame, the frame history of sequence models,
      and the model files on the phone],
    [`inference`], [The LiteRT engines of the driving model and of the floor model],
    [`adas`], [Obstacle detection, braking, lane departure warning and the floor mask],
    [`session`], [The inference thread, which decides who drives, and the state of the
      screen],
    [`ui`], [The Compose screen and the gamepad overlay],
  )
  },
  caption: [Packages of OpenBot Pilot.],
) <tab:pilot-packages>

The serial link opens the first USB serial device, which is the T-Display-S3, and speaks
the protocol of @sec:fw-protocol unchanged: steering and throttle commands, indicator
messages, and a heartbeat every 250 ms that the firmware expects within 750 ms. The
firmware therefore needed no change for the new application.

=== Inference Backends
The driving model runs on LiteRT's `CompiledModel` on exactly one accelerator, selected on
the screen: the CPU, the GPU, or the NPU through the MediaTek NPU runtime. The GPU and the
NPU get no CPU fallback. If the model loads, it runs on the selected accelerator entirely;
if any of its operators cannot run there, loading fails with an error. This
makes a measured inference time belong to one accelerator only. The input and output
buffers are created once and reused for every frame, and each model is run once after
loading, so that the compilation of GPU shaders or of the NPU program does not fall into
the first driven frame.

=== Same Input as the Original Application
The model input is made exactly as in the original application (@sec:app-pipeline): the
1280 × 720 camera frame, with the top 240 rows dropped, is scaled by 0.2 with
nearest-neighbour sampling to 256 × 96 pixels, and the RGB values are divided by 255. One
difference is unavoidable. The original application converts the camera's YUV frames to
RGB with RenderScript, while OpenBot Pilot leaves this conversion to CameraX. Both use the
BT.601 formula, but their rounding can differ by about one level. For frame-stack models,
every camera frame enters a time-stamped history, and the input stack is built from the
frames nearest to the required ages, as in the original application (@sec:app-seq). The
offsets are read from the `_seq` tag in the model's file name, for example `_seq0-3-6` for
frames 0, 3 and 6 recording frames back, that is, 0, 100 and 200 ms. A unit test checks the
order of the stacked frames and the parsing of the offsets.

=== Driving
The rules of the Autopilot Session screen are kept. The indicator selects the model, with
reverse selecting the backward model, and every change of direction stops the car for
500 ms. The throttle is clamped to positive values forward and negative values backward.
Moving the steering stick takes over from the model until the stick has been centred for
300 ms. The throttle comes from the model, from a fixed value (130 by default, changed in
steps of 10 with the gamepad) or from the gamepad. The model runs on every frame it keeps up
with, whether the autopilot is on or not, so that its prediction and its inference time
can be watched on the screen before the car is allowed to move.

// TODO(user): screenshot of the OpenBot Pilot screen (e.g. with the backend selection and
// the inference time), and a photo or frame of the car driving with it.

== Floor and Lane-Tape Segmentation <sec:unet>
Both driver-assistance functions need to know, for every camera frame, where the floor in
front of the car is free and where the lane tape lies. A segmentation network gives this
as a mask with one class per pixel: floor, lane tape, or other. OpenBot-Fleet uses the
same kind of network, a U-Net, to segment the floor for its navigation policy, and trains
it without human labels @muller2024fleet. This section follows that approach.

=== Automatic Labels
OpenBot-Fleet generates an initial floor mask by applying a gradient threshold to a depth
image estimated from the camera image with MiDaS, and refines the mask with GrabCut
@muller2024fleet. The labels in this work are generated in the same way, with three
differences: the depth is estimated with Depth Anything V2 @yang2024depthv2, the
gradient threshold is set relative to the value that a flat floor gives at each row, and
the lane tape is added as a third class. The labels are generated in the following steps
(@fig:floor-label-steps):

+ *Depth.* Depth Anything V2 @yang2024depthv2, a monocular depth estimation model offered
  in sizes from 25 million to 1.3 billion parameters, estimates the relative inverse depth
  of the frame, scaled to 640 pixels wide. Its Large variant is used, run on the GPU of the
  training computer, since the labels are generated offline.
+ *Rough floor.* On a flat floor, the inverse depth grows evenly from the horizon
  downwards, so the ratio of its vertical gradient to its value at a row depends only on
  how far the row lies below the horizon. On anything standing upright, the gradient is
  close to zero. A pixel is marked as floor when this ratio exceeds half of the value that
  a flat floor gives at its row. The horizon was measured on the recordings, at 70 of 360
  rows from the top of the frame.
+ *GrabCut.* GrabCut, as in OpenBot-Fleet, snaps the border of the rough floor mask to the
  image. It may move the border by at most 6 pixels to either side.
+ *Lane tape.* Pixels of the floor whose colour lies in a blue range of the HSV colour
  space, measured on the tape, form the tape class. Only pixels on the floor are
  considered, so that blue objects standing on the floor and the tape roll do not count as
  lane tape.
+ *Crop.* The mask and the frame are cropped and scaled like the input of the driving
  models: the top third of the frame is dropped and the rest is scaled to 256 × 96 pixels.

#figure(
  image("../figures/floor_label_steps.png", width: 100%),
  caption: [Automatic floor label of one frame: (top left) camera frame, (top right)
    inverse depth from Depth Anything V2, (bottom left) ratio of the depth gradient to the
    value of a flat floor, (bottom right) floor mask after GrabCut in green, with its
    border in red. The white line marks the top of the crop used by the models.],
) <fig:floor-label-steps>

The labels come from two sources. The first is a set of recordings made for this purpose,
driving towards obstacles placed on the floor: 3,873 frames from 48 recordings. The second
is every 20th frame of the driving recordings of @ch:learning, 5,095 frames from 1,094
recordings, which adds the track under its different lighting conditions. These recordings
store only the phone's crop, so the horizon is moved accordingly before labelling. Every
50th labelled frame is also saved as a colour overlay, so that the labels can be inspected.

// TODO(user): confirm the frame counts above for the final model.

=== Network
The network is a small U-Net with the layers of @tab:unet-layers. Its encoder has three
stages with 16, 32 and 64 filters, each of two $3 times 3$ convolutions with batch
normalisation and ReLU, followed by a $2 times 2$ max-pooling layer; the bottleneck has 128
filters. The decoder mirrors the encoder: each stage upsamples by 2, concatenates the
feature map of the encoder stage of the same size, and applies two convolutions. A
$1 times 1$ convolution with a softmax gives the probabilities of the three classes for each
pixel. The input is the same 256 × 96 crop, divided by 255, as for the driving models, so
that the phone can feed the same image to both networks. The network has 489,443
parameters.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, left, right),
    table.header([*Layer*], [*Output shape*], [*Parameters*]),
    [Image input], [$96 times 256 times 3$], [--],
    [Encoder stage, 16 filters, max pool], [$48 times 128 times 16$], [2,864],
    [Encoder stage, 32 filters, max pool], [$24 times 64 times 32$], [14,080],
    [Encoder stage, 64 filters, max pool], [$12 times 32 times 64$], [55,808],
    [Bottleneck, 128 filters], [$12 times 32 times 128$], [222,208],
    [Upsample, concatenate, 64 filters], [$24 times 64 times 64$], [147,968],
    [Upsample, concatenate, 32 filters], [$48 times 128 times 32$], [37,120],
    [Upsample, concatenate, 16 filters], [$96 times 256 times 16$], [9,344],
    [Conv $1 times 1$, 3 classes, softmax], [$96 times 256 times 3$], [51],
  ),
  caption: [Layers of the floor and lane-tape U-Net. Every stage consists of two
    $3 times 3$ convolutions, each followed by batch normalisation and ReLU; the batch
    normalisation parameters are included in the totals.],
) <tab:unet-layers>

=== Training
The network is trained with the following settings:
- *Loss.* Sparse categorical cross-entropy per pixel, with class weights of 1 for floor
  and other and 5 for the lane tape, which covers only about 3 % of the pixels.
- *Optimiser.* Adam @kingma2015adam with a learning rate of $10^(-3)$, reduced when the
  validation loss has not improved for 5 epochs, in batches of 32 frames for at most 60
  epochs.
- *Early stopping and checkpoint.* Training stops after 15 epochs without a better
  validation loss, and the checkpoint with the lowest validation loss is kept and
  converted to TensorFlow Lite.
- *Validation set.* Every fifth recording of each label source is held out whole. As for
  the driving models (@sec:train-test-split), consecutive frames are near copies, so the
  split is made per recording.
- *Augmentation.* Horizontal flips with a probability of 0.5, and random changes of
  brightness (up to $plus.minus 0.25$), contrast and saturation (factor 0.7 to 1.3) and hue
  (up to $plus.minus 0.03$). The hue change is kept small so that the tape stays blue.

After training, the intersection over union of each class and the error of the stop line,
the row where the free floor ends, are computed on the validation set, and a preview of
validation frames with their labels and predictions is saved (@fig:unet-preview).

// TODO(user): replace with the preview of the final U-Net once Chapter 4 is finished, and
// add a screenshot of the OpenBot Pilot app with the obstacle stop or the lane departure
// warning on screen.
#figure(
  image("../figures/unet_preview_rows.png", width: 100%),
  caption: [Floor and lane-tape segmentation on validation frames: camera image (left),
    automatically generated label (middle) and prediction of the U-Net (right). Floor is
    green, lane tape blue and everything else red.],
) <fig:unet-preview>


== Obstacle Detection and Lane Departure Warning on the Phone <sec:adas>
OpenBot Pilot runs the U-Net on every frame that the driving model processes, before the
driving model, with the same backends (@sec:pilot). Both functions below were first written
and tuned in Python on recorded frames, and then ported to Kotlin. Their constants are
given in @tab:adas-constants. Distances are counted in rows of the 96-row mask rather than
in centimetres, because the camera has not yet been calibrated.

=== Obstacle Detection
The obstacle detection looks at a corridor in front of the car, the middle 40 % of the columns of
the mask. In each of these columns, it counts the rows of drivable area, floor or lane tape,
from the bottom edge upwards, until something else blocks at least 6 rows in a row; a
shorter run is treated as a flat speck on the floor rather than as an obstacle standing up.
The free rows of the corridor are the 10th percentile over its columns, so that a few noisy
columns cannot decide. When fewer than 30 rows are free for 100 ms, the car stops, and when
more are free for 400 ms, it may drive on.

The function has three modes. In the _off_ mode it does nothing. In the _warn_ mode it
shows "OBSTACLE AHEAD" on the screen. In the _brake_ mode it shows "OBSTACLE STOP" and sets
every forward throttle that is sent to zero, whether it comes from the model, from a
takeover or from manual driving. The steering is not changed, and reversing away from the
obstacle remains possible.

The ESC runs in its F/R mode (@sec:mods), which has no brake: a throttle of zero only lets
the motor coast. When a stop starts while the car is driving forward, a short reverse pulse
is therefore sent first, which brakes the car. At full throttle the pulse lasts 400 ms by
default, and it is scaled by the throttle the car was driving at. It ends early if the
stop is released.

=== Lane Departure Warning
The lane departure warning uses the same mask. When at least 30 tape pixels lie in the
bottom 16 rows of the middle quarter of the columns, a lane line is right in front of the
car, and a warning is shown for the side with more tape. The warning is held for 0.5 s,
and it is suppressed while any indicator is on, since the car then crosses the line on
purpose, at a branch or while reversing. It only warns and does not steer.

#figure(
  {
  set par(justify: false)
  table(
    columns: (auto, auto, 1fr),
    align: (left, right, left),
    table.header([*Constant*], [*Value*], [*Meaning*]),
    [`CORRIDOR`], [0.4], [Middle share of the columns watched by the obstacle detection],
    [`MIN_ROWS`], [6], [Rows a non-floor run must block to count as an obstacle],
    [`PERCENTILE`], [10], [Percentile over the corridor's columns],
    [`STOP_ROWS`], [30], [Stop when fewer free rows than this (of 96)],
    [`CONFIRM_MS`], [100 ms], [Time below `STOP_ROWS` before stopping],
    [`RELEASE_MS`], [400 ms], [Time above `STOP_ROWS` before driving on],
    [`DEFAULT_PULSE_MS_AT_FULL`], [400 ms], [Reverse pulse at full forward throttle],
    [`ZONE_ROWS`], [16], [Bottom rows watched by the lane departure warning],
    [`ZONE_WIDTH`], [0.25], [Middle share of the columns watched by it],
    [`MIN_TAPE_PX`], [30], [Tape pixels in the zone that trigger a warning],
    [`HOLD_MS`], [500 ms], [Minimum duration of a warning],
  )
  },
  caption: [Constants of the obstacle detection and the lane departure warning.],
) <tab:adas-constants>

=== Checking the Port against the Python Reference
The rules were tuned in Python (`stop_check.py`, `lane_check.py`) and then ported to
Kotlin, where a small difference, for example in how a percentile is interpolated, would
silently change when the car stops. The Python scripts count frames, 3 frames to stop and 9
to drive on, while the phone counts time; at the 18 frames per second of the recordings,
100 and 400 ms give the same frames. To keep the two in step, a script exports real labels
of the recordings together with the free rows, the stop decisions and the warnings computed
by the Python code as test fixtures, and the unit tests of the application check that the
Kotlin code gives the same results. The tests cover the obstacle detection, the braking with the
reverse pulse and the lane departure warning. Changing a constant on one side makes the
tests fail until both sides match again and the fixtures are rebuilt.

== Results <sec:ext-results>
// TODO(user): the measurements of this chapter have not been made yet. Planned:
//   - inference time of the driving models and of the U-Net on CPU, GPU and NPU with
//     OpenBot Pilot, compared with the TensorFlow Lite 2.4.0 times of @sec:deployment;
//   - closed-loop check that a model driven by OpenBot Pilot drives as on the original app;
//   - validation IoU per class and stop-line error of the final U-Net (train_unet.py);
//   - stop_check.py on the validation recordings: missed and false stops;
//   - obstacle-stop trials on the car (obstacle placed in front, stop or collision,
//     distance at the stop) and lane-departure trials.
_TODO: results of this chapter (inference time per backend, segmentation accuracy,
obstacle-stop and lane-departure tests on the car) are still to be measured._

== Practical Issues <sec:ext-issues>
Several issues are already known from the development of these functions. The corridor of
the obstacle detection is a fixed band of columns straight ahead and does not bend with the
steering, so in a turn it looks at the wall at the side of the track rather than at the
path the car will take. Distances are counted in mask rows, not in centimetres, so the
stop threshold is a number of rows chosen on recordings rather than a braking distance;
calibrating the camera would allow the threshold to be set from the car's speed. The
labels themselves are generated by a depth model and GrabCut and are not checked frame by
frame, so where they are wrong, the network learns their errors as well.

// TODO(user): add how often the fixed corridor stops the car on normal laps (corners),
// and results on the held-out set of unseen obstacles (labels_test) once measured.

== Chapter Summary <sec:ext-summary>
This chapter extended the platform of @ch:platform in two directions without changing the
car, the firmware or the serial protocol. OpenBot Pilot, a new Kotlin application, drives
the car with the same forward and backward models as the original application on LiteRT
2.4.1, on exactly one of the phone's CPU, GPU or NPU, with the same preprocessing and the
same driving rules. A U-Net with 489,443 parameters segments every camera frame into floor,
lane tape and other. Its labels are generated automatically, following OpenBot-Fleet, from
the depth estimated by Depth Anything V2, refined with GrabCut, and from the colour of the
tape, for 8,968 frames from recordings with obstacles and from the driving data. On the
phone, the mask drives an obstacle detection, which stops the car when fewer than 30 of the
96 rows in front of it are free and brakes with a short reverse pulse, and a lane departure
warning, which warns when tape lies right in front of the car. Both work from the phone's
single camera alone, without any other sensor. Unit tests check both rules against their
Python reference on real labels.

// TODO(user): add the measured results (inference time per backend, IoU, stop tests) here.
