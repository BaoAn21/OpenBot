#import "../template.typ": ai-added, ai-inline, docx-note
#import "../figures/track_dimensions.typ": track-dimensions
#import "../figures/architectures.typ": cil-arch, rnn-arch, pilotnet-ob-arch

= Learning Driving Policies by Imitation <ch:learning>

== Introduction <sec:learning-intro>
This chapter describes how the driving policies of this thesis are learned from human
demonstrations. The policies are trained by behavioural cloning (@sec:il): a person drives
the car with a gamepad, the phone records the camera images together with the person's
commands, and a neural network is trained to predict these commands from the images. Two
aspects decide the quality of such a policy. The first is the data: they must cover the
manoeuvres of the task, the lighting conditions of the environment, and, because of the
distribution shift between training and deployment, also the situations from which the car
must recover. The second is the model: its architecture, its inputs and the loss with which
it is trained.

@sec:driving-task introduces the driving task and the track and formulates the learning
problem. @sec:data-collection describes how the data were collected, @sec:dataset-size the
size of the resulting dataset, and @sec:data-processing how the recordings are processed
into training and test data. @sec:models gives an overview of the three driving models
studied, which are described in @sec:architectures. @sec:loss introduces the turn-weighted
loss, @sec:training-setup the training procedure and @sec:deployment the deployment on the
phone. @sec:learning-summary summarises the chapter.

== Driving Task and Problem Formulation <sec:driving-task>

=== Track and Manoeuvres <sec:track>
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
(@fig:track-paths). The corridor is 2.5 m long and 0.3 m wide, and each branch is 0.5 m long
and 0.2 m wide (@fig:track-dimensions). In the following, the upper branch of @fig:track-paths is called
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

#figure(
  track-dimensions,
  caption: [Dimensions of the track. Both branches have the same size; the size of the central
    block is not to scale.],
) <fig:track-dimensions>

=== Problem Formulation <sec:formulation>
At time step $n$, the phone provides a camera image $I_n$, cropped and scaled to 96 × 256
pixels (@sec:app-pipeline), and the current high-level command $c_n in {-1, 0, 1, 2}$, the
indicator state set by the person (@sec:track). A driving policy is a function

$ (hat(s)_n, hat(t)_n) = pi_theta (I_(n-k), dots, I_n, c_n), $ <eq:policy>

with parameters $theta$, that predicts the normalised steering $hat(s)_n$ and throttle
$hat(t)_n$. For the single-frame models $k = 0$; for the recurrent model the input consists
of the frames $I_(n-6)$, $I_(n-3)$ and $I_n$, which at the recording rate of 30 frames per
second lie 200, 100 and 0 ms in the past (@sec:rnn). Two policies are trained for
CIL-Mobile-Fast and for the recurrent model: a forward policy $pi^"fwd"$ on the frames with
positive throttle, whose commands are almost only $-1$, 0 and 1 (@tab:dataset-cmd), and a
backward policy $pi^"bwd"$ on the frames with negative throttle, whose command is always 2. On the phone, the indicator decides
which of the two drives (@sec:app-session). PilotNet is trained as a forward policy only.

Given a dataset $cal(D) = {(I_i, c_i, s_i, t_i)}_(i=1)^N$ of recorded frames with the
person's steering $s_i$ and throttle $t_i$, divided by 255 so that they lie in $[-1, 1]$, the
parameters are obtained by minimising the average loss over the dataset,

$ theta^* = arg min_theta 1 / N sum_(i=1)^N cal(L)(pi_theta (I_(i-k), dots, I_i, c_i), (s_i, t_i)), $ <eq:objective>

where $cal(L)$ is the turn-weighted loss of @sec:loss. The output layer of every model is
linear, so the predictions are not limited to $[-1, 1]$; on the phone, they are multiplied by
255 and limited to the range of the serial protocol, $[-255, 255]$.

== Data Collection <sec:data-collection>
All training data were recorded with the Data Collection screen of the Android application
(@sec:app-features) while the car was driven manually with a Bluetooth gamepad. The
gamepad's _x_ button starts and stops the data logger, and the indicator buttons set the
high-level command as on a car's turn-signal stalk: the square button selects the left
turn, the circle button selects the right turn, the triangle button selects reverse, and
pressing the active button again returns to straight driving. The logger stores the camera frames together with the steering and
throttle commands and the indicator state, and each recording is uploaded to the training
computer when logging stops. The data were collected in the four ways described below.

=== Normal Driving <sec:normal-driving>
The basic recordings consist of laps of the track driven as cleanly as possible, covering
every manoeuvre of @fig:track-paths: following the corridor in both directions, turning
right into branch A and left into branch B, and reversing out of each branch. These recordings show the
model how the track should be driven, but on their own they contain almost no examples of
how to return to the correct path once the car has left it.

=== Driving with Noise <sec:noise>
Behavioural cloning suffers from a well-known mismatch between training and deployment
@pomerleau1989alvinn @ross2011dagger (@sec:il): the model is trained only on states visited by the
human driver, who stays close to the ideal path, whereas the model's own small errors
accumulate and lead it into states that never occur in the training data. To obtain
examples of corrections, part of the data was recorded with the noise function of the
Android application, which is switched on and off with the gamepad's _options_ button. While it is active, the application periodically
adds a disturbance to the steering command sent to the car: a disturbance lasting 1 to 2 s
is started in a random direction, its magnitude grows gradually to at most half of the full
steering range and then decreases back to zero, and the next one starts 1 s after it has
ended. The
disturbance is applied only to the command sent to the microcontroller and is not
recorded; the logger stores the driver's own command. The car is therefore pushed off its
path while the recorded label is the driver's correction, which is exactly the behaviour
the model should learn.

=== Recovery Recordings <sec:recovery>
Noise produces only small deviations, while the car can end up much further from the
correct path when the model drives, for example close to a wall or at a large angle to the
corridor. Recovery recordings cover these cases: the car was placed by hand in an unusual
position, such as near a wall, off-centre, or turned towards the side of the track, and
the recording was started from that position while the driver steered the car back to the
centre of the corridor and continued normally. This step proved important for a good
dataset. Without such examples, the model has no way to learn what to do once it has
drifted towards a boundary, and a small error at the start of a turn can end in a
collision.

=== Lighting Conditions <sec:lighting>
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

=== Takeover Data <sec:takeover-data>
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

== Dataset Size <sec:dataset-size>
The dataset used for training and evaluation consists of the recordings made after the
track was marked with boundary tape, 23 sessions in total (@tab:dataset-size). It contains
56,492 frames recorded at about 30 frames per second, which corresponds to 31.4 minutes of
driving: 19.9 minutes forward and 11.5 minutes backward. Two recordings contain driving in
both directions and are counted in both rows of the table. Of the training frames, 2,297 come
from takeover recordings. The dataset is comparable in size to the one of
@muller2021openbot, about 45,000 frames or 30 minutes of driving.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto),
    align: (left, right, right, right, right),
    table.header([*Data*], [*Recordings*], [*Training frames*], [*Test frames*],
      [*Duration*]),
    [Forward], [428], [29,762], [6,000], [19.9 min],
    [Backward], [222], [16,506], [4,224], [11.5 min],
    [Total], [650], [46,268], [10,224], [31.4 min],
  ),
  caption: [Size of the dataset.],
) <tab:dataset-size>

// Counts from policy/dataset_stats.py, on the data of the final models.
The high-level commands of the frames are listed in @tab:dataset-cmd. In the forward data,
45.6 % of the frames have the straight command, 24.7 % the left and 29.4 % the right
command, and 70 frames (0.2 %) carry the reverse command; all backward frames have the
reverse command.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, right, right),
    table.header([*Command*], [*Forward frames*], [*Backward frames*]),
    [−1 (left)], [8,841 (24.7 %)], [–],
    [0 (straight)], [16,321 (45.6 %)], [–],
    [1 (right)], [10,530 (29.4 %)], [–],
    [2 (reverse)], [70 (0.2 %)], [20,730 (100 %)],
    [*Total*], [*35,762*], [*20,730*],
  ),
  caption: [Frames per high-level command in the forward and the backward data.],
) <tab:dataset-cmd>

The steering labels are concentrated at straight driving (@fig:steer-hist): 43.4 % of the
forward frames and 30.6 % of the backward frames have a steering of exactly zero. No label
lies between zero and ±0.12, because the app reads the gamepad stick through the flat region
that Android reports for each axis: a stick position inside it is sent as zero, and one outside
it is sent unchanged. Further peaks lie at full steering lock on both sides, while the
intermediate steering values are spread thinly.

#figure(
  image("../figures/dataset_steering_hist.png", width: 100%),
  caption: [Distribution of the steering labels, normalised to $[-1, 1]$, in the forward
    and the backward data.],
) <fig:steer-hist>

Because straight frames dominate the data, a model trained with a plain mean squared error
can reach a low loss by predicting a steering close to zero almost everywhere, and it then
steers too little in the turns, where the steering matters most. For this reason, the models
are trained with a loss that gives more weight to the steering error in turns, the
turn-weighted loss of @sec:loss.

== Data Processing <sec:data-processing>

=== Labelling and Direction Split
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

=== Training and Test Sets <sec:train-test-split>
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

Takeover recordings (@sec:takeover-data) are used for training only.

=== Processing in the Web Application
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

== Overview of the Driving Models <sec:models>
Three driving models are studied in this thesis (@tab:models-overview). The first,
CIL-Mobile-Fast, is the fastest conditional model provided by OpenBot and serves as the
single-frame baseline. The second, PilotNet, is OpenBot's implementation of NVIDIA's network
(@sec:e2e), a single-frame model with the same kind of command input but about seven times
as many parameters; as in OpenBot @muller2021openbot, it serves as a second baseline. The
third is a recurrent model adapted from DonkeyCar's RNN pilot, which sees a short sequence of
frames instead of a single image; it was extended in this work with a high-level command
input and trained with the turn-weighted loss. CIL-Mobile-Fast and the recurrent model are
trained separately for forward and for backward driving, on the corresponding parts of the
dataset. PilotNet is trained for forward driving only.

#figure(
  {
  set text(size: 0.85em)
  set par(justify: false)
  table(
    columns: (1.1fr, 1.2fr, 0.7fr, 0.8fr, 1.2fr, 1fr, 1fr),
    align: left,
    table.header([*Model*], [*Origin*], [*Input frames*], [*Temporal span*],
      [*Command input*], [*Parameters*], [*Directions trained*]),
    [CIL-Mobile-Fast], [OpenBot @muller2021openbot], [1], [–], [MLP 16-16 + raw command],
      [1,324,564], [Forward, backward],
    [PilotNet], [OpenBot's implementation of @bojarski2016pilotnet], [1], [–],
      [MLP 1-1 + raw command], [9,572,660], [Forward],
    [Recurrent model], [DonkeyCar RNN @donkeycar, extended], [3], [200 ms],
      [MLP 16-16 + raw command], [495,552], [Forward, backward],
  )
  },
  caption: [Overview of the three driving models.],
) <tab:models-overview>

== Driving Model Architectures <sec:architectures>

=== Single-Frame Model: CIL-Mobile-Fast <sec:cil>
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
    by batch normalisation and dropout; the batch normalisation parameters (5,376) are
    included in the total of 1,324,564.],
) <tab:cil-layers>

#figure(
  cil-arch,
  caption: [Architecture of CIL-Mobile-Fast. The command network's output is concatenated
    with the image features, and the raw command $c$ is concatenated with the input of each
    later layer.],
  placement: auto,
) <fig:cil-arch>

=== Single-Frame Model: PilotNet <sec:pilotnet>
OpenBot's code includes an implementation of PilotNet @bojarski2016pilotnet, which the
OpenBot paper uses as a baseline for its own network: on the same data and the same phone,
PilotNet reached the goal less often than CIL-Mobile-Fast (83 % against 89 % success), but
ran faster (60 against 47 frames per second) @muller2021openbot. It is included in this
work in the same role, as a second single-frame model that differs from CIL-Mobile-Fast
mainly in its size. Its architecture is shown in @fig:pilotnet-arch and its layers are listed
in @tab:pilotnet-layers.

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

#figure(
  pilotnet-ob-arch,
  caption: [Architecture of PilotNet as implemented by OpenBot.],
) <fig:pilotnet-arch>

=== Recurrent Model <sec:rnn>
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

== Turn-Weighted Loss Function <sec:loss>
On the track used in this work, as on most tracks, the car drives straight far more often
than it turns (@fig:steer-hist). Under a plain mean squared error, the frames in turns contribute little to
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

== Training Procedure <sec:training-setup>
All three models are trained with the same settings, summarised in
@tab:training-settings:

- *Optimiser.* Adam @kingma2015adam with a learning rate of $3 times 10^(-4)$.
- *Batches and epochs.* Batches of 128 samples, for at most 100 epochs.
- *Validation set.* The test recordings of the selected sessions (@sec:train-test-split).
- *Early stopping.* Training stops when the validation loss has not improved for 20 epochs.
- *Checkpoint.* The checkpoint with the lowest validation loss is kept for deployment.
- *Hardware.* Training was performed on an NVIDIA RTX 3050 GPU.

#figure(
  table(
    columns: (auto, auto),
    align: left,
    table.header([*Setting*], [*Value*]),
    [Optimiser], [Adam, learning rate $3 times 10^(-4)$],
    [Batch size], [128],
    [Maximum epochs], [100],
    [Early stopping patience], [20 epochs (validation loss)],
    [Checkpoint selection], [Lowest validation loss],
    [Loss], [Turn-weighted, $b = 0.05$ (@eq:loss)],
    [Augmentation], [Colour jitter, horizontal flip ($p = 0.5$), rotation ±5°],
    [Hardware], [NVIDIA RTX 3050],
  ),
  caption: [Training settings, common to all models.],
) <tab:training-settings>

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

The learning rate, the number of epochs and the colour jitter follow the training process of
OpenBot @muller2021openbot, and the batch size, the bias $b$ of the loss and the flip
probability follow the defaults of its training code. No systematic search over these
settings was carried out in this work, and no ablation study was recorded; the values were
kept because they produced working driving policies in the original work. The only addition
is the rotation, because the phone holder of the vehicle does not hold the phone perfectly
level, so the camera image is slightly rotated.

The training times of the final models are listed in @tab:training-time. Training stops
early for every model, between 47 and 79 epochs. The recurrent model takes about three times
as long per epoch as the single-frame models, because each of its samples contains three
frames that pass through the convolutional network, and the backward models are faster than
the forward ones because the backward data is smaller.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto, auto),
    align: (left, left, right, right, right, right),
    table.header([*Model*], [*Direction*], [*Epochs*], [*Best*], [*Per epoch*], [*Total*]),
    [CIL-Mobile-Fast], [Forward], [63], [43], [17 s], [18 min],
    [PilotNet], [Forward], [79], [59], [17 s], [23 min],
    [Recurrent model], [Forward], [75], [55], [52 s], [65 min],
    [CIL-Mobile-Fast], [Backward], [72], [52], [11 s], [14 min],
    [Recurrent model], [Backward], [47], [27], [35 s], [27 min],
  ),
  caption: [Training time of the final models on the NVIDIA RTX 3050, until early stopping.
    _Epochs_ is the number of epochs trained, _Best_ the epoch with the lowest validation loss,
    whose checkpoint is deployed, and _Total_ the sum of the epoch times, without building the
    training records.],
) <tab:training-time>

== Deployment on the Phone <sec:deployment>
The trained models are converted to TensorFlow Lite on the training computer with the
TensorFlow Lite converter, using its default optimisation, as in the training pipeline of
OpenBot. This setting stores each weight of the network as an 8-bit integer together with a
scale factor, instead of as a 32-bit floating-point number, while the inputs, the outputs and
the intermediate values of the network remain 32-bit floating-point numbers (dynamic-range
quantisation). Each weight is therefore rounded to one of 256 levels, and the model file
becomes about four times smaller, with about one byte per parameter (@tab:tflite-size). All
results of @ch:evaluation were obtained with these converted files, so they include the
effect of this rounding.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, right, right),
    table.header([*Model*], [*Parameters*], [*`.tflite` file size*]),
    [CIL-Mobile-Fast], [1,324,564], [1.35 MB],
    [PilotNet], [9,572,660], [9.59 MB],
    [Recurrent model], [495,552], [0.53 MB],
  ),
  caption: [Size of the converted models. The weights are stored as 8-bit integers, about
    one byte per parameter.],
) <tab:tflite-size>

The converted models run on the phone's CPU with TensorFlow Lite 2.4.0 (@tab:app-build), with
four CPU threads, the default setting of the application. The phone used is a Xiaomi 14T with
a MediaTek Dimensity 8300-Ultra (@sec:phone). The GPU delegate of TensorFlow Lite was not
used: in tests on the phone, it gave no noticeable speed-up for these small models, and the
recurrent model could not be compiled for the GPU. The converted models are published from
the Models page of the web application (@sec:webapp), downloaded automatically by the phone
(@sec:app-features), and run by the autopilot pipeline of @sec:app-pipeline; sequence models
receive their three frames from the frame history of @sec:app-seq.

== Chapter Summary <sec:learning-summary>
This chapter described how the driving policies are learned. The driving task consists of
corridor following, a right and a left turn at junctions selected by a high-level command,
and reversing out of both branches, on an indoor track. To counter the distribution shift of
behavioural cloning, the 56,492-frame dataset combines normal driving with noise-injected,
recovery and takeover recordings, made under different lighting conditions, and it is split
into training and test data per recording. Three models are trained on it: the single-frame
models CIL-Mobile-Fast and PilotNet from OpenBot, and a recurrent model adapted from
DonkeyCar that was extended with a command input and a 200 ms frame span. All are trained
with a turn-weighted loss that emphasises frames in turns, with the same optimiser,
augmentation and early stopping, and are deployed on the phone with TensorFlow Lite.
@ch:evaluation evaluates them offline and on the track.

