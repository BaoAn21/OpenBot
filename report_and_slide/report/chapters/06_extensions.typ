#import "../template.typ": ai-added, ai-inline, docx-note
#import "../figures/adas_flow.typ": adas-flow
#import "../figures/architectures.typ": unet-arch

= Extensions: Obstacle Detection and Lane Departure Warning <ch:extensions>

== Introduction <sec:ext-intro>
The driving models of @ch:learning only imitate the person who recorded the data. Nothing
stops the car when an obstacle appears in front of it, and nothing warns when it is about
to leave its lane. This chapter adds these two driver-assistance functions to the platform:
an obstacle detection, which warns or brakes when the floor in front of the car is blocked,
and a lane departure warning, which warns when the car is about to cross the lane tape.
Both work from the phone's single camera, without any other sensor, and the car, the
firmware and the serial protocol stay unchanged.

Both functions are built on one network. A small U-Net segments every camera frame into
floor, lane tape and everything else (@sec:unet). Its training labels are generated
automatically from the recordings, following the self-supervised floor labels of
OpenBot-Fleet @muller2024fleet, so that no frame had to be labelled by hand. On the phone,
two simple rules turn the mask into the obstacle detection and the lane departure warning
(@sec:adas). The complete flow, from the recordings to the warning on the phone, is shown in
@fig:adas-flow.

#figure(
  adas-flow,
  caption: [Flow of the obstacle detection and the lane departure warning.],
) <fig:adas-flow>

@sec:ext-data describes the recordings, @sec:ext-labels the automatic labels, @sec:unet the
network and its training, and @sec:adas the deployment on the phone with the two rules.
@sec:ext-results presents the results, @sec:ext-issues the practical issues, and
@sec:ext-summary summarises the chapter.

== Data Collection <sec:ext-data>
The labels come from two sources. The first is a set of recordings made for this purpose:
the car was driven towards obstacles placed on the floor of the track, so that the camera
sees obstacles at different distances in front of the car. These 47 recordings were made
with the Data Collection screen of the original application (@sec:app-features), which
stores every camera frame as a full 1280 × 720 image, and 3,873 of their frames were
labelled.

The second source is the driving data of @ch:learning. Every 20th frame of its recordings
was labelled, 5,095 frames from 1,093 recordings, which adds the whole track under its
different lighting conditions. These recordings store only the phone's 256 × 96 crop
(@sec:app-pipeline), so they are labelled from the crop.

In total, 8,968 frames were labelled. As for the driving models (@sec:train-test-split),
consecutive frames of a recording are near copies, so the validation set is made of whole
recordings: every fifth recording of each source, in time order, is held out. This gives
6,239 training frames and 2,729 validation frames.

// TODO(user): photo of the track with obstacles placed on the floor (or a frame of an
// obstacle recording).

== Automatic Labels <sec:ext-labels>
OpenBot-Fleet generates an initial floor mask by applying a gradient threshold to a depth
image estimated from the camera image with MiDaS, and refines the mask with GrabCut
@muller2024fleet. The labels in this work are generated in the same way, with three
differences: the depth is estimated with Depth Anything V2 @yang2024depthv2, the
gradient threshold is set relative to the value that a flat floor gives at each row, and
the lane tape is added as a third class. The labels are generated in the following steps
(@fig:floor-label-steps; the code is listed in @lst:labels):

+ *Depth.* Depth Anything V2 @yang2024depthv2, a monocular depth estimation model offered
  in sizes from 25 million to 1.3 billion parameters, estimates the relative inverse depth
  of the frame, scaled to 640 pixels wide. Its Large variant is used, run on the GPU of the
  training computer, since the labels are generated offline.
+ *Rough floor.* On a flat floor, the inverse depth grows evenly from the horizon
  downwards, so the ratio of its vertical gradient to its value at a row depends only on
  how far the row lies below the horizon. On anything standing upright, the gradient is
  close to zero. A pixel is marked as floor when this ratio exceeds half of the value that
  a flat floor gives at its row. The horizon was measured on the recordings, at 70 of 360
  rows from the top of the frame; for the recordings that store only the crop, it is moved
  accordingly.
+ *GrabCut.* GrabCut, as in OpenBot-Fleet, snaps the border of the rough floor mask to the
  image. It may move the border by at most 6 pixels to either side.
+ *Lane tape.* Pixels of the floor whose colour lies in a blue range of the HSV colour
  space, measured on the tape, form the tape class. Only pixels on the floor are
  considered, so that blue objects standing on the floor and the tape roll do not count as
  lane tape.
+ *Crop.* The mask and the frame are cropped and scaled like the input of the driving
  models: the top third of the frame is dropped and the rest is scaled to 256 × 96 pixels.
  Each pixel of the mask holds one of the three classes: other, floor or lane tape, drawn
  in red, green and blue in the figures of this chapter.

#figure(
  grid(
    columns: 2,
    gutter: 4pt,
    ..("frame", "depth", "ratio", "mask").map(n => image("../figures/floor_label_steps_" + n + ".png")),
  ),
  caption: [Automatic floor label: camera frame, inverse depth, gradient ratio and floor
    mask after GrabCut.],
) <fig:floor-label-steps>

The labels are not checked frame by frame. Instead, every 50th labelled frame is also saved
as a colour overlay of the frame and its mask, so that the labels can be inspected for
systematic errors (@fig:label-examples).

#figure(
  grid(
    columns: 4,
    gutter: 4pt,
    image("../figures/label_check_4970.png"),
    image("../figures/label_check_8005.png"),
    image("../figures/label_check_12020.png"),
    image("../figures/label_check_2275.png"),
  ),
  caption: [Automatic labels: crop (top) and label (bottom).],
) <fig:label-examples>

== Segmentation Network <sec:unet>

=== Architecture
OpenBot-Fleet uses a U-Net to segment the floor for its navigation policy
@muller2024fleet, and the same kind of network is used here. The network is a small U-Net
@ronneberger2015unet shown in @fig:unet-arch, with the layers of @tab:unet-layers. Its encoder has three stages with 16, 32 and 64
filters, each of two $3 times 3$ convolutions with batch normalisation and ReLU, followed by
a $2 times 2$ max-pooling layer; the bottleneck has 128 filters. The decoder mirrors the
encoder: each stage upsamples by 2, concatenates the feature map of the encoder stage of the
same size, and applies two convolutions. A $1 times 1$ convolution with a softmax gives the
probabilities of the three classes for each pixel. The input is the same 256 × 96 crop,
divided by 255, as for the driving models, so that the phone can feed the same image to
both networks. The network has 489,443 parameters. Its definition and training are listed in
@lst:unet.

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
  caption: [Layers of the U-Net.],
) <tab:unet-layers>

#figure(
  unet-arch,
  caption: [Architecture of the U-Net. Dashed arrows are skip connections.],
) <fig:unet-arch>

=== Training
The network is trained on the training frames of @sec:ext-data with the following settings:
- *Loss.* Sparse categorical cross-entropy per pixel, with class weights of 1 for floor
  and other and 5 for the lane tape, which covers only about 2 % of the labelled pixels.
- *Optimiser.* Adam @kingma2015adam with a learning rate of $10^(-3)$, reduced when the
  validation loss has not improved for 5 epochs, in batches of 32 frames for at most 60
  epochs.
- *Early stopping and checkpoint.* Training stops after 15 epochs without a better
  validation loss, and the checkpoint with the lowest validation loss is kept.
- *Augmentation.* Horizontal flips with a probability of 0.5, and random changes of
  brightness (up to $plus.minus 0.25$), contrast and saturation (factor 0.7 to 1.3) and hue
  (up to $plus.minus 0.03$). The hue change is kept small so that the tape stays blue.

Training stopped after 32 epochs (@fig:unet-curves). The kept checkpoint is from epoch 17,
with a validation loss of 0.129 and a weighted pixel accuracy of 95.6 % on the validation
frames. After this epoch, the training loss kept falling while the validation loss did not
improve further. It is
converted to TensorFlow Lite without quantisation, so its weights stay 32-bit
floating-point numbers, and the model file is 1.96 MB.

#figure(
  block(width: 85%, grid(
    columns: 2,
    gutter: 8pt,
    image("../figures/unet_loss.png"),
    image("../figures/unet_accuracy.png"),
  )),
  caption: [Training curves of the U-Net.],
) <fig:unet-curves>

// Rows 1, 4, 7 and 11 of policy/pushpush/models/unet_fwdbwd/val_preview.png (final model),
// split into figures/unet_val_<row>_{img,label,pred}.png.
#figure(
  {
  set text(size: 8pt)
  grid(
    columns: 3,
    column-gutter: 8pt,
    row-gutter: 4pt,
    [*Camera image*], [*Automatic label*], [*Prediction*],
    ..range(1, 5).map(r => ("img", "label", "pred").map(k =>
      image("../figures/unet_val_" + str(r) + "_" + k + ".png"))).flatten(),
  )
  },
  caption: [U-Net predictions on validation frames.],
) <fig:unet-preview>

The U-Net was also run on an obstacle recording that is not part of the labels, in which the
car approaches a box standing on the floor (@fig:unet-unseen).

#figure(
  placement: auto,
  {
  set text(size: 8pt)
  block(width: 64%, grid(
    columns: 2,
    column-gutter: 8pt,
    row-gutter: 4pt,
    [*Camera image*], [*Prediction*],
    ..(1226, 1236, 1240, 1244).map(n => ("img", "pred").map(k =>
      image("../figures/unet_unseen_" + str(n) + "_" + k + ".png"))).flatten(),
  ))
  },
  caption: [U-Net predictions on a recording not used for training.],
) <fig:unet-unseen>

=== Segmentation Accuracy <sec:unet-accuracy>
The predictions of the kept checkpoint are compared with the automatically generated labels
of the validation frames and of 31 labelled frames of the recording of @fig:unet-unseen,
which is not used for training (@tab:unet-iou). Two measures are used. The intersection over
union (IoU) of a class is the number of pixels that both the prediction and the label assign
to the class, divided by the number of pixels that either of them assigns to it. The stop
line error measures what matters for the obstacle detection: in every column of the mask, the
row at which the drivable area, seen from the bottom edge, ends is found in the prediction
and in the label, and the difference in rows is averaged over all columns and frames.

#figure(
  {
  set par(justify: false)
  table(
    columns: (1fr, auto, auto, auto, auto, auto, auto),
    align: (left, right, right, right, right, right, right),
    table.header(
      table.cell(rowspan: 2, align: bottom)[*Data*], table.cell(rowspan: 2, align: bottom)[*Frames*],
      table.cell(colspan: 4, align: center)[*IoU*], table.cell(rowspan: 2, align: bottom)[*Stop line\ error*],
      [*Other*], [*Floor*], [*Tape*], [*Mean*],
    ),
    [Validation, obstacle recordings], [1,699], [0.860], [0.920], [0.747], [0.843],
      [4.8 (26)],
    [Validation, driving data], [1,030], [0.910], [0.968], [0.720], [0.866], [2.3 (9)],
    [Validation, all], [2,729], [0.874], [0.940], [0.741], [0.852], [3.9 (18)],
    [Recording not used for training], [31], [0.920], [0.961], [0.472], [0.784], [3.8 (9)],
  )
  },
  caption: [Segmentation accuracy of the U-Net against the automatic labels. Stop line
    error in rows of 96: mean (95th percentile).],
) <tab:unet-iou>

The floor is segmented best, with an IoU of 0.940 on the validation frames, and the lane tape
worst, with 0.741, since its thin lines cover only about 2 % of the pixels and an error of
one pixel at their border already counts. On the recording not used for training, floor and
other stay at the level of the validation frames, but the IoU of the tape falls to 0.472;
in this recording, reflections of a window on the shiny floor are partly predicted as tape.
The stop line lies within one row of the label in half of the columns. Its error is larger on
the obstacle recordings, where the border of an obstacle is harder to place than the border
of the track, with 5 % of the columns off by 26 rows or more. All of these numbers measure
the agreement with the automatic labels, not with a hand-labelled ground truth, so errors of
the labels themselves are not included.

== Deployment on the Phone <sec:adas>
The U-Net and the two rules run in OpenBot Pilot, an Android application written in Kotlin
for this chapter. It reads the camera with CameraX, crops and scales every frame exactly as
the original application does (@sec:app-pipeline), runs the U-Net with LiteRT 2.4.1 on the
phone's CPU (four threads), GPU or NPU, selected on the screen, and talks to the car over the same USB serial protocol
(@sec:fw-protocol), so that the firmware needed no change. For every processed frame, the
U-Net gives a mask of 256 × 96 pixels, each holding the class with the highest probability.
The two rules below decide from this mask; their constants are given in
@tab:adas-constants. Distances are counted in rows of the 96-row mask rather than in
centimetres, because the camera has not been calibrated.

=== Obstacle Detection
The obstacle detection looks at a corridor in front of the car, the middle 40 % of the
columns of the mask. In each of these columns, it counts the rows of drivable area, floor
or lane tape, from the bottom edge upwards, until something else blocks at least 6 rows in
a row; a shorter run is treated as a flat speck on the floor rather than as an obstacle
standing up. The free rows of the corridor are the 10th percentile over its columns, so that
a few noisy columns cannot decide. When fewer than 30 rows are free for 100 ms, the car
stops, and when more are free for 400 ms, it may drive on.

The function has three modes, selected on the screen. In the _off_ mode it does nothing. In
the _warn_ mode it shows "OBSTACLE AHEAD" on the screen. In the _brake_ mode it shows
"OBSTACLE STOP" and sets every forward throttle that is sent to the car to zero, whether it
comes from a driving model or from the gamepad. The steering is not changed, and reversing
away from the obstacle remains possible, since the camera only sees what lies ahead.

The ESC runs in its F/R mode (@sec:mods), which has no brake: a throttle of zero only lets
the motor coast. When a stop starts while the car is driving forward, a short reverse pulse
is therefore sent first, which brakes the car. At full throttle the pulse lasts 400 ms by
default, and it is scaled by the throttle the car was driving at, since a faster car needs
a longer pulse. It ends early if the stop is released, so that a false stop does not back
the car up for long.

=== Lane Departure Warning
The lane departure warning uses the same mask. When at least 30 tape pixels lie in the
bottom 16 rows of the middle quarter of the columns, a lane line is right in front of the
car, and a warning, "◀ LANE" or "LANE ▶", is shown for the side with more tape. The warning
is held for 0.5 s, and it is suppressed while any indicator is on, since the car then
crosses the line on purpose, at a branch or while reversing. It only warns and does not
steer.

Both warnings are shown over the camera image, together with a small preview of the mask in
the lower left corner, in which the corridor of the obstacle detection, its stop line and the
zone of the lane departure warning are drawn (@fig:app-warnings).

#figure(
  grid(
    columns: 2,
    column-gutter: 8pt,
    row-gutter: 4pt,
    image("../figures/app_lane_warning_crop.jpg"),
    image("../figures/app_lane_and_object_warning_crop.jpg"),
    [(a) Lane departure warning], [(b) Obstacle and lane departure warning],
  ),
  caption: [Warnings on the phone.],
) <fig:app-warnings>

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

== Results <sec:ext-results>
The segmentation accuracy of the U-Net against the automatic labels is given in
@sec:unet-accuracy. This section gives its inference time on the phone and the results of
both functions on the car.

=== Inference Time on the Phone
The inference time of the U-Net was measured with the logging function of the application,
which records the time of every U-Net call together with the backend it ran on. Only the
U-Net was loaded, no driving model, and the phone was switched from the CPU to the GPU and
then to the NPU within one run, for between 25 and 59 s each. The first 2 s after each
switch, in which the model is loaded again, are left out. The phone did not overheat: its
thermal status stayed at zero, and the battery temperature rose from 39.9 to 41.5 °C.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto, auto),
    align: (left, right, right, right, right, right),
    table.header([*Backend*], [*Median*], [*90th perc.*], [*99th perc.*], [*Frames/s*],
      [*Skipped*]),
    [CPU, 4 threads], [35.1 ms], [42.7 ms], [60.2 ms], [17.8], [39 %],
    [GPU], [*14.1 ms*], [*17.3 ms*], [*20.8 ms*], [*27.9*], [*7 %*],
    [NPU], [19.2 ms], [23.7 ms], [29.3 ms], [23.5], [22 %],
  ),
  caption: [Inference time of the U-Net on the phone.],
) <tab:unet-speed>

The GPU is the fastest backend, about 2.5 times as fast as the CPU, and the only one with
which the U-Net keeps up with the camera: it processes 27.9 of the about 30 camera frames per
second. On the CPU, the U-Net needs 35.1 ms per frame and skips 39 % of the camera frames, and
the NPU lies between the two. The U-Net is also much slower than the driving models: counted
in the same way as in @sec:speed, it needs about 1,000 million multiply-accumulate operations
per frame, about 28 times as many as CIL-Mobile-Fast, because its convolutions run on the
full 256 × 96 image in its first and last stages.

=== Tests on the Car
Both functions were tested on the car, driven by hand (@tab:car-tests). The obstacle
detection ran in its _brake_ mode, and the car was driven towards an obstacle placed on the
track: a red laundry basket or a bag, which does not appear in any of the training
recordings. Both obstacles are large; smaller obstacles are discussed in @sec:ext-issues. It
was tested with the room light on and with the room light off, when only weak
light from another room lit the track (@fig:obstacle-car). For the lane departure warning, the
car was driven onto the lane tape with the indicator off.

#figure(
  {
  set par(justify: false)
  table(
    columns: (auto, 1fr, auto, auto),
    align: (left, left, right, right),
    table.header([*Function*], [*Condition*], [*Trials*], [*Successful*]),
    [Obstacle detection], [Room light on], [10], [10],
    [Obstacle detection], [Room light off], [10], [10],
    [Lane departure warning], [Indicator off], [10], [10],
  )
  },
  caption: [Tests on the car. A trial of the obstacle detection is successful when the car
    brakes for the obstacle, one of the lane departure warning when it warns for the correct
    side.],
) <tab:car-tests>

All 30 trials were successful. At a medium speed, the car stopped about 3 cm in front of the
obstacle; at a high speed, it still touched the obstacle slightly before it came to a stop.

#figure(
  {
  set text(size: 8pt)
  grid(
    columns: 2,
    column-gutter: 8pt,
    row-gutter: 4pt,
    image("../figures/light_segment_crop.jpg"),
    image("../figures/light_on_braking_crop.jpg"),
    [(a) Light on, approaching], [(b) Light on, obstacle stop],
    image("../figures/light_off_approaching_crop.jpg"),
    image("../figures/night_segment_obstacle_app_crop.jpg"),
    [(c) Light off, approaching], [(d) Light off, obstacle stop],
  )
  },
  caption: [Obstacle detection on the car.],
) <fig:obstacle-car>

== Practical Issues <sec:ext-issues>
Several issues were found during the development and the tests of these functions.

The obstacles of the car tests, a laundry basket and a bag, are both large. Small, low
obstacles, which in the image look little more than a line on the floor, are not detected
reliably. In @fig:ext-issues (a), a small white box lies in front of the car, but the U-Net
marks the floor around it as free, 80 of the 96 rows count as free, and the car would not
stop. A likely cause is the training data: the obstacle recordings contain mostly large
obstacles and only few small, low ones, so the network has seen too few examples of them. In
addition, the rule ignores a run of fewer than 6 non-floor rows by design, so that flat
specks on the floor do not stop the car, which also lets a very low object through.

The corridor of the obstacle detection is a fixed band of columns straight ahead and does not
bend with the steering. The stop is therefore sometimes more cautious than necessary. In
@fig:ext-issues (b), the car drives close to a sofa at the side of the track; the sofa fills
the corridor, no row is free, and the obstacle detection stops the car. By its rule, this
stop is correct, but the car could have steered gently to the right and driven on normally.
For the same reason, the corridor looks at the wall at the side of the track rather than at
the path of the car in a turn.

#figure(
  {
  set text(size: 8pt)
  grid(
    columns: 2,
    column-gutter: 8pt,
    row-gutter: 4pt,
    image("../figures/miss_detect_object_crop.jpg"),
    image("../figures/false_warning_crop.jpg"),
    [(a) Small white box not detected], [(b) Stop where steering would suffice],
  )
  },
  caption: [Practical issues of the obstacle detection.],
) <fig:ext-issues>

Distances are counted in mask rows, not in centimetres, so the stop threshold is a number of
rows chosen on recordings rather than a braking distance. The same threshold is used at every
speed, so at a high speed the car still touched the obstacle in the car tests; calibrating
the camera would allow the threshold to be set from the car's speed. Finally, the labels are
generated by a depth model and GrabCut and are not checked frame by frame, so where they are
wrong, the network learns their errors as well.

== Chapter Summary <sec:ext-summary>
This chapter added an obstacle detection and a lane departure warning to the platform,
both working from the phone's single camera alone, without changing the car, the firmware
or the serial protocol. A U-Net with 489,443 parameters segments every camera frame into
floor, lane tape and other. Its labels are generated automatically, following
OpenBot-Fleet, from the depth estimated by Depth Anything V2, refined with GrabCut, and from
the colour of the tape, for 8,968 frames from recordings with obstacles and from the driving
data. On the phone, the mask drives an obstacle detection, which warns or stops the car when
fewer than 30 of the 96 rows in front of it are free and brakes with a short reverse pulse,
and a lane departure warning, which warns when tape lies right in front of the car. Against
the automatic labels, the U-Net reaches a mean IoU of 0.852 on the validation frames. On the
phone, it needs 14.1 ms per frame on the GPU, 19.2 ms on the NPU and 35.1 ms on the CPU. On
the car, the obstacle detection braked for the obstacle in all 20 trials, with the room light
on and off, and stopped about 3 cm in front of it at a medium speed, and the lane departure
warning warned for the correct side in all ten trials.
