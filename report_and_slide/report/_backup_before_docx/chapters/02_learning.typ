#import "../figures/architectures.typ": cil-arch, rnn-arch

= Learning to Drive from Camera Images <ch:learning>

== Introduction <sec:learning-intro>
This chapter addresses the central question of the thesis: whether a car that sees its
environment only through the camera of a smartphone can learn to drive around a track from
human demonstrations. The approach is end-to-end imitation learning (@sec:e2e). A person
drives the car on the track while the camera frames and the controls are recorded, and a
neural network is trained to predict the person's steering and throttle from the camera
image and a high-level command. The trained network then drives the car from the phone
(@ch:platform).

Three questions shape the chapter. The first is which data the network needs: recordings
of clean driving show only the ideal path, whereas the network's own small errors lead it
into states that the person never visited @ross2011dagger. The second is which model drives
best: the models provided by OpenBot see a single frame, which shows where the car is
relative to the track but not how it is moving, while a recurrent model sees a short
sequence of frames. The third is how a model should be judged: OpenBot reports that offline
metrics are only weakly related to the driving performance @muller2021openbot, so the
models are also tested on the track.

The contributions of this chapter are a camera-only dataset for forward and reverse
driving, recorded with steering noise, recovery and takeover data under different lighting
(@sec:data-collection); conditional driving policies for a car with Ackermann steering,
including a recurrent model adapted from DonkeyCar with a command input, all trained with
OpenBot's turn-weighted loss written for the steering and the throttle (@sec:models,
@sec:loss); and a closed-loop evaluation of three models in 160 trials on the track
(@sec:res-closed).

@sec:driving-task describes the track and the manoeuvres the car has to learn.
@sec:data-collection describes how the driving data were recorded and @sec:data-processing
how they are turned into training samples. @sec:models presents the three driving models,
@sec:loss the loss function and @sec:training-setup the training procedure.
@sec:eval-method describes how the models are evaluated, @sec:res-offline and
@sec:res-closed present the offline and the closed-loop results, and
@sec:learning-discussion discusses them. @sec:learning-summary summarises the chapter.

== Track and driving task <sec:driving-task>
All data were recorded on an indoor track marked with blue tape (@fig:track). Recordings
were made at different times of day, in the morning, in the afternoon under dim daylight
and in the evening under room lighting, so that the dataset covers a range of lighting
conditions.

#figure(
  grid(
    columns: 4,
    gutter: 6pt,
    image("../figures/track_01.jpg"),
    image("../figures/track_03.jpg"),
    image("../figures/track_04.jpg"),
    image("../figures/track_06.jpg"),
  ),
  caption: [Sections of the indoor track used for data collection and evaluation.],
) <fig:track>

The track consists of a corridor between a wall and a central block, and two side branches
that leave the corridor on the side of the block, one at each end of the block
(@fig:track-paths). In the following, the upper branch of @fig:track-paths is called
branch A and the lower branch is called branch B. The car is trained to perform the
following manoeuvres:
- *Corridor following.* Driving forward along the corridor, in either direction, past the
  branch at the end of the corridor.
- *Right turn.* Driving forward up the corridor and turning right into branch A.
- *Left turn.* Driving forward down the corridor and turning left into branch B.
- *Reversing.* Driving backward out of branch A or branch B into the corridor.

The manoeuvre at a junction is selected by the high-level command given to the model: 0 to
continue straight, −1 to turn left, 1 to turn right, and 2 while reversing. Forward and
backward driving are handled by two separate models.

#figure(
  placement: auto,
  grid(
    columns: (32%, 32%),
    gutter: 16pt,
    image("../figures/forward_diagram.png"),
    image("../figures/backward_diagram.png"),
    [(a) Forward path], [(b) Backward path],
  ),
  caption: [Paths driven on the track. Branch A is the upper side branch, entered with a
    right turn when driving up the corridor; branch B is the lower one, entered with a left
    turn when driving down the corridor.],
) <fig:track-paths>


== Collecting demonstrations on the track <sec:data-collection>
All training data were recorded with the Data Collection screen of the Android application
(@sec:app-features) while the car was driven manually with a Bluetooth gamepad. The
gamepad's _x_ button starts and stops the data logger, and the indicator buttons set the
high-level command as on a car's turn-signal stalk: the square button selects the left
turn, the circle button selects the right turn, the triangle button selects reverse, and
pressing the active button again returns to straight driving. The logger stores the camera frames together with the steering and
throttle commands and the indicator state, and each recording is uploaded to the training
computer when logging stops. The data were collected in the four ways described below.

=== Normal driving
The basic recordings consist of laps of the track driven as cleanly as possible, covering
every manoeuvre of @fig:track-paths: following the corridor in both directions, turning
right into branch A and left into branch B, and reversing out of each branch. These recordings show the
model how the track should be driven, but on their own they contain almost no examples of
how to return to the correct path once the car has left it.

=== Driving with noise
Behavioural cloning suffers from a well-known mismatch between training and deployment
@pomerleau1989alvinn @ross2011dagger: the model is trained only on states visited by the
human driver, who stays close to the ideal path, whereas the model's own small errors
accumulate and lead it into states that never occur in the training data. To obtain
examples of corrections, part of the data was recorded with the noise function of the
Android application, which is switched on and off with the gamepad's _options_ button. While it is active, the application periodically
adds a disturbance to the steering command sent to the car: about once per second, a
disturbance lasting 1 to 2 s is started in a random direction, its magnitude grows
gradually to at most half of the full steering range and then decreases back to zero. The
disturbance is applied only to the command sent to the microcontroller and is not
recorded; the logger stores the driver's own command. The car is therefore pushed off its
path while the recorded label is the driver's correction, which is exactly the behaviour
the model should learn.

=== Recovery recordings
Noise produces only small deviations, while the car can end up much further from the
correct path when the model drives, for example close to a wall or at a large angle to the
corridor. Recovery recordings cover these cases: the car was placed by hand in an unusual
position, such as near a wall, off-centre, or turned towards the side of the track, and
the recording was started from that position while the driver steered the car back to the
centre of the corridor and continued normally. This step proved important for a good
dataset. Without such examples, the model has no way to learn what to do once it has
drifted towards a boundary, and a small error at the start of a turn can end in a
collision.

=== Lighting conditions
The track is indoors, but its appearance changes considerably over the day: in the morning
it is lit by daylight from the windows, in the afternoon the daylight is dimmer, and in the
evening the room lights produce a different colour and different shadows (@fig:lighting). The camera therefore sees the same track quite differently depending on the time of recording.
A model trained on recordings from only one of these conditions was observed to drive
poorly under another, so recordings were made at different times of day and the
evaluation compares models under the same lighting.

#figure(
  grid(
    columns: 1,
    gutter: 6pt,
    image("../figures/night_ride_1.png", width: 80%),
    [(a) Night, straight section],
    image("../figures/night_ride_2.png", width: 80%),
    [(b) Night, junction],
    image("../figures/morning_ride.png", width: 80%),
    [(c) Morning, straight section],
  ),
  caption: [Camera frames recorded at night (a, b) and in the morning (c).],
) <fig:lighting>

=== Takeover data <sec:takeover-data>
After a first model has been trained, further data can be collected where that model
actually fails. The car is driven by the model on the Autopilot Session screen
(@sec:app-session), and whenever it is about to leave the track, the person takes over
with the gamepad's steering stick and drives it back; the model resumes when the stick is
released. This follows the idea of DAgger @ross2011dagger: the new data come from the
states that the model itself visits, labelled with the person's corrections.

When logging is enabled on the Autopilot Session screen, the run is saved in the same
format as the data logger's recordings, with one additional file, `autopilotLog.txt`. It
contains one row per processed frame with the following fields (@fig:autopilot-log):
- *Frame number.* The number of the camera frame.
- *Driver.* Who drove the frame: the model, the person, or the pause after a change of
  direction.
- *Direction.* Forward or backward.
- *Model.* The name of the active model.
- *Prediction.* The steering and throttle predicted by the model.
- *Sent command.* The command that was actually sent to the car.
- *Inference time.* The time the model needed for the frame.



#figure(
  image("../figures/autopilot_takeover_data.png", width: 100%),
  caption: [The first rows of `autopilotLog.txt` from a run in which PilotNet drives forward
    in the Model throttle mode.],
) <fig:autopilot-log>

The run is uploaded to the training computer like any other recording.

Only the frames driven by the person are useful as training data. They are extracted from
the run by a script, which can also be started from the _Autopilot runs_ page of the web
application, where each takeover is shown in the playback of the run (@fig:web-takeover).

The result is a normal recording that enters the same processing
as all other data (@sec:data-processing).

=== Size of the dataset
The dataset used for training and evaluation consists of the recordings made after the
track was marked with boundary tape, 23 sessions in total (@tab:dataset-size). It contains
56,492 frames recorded at about 30 frames per second, which corresponds to 31.7 minutes of
driving: 20.1 minutes forward and 11.7 minutes backward. Of the training frames, 2,297 come
from takeover recordings. The dataset is comparable in size to the one of
@muller2021openbot, about 45,000 frames or 30 minutes of driving.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto),
    align: (left, right, right, right, right),
    table.header([*Data*], [*Recordings*], [*Training frames*], [*Test frames*],
      [*Duration*]),
    [Forward], [428], [29,762], [6,000], [20.1 min],
    [Backward], [221], [16,506], [4,224], [11.7 min],
    [Total], [646], [46,268], [10,224], [31.7 min],
  ),
  caption: [Size of the dataset.],
) <tab:dataset-size>

== From recordings to training samples <sec:data-processing>
During a recording, the phone stores every camera frame with its timestamp and logs the
steering and throttle commands and the indicator state separately, each with its own
timestamp. After recording, each frame is matched to the control command and indicator
state closest to it in time, which gives one labelled sample per frame
(@fig:labels-raw). Control values are stored in the device units of the serial protocol,
in the range $[-255, 255]$. 

#figure(
  image("../figures/dataset_processed.png", width: 85%),
  caption: [Excerpt of a processed label file: timestamp in nanoseconds, cropped camera
    frame, steering (_left_), throttle (_right_) and high-level command.],
) <fig:labels-raw>

=== Forward and backward data
Each recording is then split by the sign of the throttle and normalised in five steps:
+ *Forward data.* Contiguous runs with positive throttle form the forward data.
+ *Backward data.* All frames with negative throttle form the backward data, whose
  command is set to 2.
+ *Zero throttle.* Frames with zero throttle, which occur while the ESC switches between
  forward and reverse, are discarded.
+ *Gaps.* A forward run is also split wherever two consecutive frames are more than
  0.5 s apart.
+ *Normalisation.* Steering and throttle are divided by 255, which gives training targets
  in $[-1, 1]$ (@fig:labels-processed).

#figure(
  image("../figures/dataset_processed_with_images.png", width: 100%),
  caption: [Training samples after processing: each camera frame with its time,
    steering, throttle and command in device units, and the normalised targets.],
) <fig:labels-processed>

=== Training and test sets <sec:train-test-split>
The recordings are processed in batches called _sessions_. Each time new recordings are
added, they form a new numbered session, together with a short note describing them, for
example the date, the lighting and the kind of driving. Since every session is stored
separately, each training run can select the sessions it uses, and trial recordings can be
kept out of the final models without deleting them.

Within each session, the recordings are divided into training and test data according to
the following rules:
- *Test share.* 20% of the recordings are chosen at random and held out as test data; the
  remaining 80% form the training data.
- *Per recording.* The split is made per recording rather than per frame: two
  consecutive frames are almost identical, so a per-frame split would place a near-copy
  of nearly every test frame in the training set, and the test metrics would
  overestimate how well the model generalises.
- *Directions together.* The forward and backward parts of a recording always go to the
  same set.
- *Fixed seed.* The random choice uses a fixed seed, so that a preview of the split and
  the actual split select the same recordings.

Because recordings differ in length,
the share of test frames is close to, but not exactly, 20%; the resulting numbers of frames
are given in @tab:dataset-size.

Takeover recordings (@sec:takeover-data) are used for training.

=== Processing in the web application
All of these steps are carried out from the web application (@sec:webapp) rather than from
the command line, in the following order:

+ *Upload and review.* New recordings uploaded by the phone appear on the _Inbox_ page,
  where each one can be played back and faulty recordings removed before they are used
  (@fig:web-visualize).
// Add " (@fig:web-split)" after "page" in the next step once the screenshot figure below
// is uncommented.
+ *Split settings.* The split is configured in a small form on the same page: the
  recordings either form a new session or are added to an existing one, a note describes
  the session, and the test share is set to 0.2 for ordinary recordings or 0 for takeover
  recordings.
+ *Preview.* A preview shows how each recording would be split into forward and backward
  parts and which recordings would go to the test set, without moving any files.
+ *Split.* The actual split then moves the recordings out of the inbox into the session.
+ *Session overview.* The _Sessions_ page lists every session with its note and its
  recordings, marking which ones are in the test set and which forward and backward parts
  each contains (@fig:web-sessions).
+ *Selection for training.* When a model is trained, the sessions to use are selected on
  the _Train_ page, and the training records are built from the training and test parts of
  exactly those sessions.

== Single-frame and recurrent driving models <sec:models>
This section describes the three driving models studied in this thesis. The first, CIL-Mobile-Fast, is the fastest conditional model provided by OpenBot
and serves as the single-frame baseline. The second, PilotNet, is OpenBot's implementation
of NVIDIA's network (@sec:e2e), a single-frame model with the same kind of command input
but about seven times as many parameters; as in OpenBot @muller2021openbot, it serves as a
second baseline. The third is a recurrent model adapted from DonkeyCar's RNN pilot, which
sees a short sequence of frames instead of a single image; it was extended in this work
with a high-level command input and trained with OpenBot's turn-weighted loss.
CIL-Mobile-Fast and the recurrent model are trained separately for forward and for
backward driving, on the corresponding parts of the dataset described in @sec:data-collection.
PilotNet is trained for forward driving only.

=== Single-frame model: CIL-Mobile-Fast <sec:cil>
CIL-Mobile-Fast is OpenBot's lightweight variant of conditional imitation learning
@codevilla2018cil, designed to run in real time on a phone @muller2021openbot. The image
passes through five convolutional layers (@fig:cil-arch, @tab:cil-layers) with 32, 32, 64, 64 and 128 filters, each with a stride of 2 and
followed by batch normalisation and dropout with a rate of 0.2. The resulting
$2 times 7 times 128$ feature map is flattened into 1,792 features and reduced by two
fully connected layers of 512 units.

The command is processed by a small separate network of two fully connected layers with
16 units each. Its output is concatenated with the image features and passed through two
fully connected layers of 64 units. The raw command value is concatenated again before
each of these layers, so that the command can directly influence the decision until the
output. The output layer has two linear units for the steering and the throttle. Because
the output is linear rather than bounded, the throttle can take negative values, which
allows the same architecture to be used as the backward model. The model has 1,324,564
parameters.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, left, right),
    table.header([*Layer*], [*Output shape*], [*Parameters*]),
    [Image input], [$96 times 256 times 3$], [--],
    [Conv $5 times 5$, 32, stride 2], [$46 times 126 times 32$], [2,432],
    [Conv $3 times 3$, 32, stride 2], [$22 times 62 times 32$], [9,248],
    [Conv $3 times 3$, 64, stride 2], [$10 times 30 times 64$], [18,496],
    [Conv $3 times 3$, 64, stride 2], [$4 times 14 times 64$], [36,928],
    [Conv $2 times 2$, 128, stride 2], [$2 times 7 times 128$], [32,896],
    [Flatten, FC 512, FC 512], [512], [1,180,672],
    [Command MLP (16, 16)], [16], [304],
    [Concatenate, FC 64], [64], [33,856],
    [Concatenate command, FC 64], [64], [4,224],
    [Concatenate command, FC 2 (linear)], [2], [132],
  ),
  caption: [Layers of CIL-Mobile-Fast. Every convolutional and 512-unit layer is followed
    by batch normalisation and dropout; the batch normalisation parameters are included
    in the totals.],
) <tab:cil-layers>

#figure(
  cil-arch,
  caption: [Architecture of CIL-Mobile-Fast. The command network's output is concatenated
    with the image features, and the raw command $c$ is concatenated with the input of each
    later layer.],
  placement: auto,
) <fig:cil-arch>

=== Single-frame model: PilotNet <sec:pilotnet>
OpenBot's code includes an implementation of PilotNet @bojarski2016pilotnet, which the
OpenBot paper uses as a baseline for its own network: on the same data and the same phone,
PilotNet reached the goal less often than CIL-Mobile-Fast (83 % against 89 % success), but
ran faster (60 against 47 frames per second) @muller2021openbot. It is included in this
work in the same role, as a second single-frame model that differs from CIL-Mobile-Fast
mainly in its size. Its layers are listed in @tab:pilotnet-layers.

The convolutional part is that of PilotNet (@fig:pilotnet): three convolutional layers with
$5 times 5$ kernels, a stride of 2 and 24, 36 and 48 filters, followed by two layers with
$3 times 3$ kernels, no stride and 64 filters each. Each convolutional layer is followed by
batch normalisation. Because the last two layers do not reduce the resolution, the
$96 times 256$ input image leaves a $5 times 25 times 64$ feature map, which is flattened
into 8,000 features. Two fully connected layers of 1,164 and 100 units, each followed by
batch normalisation, reduce these to 100 image features.

The command is handled as in CIL-Mobile-Fast, but with a smaller command network: two
fully connected layers of one unit each. Their output is concatenated with the image
features and passed through a fully connected layer of 50 units; the raw command value is
concatenated again before the following layer of 10 units and before the linear output
layer with two units for the steering and the throttle. Unlike CIL-Mobile-Fast, the model
uses no dropout.

The implementation differs from the original PilotNet (@sec:e2e) in the command input, the
two outputs, the batch normalisation and the additional fully connected layer of 1,164
units. The architecture is used as provided by OpenBot, and its two outputs are
interpreted as the steering and the throttle, as for CIL-Mobile-Fast. The model has
9,572,660 parameters, in agreement with the 9.6 million reported by OpenBot
@muller2021openbot. Of these, 9,313,164, or 97 %, belong to the first fully connected
layer, which connects the 8,000 image features to 1,164 units.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, left, right),
    table.header([*Layer*], [*Output shape*], [*Parameters*]),
    [Image input], [$96 times 256 times 3$], [--],
    [Conv $5 times 5$, 24, stride 2], [$46 times 126 times 24$], [1,824],
    [Conv $5 times 5$, 36, stride 2], [$21 times 61 times 36$], [21,636],
    [Conv $5 times 5$, 48, stride 2], [$9 times 29 times 48$], [43,248],
    [Conv $3 times 3$, 64, stride 1], [$7 times 27 times 64$], [27,712],
    [Conv $3 times 3$, 64, stride 1], [$5 times 25 times 64$], [36,928],
    [Flatten, FC 1164], [1164], [9,313,164],
    [FC 100], [100], [116,500],
    [Command MLP (1, 1)], [1], [4],
    [Concatenate, FC 50], [50], [5,100],
    [Concatenate command, FC 10], [10], [520],
    [Concatenate command, FC 2 (linear)], [2], [24],
  ),
  caption: [Layers of PilotNet as implemented by OpenBot. Every convolutional layer and
    the 1,164- and 100-unit layers are followed by batch normalisation; the batch
    normalisation parameters (6,000) are included in the total of 9,572,660.],
) <tab:pilotnet-layers>

=== Recurrent model <sec:rnn>
A single image shows where the car is relative to the track, but not how it is moving: it
does not show the car's speed, or whether it is already turning. The recurrent model gives
the policy this information by processing a short sequence of frames. It is based on the
RNN pilot of DonkeyCar @donkeycar, which applies the same small convolutional network to
every frame and combines the per-frame features with recurrent layers.

Each of the three frames passes through the same convolutional network (@fig:rnn-arch,
@tab:rnn-layers), applied to each
frame with shared weights: four convolutional layers with 24, 32, 32 and 32 filters, each
followed by dropout with a rate of 0.3, a $2 times 2$ max-pooling layer, and a fully
connected layer that reduces each frame to 100 features. The three feature vectors are
then processed in order, oldest first, by two LSTM layers @hochreiter1997lstm of 128
units, each followed by dropout with a rate of 0.1. Because the motion is read from features of whole frames, the
model can relate the position of the track in one frame to its position in the next.

This work makes three changes to DonkeyCar's RNN pilot:

+ *Command input.* DonkeyCar's pilot has no command input and cannot be told which way to
  go at a junction. A command branch identical to that of CIL-Mobile-Fast was added: a
  16-16 network whose output is concatenated with the LSTM output, and the raw command
  value concatenated again before each of the following fully connected layers of 128, 64
  and 10 units and the linear output layer.
+ *Frame spacing.* Instead of consecutive frames, the sequence uses every third frame, so
  that three frames cover about 200 ms. Over a span of only 66 ms the car moves too little
  for the difference between frames to be informative.
+ *Loss function.* DonkeyCar trains its pilots with the mean squared error. The model in
  this work is trained with the turn-weighted loss (@sec:loss), so that the rare
  frames in turns are not outweighed by the many frames on straight sections.

The model has 495,552 parameters, fewer than CIL-Mobile-Fast even though it processes
three frames, because each frame is reduced to only 100 features before the recurrent
layers. It does not use batch normalisation. The three frames are given to the model as one
$96 times 256 times 9$ tensor, with the frames stacked along the colour channels, and are
separated inside the model, so that the same input format is used in training and on the
phone.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, left, right),
    table.header([*Layer*], [*Output shape*], [*Parameters*]),
    [Image input (3 stacked frames)], [$96 times 256 times 9$], [--],
    [Separate into frames], [$3 times 96 times 256 times 3$], [--],
    [Conv $5 times 5$, 24, stride 2 #super[a]], [$3 times 46 times 126 times 24$], [1,824],
    [Conv $5 times 5$, 32, stride 2 #super[a]], [$3 times 21 times 61 times 32$], [19,232],
    [Conv $3 times 3$, 32, stride 2 #super[a]], [$3 times 10 times 30 times 32$], [9,248],
    [Conv $3 times 3$, 32, stride 1 #super[a]], [$3 times 8 times 28 times 32$], [9,248],
    [Max pool $2 times 2$, flatten #super[a]], [$3 times 1792$], [--],
    [FC 100 #super[a]], [$3 times 100$], [179,300],
    [LSTM 128 (sequence)], [$3 times 128$], [117,248],
    [LSTM 128 (last step)], [128], [131,584],
    [Command MLP (16, 16)], [16], [304],
    [Concatenate, FC 128], [128], [18,560],
    [Concatenate command, FC 64], [64], [8,320],
    [Concatenate command, FC 10], [10], [660],
    [Concatenate command, FC 2 (linear)], [2], [24],
  ),
  caption: [Layers of the recurrent model. #super[a] Applied to each of the three frames
    with shared weights.],
) <tab:rnn-layers>

#figure(
  rnn-arch,
  caption: [Architecture of the recurrent model. The same convolutional network (dashed box)
    processes each of the three frames, two LSTM layers combine the per-frame features in
    time order, and the command enters as in CIL-Mobile-Fast.],
  placement: auto,
) <fig:rnn-arch>

== Turn-weighted loss for steering and throttle <sec:loss>
On the track used in this work, as on most tracks, the car drives straight far more often
than it turns. Under a plain mean squared error, the frames in turns contribute little to
the total loss, and a model can achieve a low loss while steering too little in turns.
All three models are therefore trained with a turn-weighted loss, which gives each frame a weight
that grows with the sharpness of its turn, following the idea of @muller2021openbot. The
loss is written directly for the two outputs of the models, the steering $s$ and the
throttle $t$. For a frame with target steering $s$, steering error $Delta s$ and throttle
error $Delta t$, it is

$ cal(L) = w^2 Delta s^2 + 1 / 2 (Delta s^2 + Delta t^2), quad w = |s| + b, $ <eq:loss>

with $b = 0.05$, and the loss of a batch is the mean over its frames. The loss consists of
two terms:

- *Turn-weighted steering term.* The squared steering error is multiplied by $w^2$. The
  weight depends only on how far the target steering is from straight, so a left turn and
  a right turn of the same sharpness count equally. A frame at full steering lock
  ($|s| = 1$) has $w^2 = 1.10$, while a frame driving straight has $w^2 = 0.0025$, so a
  steering error in a sharp turn counts about 440 times as much as the same error on a
  straight. The constant $b$ keeps the weight of straight frames above zero.
- *Plain term.* The mean squared error of the steering and the throttle, without weight.
  It keeps the throttle trained on every frame, including the many straight frames, and
  gives every steering error a minimum weight.

@lst:loss shows the implementation.

#figure(
  ```python
  TURN_FLOOR = 0.05   # b

  def turn_weighted(floor=TURN_FLOOR):
      def loss(y_true, y_pred):
          ds = angle(y_true) - angle(y_pred)        # steering error
          dt = throttle(y_true) - throttle(y_pred)  # throttle error
          w = tf.math.abs(angle(y_true)) + floor
          return tf.math.square(w) * tf.math.square(ds) + 0.5 * (
              tf.math.square(ds) + tf.math.square(dt)
          )
      return loss
  ```,
  caption: [The turn-weighted loss.],
) <lst:loss>

== Training procedure and data augmentation <sec:training-setup>
All three models are trained with the same settings:
- *Optimiser.* Adam @kingma2015adam with a learning rate of $3 times 10^(-4)$.
- *Batches and epochs.* Batches of 128 samples, for at most 100 epochs.
- *Validation set.* The test recordings of the selected sessions (@sec:train-test-split).
- *Early stopping.* Training stops when the validation loss has not improved for
  20 epochs.
- *Checkpoint.* The checkpoint with the lowest validation loss is kept for deployment.
- *Hardware.* Training was performed on an NVIDIA RTX 3050 GPU.

The training images are augmented to make the models less sensitive to lighting and to
small changes of the camera's position, and to balance left and right turns:

- *Colour jitter.* Random changes of hue (up to $plus.minus 0.08$), saturation (factor 0.6
  to 1.6), brightness (up to $plus.minus 0.05$) and contrast (factor 0.7 to 1.3). For the
  recurrent model, one random change is applied to all three frames of a sequence;
  changing each frame independently would introduce differences between the frames that
  resemble motion.
- *Horizontal flip.* With a probability of 0.5, the image is mirrored, the steering label
  is negated and a left command is exchanged for a right command and vice versa. This
  doubles the variety of turns and balances left and right steering. All three models are
  trained with this augmentation; for the recurrent model, all three frames of a sequence
  are mirrored together.
- *Rotation.* Every training image is rotated about its centre by a random angle between
  −5° and 5°.

== Offline and closed-loop evaluation protocol <sec:eval-method>
The three driving models of @sec:models, CIL-Mobile-Fast, PilotNet and the recurrent
model, are evaluated offline on the recorded test data and in closed loop on the track.
This section describes how the models were trained and evaluated. @sec:res-offline then
presents the training and the offline metrics of each model, @sec:res-closed its
closed-loop results on the track, and the section ends with a discussion. The inference
speed of the models on the phone is given in @sec:deployment. The closed-loop evaluation
follows the protocol of OpenBot @muller2021openbot, adapted to the track and manoeuvres of
this work.

=== Trained models
Five models were trained on the whole dataset of @tab:dataset-size. The three forward
models (CIL-Mobile-Fast, PilotNet and the recurrent model) were trained on the forward
data, and the two backward models (CIL-Mobile-Fast and the recurrent model) on the backward
data. PilotNet was trained for forward driving only. All models of one driving direction
therefore use the same training data and the same test split: 6,000 frames forward and
4,224 frames backward. All models were trained with the same loss (@sec:loss) and settings
(@sec:training-setup). Each model was trained once,
and the checkpoint with the lowest validation loss was kept and deployed on the phone.

For every model, the loss on the training and the validation data (`loss`, `val_loss`) and
the two steering metrics defined below, the steering within 0.1 (`angle_metric`,
`val_angle_metric`) and the steering direction (`direction_metric`,
`val_direction_metric`), were recorded after every epoch.

=== Offline metrics <sec:offline-eval>
Each model is evaluated on the test split of the dataset (@sec:train-test-split), which
contains only recordings that were not used for training. Three metrics are reported, the
last two of which were proposed by OpenBot @muller2021openbot. For a test split of $N$
frames, let $s_i$ and $t_i$ be the target steering and throttle of frame $i$, normalised to
$[-1, 1]$ as described in @sec:data-processing, and $hat(s)_i$ and $hat(t)_i$ the values
predicted by the model. The metrics are defined as follows:
- *Mean absolute error.* The mean absolute error of the steering and, separately, of the
  throttle:
  $ "MAE"_s = 1 / N sum_(i=1)^N |hat(s)_i - s_i|, quad
    "MAE"_t = 1 / N sum_(i=1)^N |hat(t)_i - t_i|. $ <eq:mae>
- *Steering within 0.1.* The fraction of frames whose predicted steering is within 0.1 of
  the target steering:
  $ A = 1 / N sum_(i=1)^N bb(1) lr([ |hat(s)_i - s_i| < 0.1 ]), $ <eq:angle-metric>
  where $bb(1) lr([dot])$ is 1 when the condition holds and 0 otherwise. Since the steering is
  normalised by 255, a tolerance of 0.1 corresponds to about 25 device units.
- *Steering direction.* The fraction of frames whose predicted steering has the same sign
  as the target steering, a less strict criterion than the previous one. A predicted
  steering within 0.1 of zero, that is, driving almost straight, also counts as the right
  direction, whatever the target:
  $ D = 1 / N sum_(i=1)^N bb(1) lr([op("sgn")(hat(s)_i) = op("sgn")(s_i)
    or |hat(s)_i| < 0.1]). $ <eq:direction-metric>


OpenBot reports that these metrics are more reliable than the validation loss, but that
they are still only weakly related to the final driving performance @muller2021openbot.
The offline results are therefore reported for completeness, and the comparison of the
models is based on the closed-loop evaluation.

The checkpoint is selected by the validation loss (@sec:training-setup), so it is not
necessarily the checkpoint with the best metrics. The metrics are not used to select the
checkpoint, because the direction metric counts any predicted steering within 0.1 of zero
as the right direction. A model that has not yet learned to steer, and predicts values
close to zero, would therefore get a high score.

=== Closed-loop protocol <sec:closed-loop>
Six segments are defined, numbered S1 to S6 and listed in @tab:segments. Together they
cover every manoeuvre of the dataset: driving straight along the corridor in both directions, the right
turn into branch A, the left turn into branch B, and reversing out of each branch.

#figure(
  {
  set par(justify: false)
  table(
    columns: (auto, 1fr, auto, auto),
    align: (center, left, center, left),
    table.header([*Segment*], [*Manoeuvre*], [*Command*], [*Model*]),
    [S1], [Straight, driving up the corridor past branch A], [0], [Forward],
    [S2], [Straight, driving down the corridor past branch B], [0], [Forward],
    [S3], [Right turn into branch A], [1], [Forward],
    [S4], [Left turn into branch B], [−1], [Forward],
    [S5], [Reversing out of branch A into the corridor], [2], [Backward],
    [S6], [Reversing out of branch B into the corridor], [2], [Backward],
  )
  },
  caption: [Segments of the closed-loop evaluation. Branch A and branch B are the upper
    and the lower side branch of @fig:track-paths.],
) <tab:segments>

Each segment was driven ten times by each model, so every model has ten trials per
segment. The command of a segment is set before the start. CIL-Mobile-Fast and the recurrent model are evaluated as
pairs of a forward and a backward model of the same architecture on the Autopilot Session
screen (@sec:app-session), on all six segments. PilotNet was trained for forward driving
only (@sec:pilotnet), so it is evaluated on the four forward segments S1 to S4 only.

All trials were run with the same phone and car, in the _model_ throttle mode of the
Autopilot Session screen, where the car drives at the throttle predicted by the model. The
models therefore differ not only in their steering but also in their speed. Every run was recorded with the screen's logging enabled.

Two metrics are measured: the success of each trial and the inference speed. The
distance driven and the number of collisions were not recorded; instead, the cause of
every failure was noted.

- *Success.* Whether the segment was completed. A trial fails as soon as the car runs
  over the boundary tape or collides with an obstacle.
- *Inference speed.* For every processed frame, the time for converting the camera image
  into the model's input and for the TensorFlow Lite call is measured. For the recurrent
  model, it also includes building its three input frames from the frame history
  (@sec:app-seq).

== Training and offline results <sec:res-offline>

=== CIL-Mobile-Fast <sec:res-cil>
Early stopping ended training of CIL-Mobile-Fast (@fig:curves-cil) after 63 epochs for the forward model and
after 72 epochs for the backward model. The kept checkpoints are from epochs 43 and 52.

#figure(
  {
  set par(justify: false)
  grid(
    columns: 3,
    gutter: 6pt,
    image("../figures/cil_fwd_loss.png"),
    image("../figures/cil_fwd_angle.png"),
    image("../figures/cil_fwd_direction.png"),
    [(a) Loss, forward], [(b) Steering within 0.1, forward], [(c) Steering direction, forward],
    image("../figures/cil_bwd_loss.png"),
    image("../figures/cil_bwd_angle.png"),
    image("../figures/cil_bwd_direction.png"),
    [(d) Loss, backward], [(e) Steering within 0.1, backward],
    [(f) Steering direction, backward],
  )
  },
  caption: [Training curves of CIL-Mobile-Fast.],
) <fig:curves-cil>

On the test split, the forward model (@fig:samples-cil-fwd) predicts 37.6 % of the frames
within 0.1 of the target steering and 73.3 % in the right direction. Its steering MAE is
0.197 and its throttle MAE 0.161. The backward model (@fig:samples-cil-bwd in
@ch:appendix-eval) reaches 40.9 % and 75.1 %, with a steering MAE of 0.216 and a throttle
MAE of 0.142.

At the kept checkpoint, the forward model predicts 48.7 % of the training frames within 0.1
of the target, but only 37.6 % of the validation frames. For the backward model, the two
values are almost equal: 41.3 % and 40.9 %. The validation steering within 0.1 kept rising
after the kept epoch: for the forward model it is 43.4 % at the last epoch (63), and for the
backward model it reaches 45.2 % at epoch 67.

#figure(
  image("../figures/cil_fwd_eval_samples.png", width: 100%),
  caption: [Predictions of the forward CIL-Mobile-Fast model on 20 random test frames.],
) <fig:samples-cil-fwd>

=== PilotNet <sec:res-pilotnet>
Early stopping ended training of PilotNet (@fig:curves-pilotnet) after 79 epochs, and the kept checkpoint is from epoch 59. At the kept
checkpoint, the training and validation loss are 0.014 and 0.085.

#figure(
  {
  set par(justify: false)
  grid(
    columns: 3,
    gutter: 6pt,
    image("../figures/pilotnet_fwd_loss.png"),
    image("../figures/pilotnet_fwd_angle.png"),
    image("../figures/pilotnet_fwd_direction.png"),
    [(a) Loss], [(b) Steering within 0.1], [(c) Steering direction],
  )
  },
  caption: [Training curves of PilotNet.],
) <fig:curves-pilotnet>

On the forward test split, PilotNet (@fig:samples-pilotnet-fwd) predicts 34.9 % of the frames within 0.1 of the target
steering and 71.2 % in the right direction. Its steering MAE is 0.208 and its throttle MAE
0.155. The validation steering within 0.1 kept rising after the kept epoch, up to 40.0 % at
the last epoch (79). The predicted throttle stays between 0.29 and 0.70 on 90 % of the
forward test frames, whatever the target.

#figure(
  image("../figures/pilotnet_fwd_eval_samples.png", width: 100%),
  caption: [Predictions of PilotNet on the same 20 test frames as @fig:samples-cil-fwd.],
) <fig:samples-pilotnet-fwd>

=== Recurrent model <sec:res-rnn>
Early stopping ended training of the recurrent model (@fig:curves-rnn) after 75 epochs for the forward model and
after 47 epochs for the backward model. The kept checkpoints are from epochs 55 and 27.

#figure(
  {
  set par(justify: false)
  grid(
    columns: 3,
    gutter: 6pt,
    image("../figures/rnn_fwd_loss.png"),
    image("../figures/rnn_fwd_angle.png"),
    image("../figures/rnn_fwd_direction.png"),
    [(a) Loss, forward], [(b) Steering within 0.1, forward], [(c) Steering direction, forward],
    image("../figures/rnn_bwd_loss.png"),
    image("../figures/rnn_bwd_angle.png"),
    image("../figures/rnn_bwd_direction.png"),
    [(d) Loss, backward], [(e) Steering within 0.1, backward],
    [(f) Steering direction, backward],
  )
  },
  caption: [Training curves of the recurrent model.],
) <fig:curves-rnn>

On the test split, the forward model (@fig:samples-rnn-fwd) predicts 42.9 % of the frames within 0.1 of the target
steering and 77.4 % in the right direction. Its steering MAE is 0.183 and its throttle MAE
0.150. The backward model reaches 41.6 % and 80.2 %, with a steering MAE of 0.191 and a
throttle MAE of 0.128.

At the kept checkpoint, the forward model predicts 50.0 % of the training frames within 0.1
of the target, against 42.9 % of the validation frames. For the backward model, the two
values are almost equal: 42.3 % and 41.6 %.

#figure(
  image("../figures/rnn_fwd_eval_samples.png", width: 100%),
  caption: [Predictions of the forward recurrent model on the same 20 test frames as
    @fig:samples-cil-fwd.],
) <fig:samples-rnn-fwd>

=== Comparison of the models <sec:res-compare>
The offline metrics of all five models are summarised in @tab:offline.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto, auto),
    align: (left, left, center, center, center, center),
    table.header(
      [*Model*], [*Driving*\ *direction*], [*Steering*\ *within 0.1* ↑], [*Steering*\ *direction* ↑],
      [*Steering*\ *MAE* ↓], [*Throttle*\ *MAE* ↓],
    ),
    [CIL-Mobile-Fast], [Forward], [37.6%], [73.3%], [0.197], [0.161],
    [PilotNet], [Forward], [34.9%], [71.2%], [0.208], [0.155],
    [Recurrent model], [Forward], [*42.9%*], [*77.4%*], [*0.183*], [*0.150*],
    [CIL-Mobile-Fast], [Backward], [40.9%], [75.1%], [0.216], [0.142],
    [Recurrent model], [Backward], [*41.6%*], [*80.2%*], [*0.191*], [*0.128*],
  ),
  caption: [Offline evaluation on the test split (6,000 frames forward, 4,224 backward).],
) <tab:offline>

The recurrent model is better than CIL-Mobile-Fast on every metric in both driving
directions. Forward, it predicts 5.3 percentage points more frames within 0.1 of the
target steering and 4.1 points more in the right direction. Backward, the gain is mostly in
the direction metric (5.1 points) and in the steering MAE (0.191 against 0.216).

PilotNet is worse than CIL-Mobile-Fast on the three steering metrics: 2.7 percentage points
fewer frames within 0.1, 2.1 points fewer in the right direction, and a steering MAE of
0.208 against 0.197. It is slightly better on the throttle MAE (0.155 against 0.161). Its
seven times larger number of parameters therefore brings no gain on the test split.

The differences between the models are small, however, and each model was trained only
once. Part of the differences may therefore come from the random initialisation rather
than from the architecture.

No model learned the throttle beyond its average. Whatever the target, the predicted
throttle stays between about 0.4 and 0.6 of its maximum for the forward CIL-Mobile-Fast and
recurrent models, between 0.29 and 0.70 on 90 % of the frames for PilotNet, and between
about −0.85 and −0.65 for both backward models. On the 20 random test frames, the predicted
forward throttle of CIL-Mobile-Fast and the recurrent model stays between 0.37 and 0.78
whatever the target. For example, on frame \#5819 the target of 0.29 is predicted as 0.72
and 0.71. The predicted backward throttle stays between −0.63 and −0.81, for targets
between −0.33 and −1.00.

== Closed-loop results on the track <sec:res-closed>

=== CIL-Mobile-Fast
CIL-Mobile-Fast completed all 40 forward trials. Both straights (S1 and S2), the right
turn into branch A (S3) and the left turn into branch B (S4) succeeded in ten out of ten
trials. Backward, it completed eight out of ten trials out of each branch (S5 and S6), 16
out of 20 in total. Over all six segments, it succeeded in 56 of 60 trials (93.3 %).

=== PilotNet
PilotNet completed all ten trials of the straight S1 and of both turns (S3 and S4). On
the straight S2, driving down the corridor towards branch B, it completed only three of
ten trials. In one of the seven failed trials, the car hit the wall. In the other six, it
reached the end of the segment, but only after running over the boundary tape and then
steering back so strongly that it drove a sharp, C-shaped path. These trials count as
failures. In total, PilotNet completed
33 of 40 forward trials (82.5 %).

=== Recurrent model
The recurrent model completed nine of ten trials on each straight (S1 and S2). In the two
failed trials, the car ran over the boundary tape but did not hit anything. It completed
eight of ten right turns into branch A (S3), but only one of ten left turns into branch B
(S4). In the nine failed left turns, and in the two failed right turns, the car hit an
obstacle at the junction. Backward, it completed nine of ten trials out of branch A (S5),
but only five of ten out of branch B (S6), the same branch where its left turn failed. In
total, it completed 27 of 40 forward trials (67.5 %) and 14 of 20 backward trials (70 %),
or 41 of 60 over all six segments (68.3 %).

=== Comparison of the models
The number of successful trials per segment of the three models is given in
@tab:closed-loop.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto, auto, auto, auto, auto),
    align: (left, center, center, center, center, center, center, center, center),
    table.header(
      [*Model*], [*S1*], [*S2*], [*S3*], [*S4*], [*S5*], [*S6*], [*Forward*\ (S1–S4)],
      [*Backward*\ (S5–S6)],
    ),
    [CIL-Mobile-Fast], [*10*], [*10*], [*10*], [*10*], [8], [8], [*40/40*\ (100%)],
    [*16/20*\ (80%)],
    [PilotNet], [*10*], [3], [*10*], [*10*], [–], [–], [33/40\ (82.5%)], [–],
    [Recurrent model], [9], [9], [8], [1], [*9*], [5], [27/40\ (67.5%)], [14/20\ (70%)],
  ),
  caption: [Closed-loop evaluation: successful trials out of ten per segment.],
) <tab:closed-loop>

CIL-Mobile-Fast is the only model that completed every forward trial, and it is better
than the recurrent model when reversing (16 against 14 of 20 trials). PilotNet matches
CIL-Mobile-Fast on three of the four forward segments but fails on the straight S2. The
recurrent model is the weakest on the forward segments, mainly because of the left turn
into branch B.

== Discussion <sec:learning-discussion>
CIL-Mobile-Fast is the best of the three models on the track. It is the only model that
completed every forward trial, and it is better than the recurrent model when reversing (16
against 14 of 20 trials). It is also one of the two fastest models and processes almost
every camera frame. The architecture, used unchanged from OpenBot, is therefore the best
choice for the car in this work.

The offline metrics did not predict this ranking. The recurrent model is better than both
single-frame models on every offline metric in both driving directions (@tab:offline), but
it is the weakest model on the track, with 27 of 40 forward trials against 40 for
CIL-Mobile-Fast. PilotNet is slightly worse than CIL-Mobile-Fast both offline and on the
track. OpenBot reports that the offline metrics are only weakly related to the driving
performance @muller2021openbot, and the results of this work agree. A few percentage points
on the test split do not carry over to the closed-loop result, where the model's own errors
decide which frames it sees next @ross2011dagger.

The failures are not spread evenly over the track. Nine of the thirteen forward failures
of the recurrent model happened in the left turn into branch B, and its weakest backward
segment is reversing out of the same branch, so its problems are at one junction. PilotNet
failed only on the straight S2, by steering back too strongly after running over the tape.
Every model was evaluated on the same segments, so these differences come from the models
and not only from the segments: CIL-Mobile-Fast completed the same left turn and the same
straight in all ten trials.

The recurrent model also differs from the single-frame models in its timing. It processes
a frame every 68 ms on average, and its steering is based on a frame that is about 55 ms
old when the command is sent. CIL-Mobile-Fast and PilotNet update the command every 34 ms.
Whether this adds to its failures was not tested in this work.

PilotNet confirms the observation of OpenBot that the larger network does not drive
better @muller2021openbot. With seven times the parameters of CIL-Mobile-Fast, it fits the
training data much more closely, but it is not better on the test split or on the track,
and on the phone used in this work it is not faster either.

The evaluation has several limitations. Each model was trained only once, so the
differences between the models include the effect of the random initialisation. Each
segment was driven ten times per model, on one evening under one lighting condition. The
throttle was predicted by the models, so the models also drove at different speeds. The
distance driven before a failure and the number of collisions, which OpenBot reports, were
not recorded.

== Chapter summary <sec:learning-summary>
This chapter showed that a car with a smartphone as its only sensor and computer can learn
to drive around the track from about half an hour of human demonstrations. The dataset
consists of 23 sessions with 56,492 frames, 31.7 minutes of driving, of which 20.1 minutes
are forward and 11.7 minutes backward. It was recorded as normal driving, with steering
noise, as recovery recordings, at different times of day and as takeover data, and it is
split per recording into 46,268 training and 10,224 test frames. Three models were trained
with the turn-weighted loss: CIL-Mobile-Fast (1.32 million parameters) and the recurrent
model (0.50 million) for both driving directions, and PilotNet (9.57 million) for forward
driving.

On the test split, the recurrent model was the best model on every metric in both driving
directions: forward, it predicted 42.9 % of the frames within 0.1 of the target steering,
against 37.6 % for CIL-Mobile-Fast and 34.9 % for PilotNet. On the track, the ranking was
reversed. CIL-Mobile-Fast completed all 40 forward trials and 16 of 20 backward trials, 56
of 60 in total. PilotNet completed 33 of 40 forward trials and failed on the straight S2.
The recurrent model completed 41 of 60 trials and failed in nine of ten left turns into
branch B. The offline metrics therefore did not predict the closed-loop result, which
agrees with the observation of OpenBot @muller2021openbot, and the fastest of OpenBot's
conditional models, CIL-Mobile-Fast, is the best choice for the car in this work. No model
learned the throttle beyond its average. These conclusions rest on one training run per
model and ten trials per segment on one evening (@sec:learning-discussion).

@ch:platform describes the platform on which these models were recorded, deployed and
evaluated.
