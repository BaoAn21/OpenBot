= Dataset <ch:dataset>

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

== Driving task
The car is trained to perform the manoeuvres shown in @fig:track-paths:
- *Corridor following.* Driving forward along the corridor between the wall and the
  central block, in either direction.
- *Right turn.* Driving forward and turning right into one of the two side branches.
- *Reversing.* Driving backward out of a side branch into the corridor.

The manoeuvre at a junction is selected by the high-level command given to the model: 0 to
continue straight, 1 to turn right, and 2 while reversing. Forward and backward driving
are handled by two separate models.

#figure(
  placement: auto,
  grid(
    columns: (32%, 32%),
    gutter: 16pt,
    image("../figures/forward_diagram.png"),
    image("../figures/backward_diagram.png"),
    [(a) Forward path], [(b) Backward path],
  ),
  caption: [Paths driven on the track.],
) <fig:track-paths>

TODO: track dimensions (lane width, total length).

== Data collection <sec:data-collection>
All training data were recorded with the Data Collection screen of the Android application
(@sec:app-features) while the car was driven manually with a Bluetooth gamepad. The
gamepad's _x_ button starts and stops the data logger, and the indicator buttons set the
high-level command as on a car's turn-signal stalk: the circle button selects the right
turn, the triangle button selects reverse, and pressing the active button again returns
to straight driving. The logger stores the camera frames together with the steering and
throttle commands and the indicator state, and each recording is uploaded to the training
computer when logging stops. The data were collected in the four ways described below.

=== Normal driving
The basic recordings consist of laps of the track driven as cleanly as possible, covering
every manoeuvre of @fig:track-paths in both directions: following the corridor, turning
right into each side branch, and reversing out of a side branch. These recordings show the
model how the track should be driven, but on their own they contain almost no examples of
how to return to the correct path once the car has left it.

=== Driving with noise
Behavioural cloning suffers from a well-known mismatch between training and deployment
@pomerleau1989alvinn @ross2011dagger: the model is trained only on states visited by the
human driver, who stays close to the ideal path, whereas the model's own small errors
accumulate and lead it into states that never occur in the training data. To obtain
examples of corrections, part of the data was recorded with the noise function of the
Android application, which is inherited from OpenBot @muller2021openbot and switched on and
off with the gamepad's _options_ button. While it is active, the application periodically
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
evening the room lights produce a different colour and different shadows.
// Add " (@fig:lighting)" to the sentence above once the figure below is uncommented.
A model trained on recordings from only one of these conditions was observed to drive
poorly under another, so recordings were made at different times of day and the
evaluation compares models under the same lighting.

TODO: figure of the same track section in morning, afternoon and evening light.
// #figure(
//   grid(
//     columns: 3,
//     gutter: 6pt,
//     image("../figures/light_morning.jpg"),
//     image("../figures/light_afternoon.jpg"),
//     image("../figures/light_evening.jpg"),
//     [(a) Morning], [(b) Afternoon], [(c) Evening],
//   ),
//   caption: [The same section of the track under different lighting conditions.],
// ) <fig:lighting>

=== Takeover data <sec:takeover-data>
After a first model has been trained, further data can be collected where that model
actually fails. The car is driven by the model on the Autopilot Session screen
(@sec:app-session), and whenever it is about to leave the track, the person takes over
with the gamepad's steering stick and drives it back; the model resumes when the stick is
released. This follows the idea of DAgger @ross2011dagger: the new data come from the
states that the model itself visits, labelled with the person's corrections.

When logging is enabled on the Autopilot Session screen, the run is saved in the same
format as the data logger's recordings, with one additional file, `autopilotLog.txt`. It
contains one row per processed frame with the following fields:
- *Frame number.* The number of the camera frame.
- *Driver.* Who drove the frame: the model, the person, or the pause after a change of
  direction.
- *Direction.* Forward or backward.
- *Model.* The name of the active model.
- *Prediction.* The steering and throttle predicted by the model.
- *Sent command.* The command that was actually sent to the car.
- *Inference time.* The time the model needed for the frame.

The run is uploaded to the training computer like any other
recording.

Only the frames driven by the person are useful as training data. They are extracted from
the run by a script, which can also be started from the _Autopilot runs_ page of the web
application, where each takeover is shown in the playback of the run (@fig:web-takeover).
The script works in five steps:
+ *Selection.* It selects the frames marked as driven by the person and groups them into
  takeovers.
+ *Start trim.* It removes the first 0.3 s of each takeover, during which the person is
  still reacting and the car is still following the model's last command.
+ *End trim.* It removes the last 0.3 s before the stick is released, while the stick is
  returning to the centre.
+ *Direction check.* Takeovers in which the person drove against the current direction,
  for example reversing during a forward run to free the car from an obstacle, are
  discarded entirely, since they do not show how the track should be driven.
+ *Control log.* The control log of the new recording is written from
  `autopilotLog.txt` rather than taken from the phone's own control log, because the
  latter also contains the model's commands and its timestamps can lag behind the frames.

The result is a normal recording that enters the same processing
as all other data (@sec:data-processing).

=== Dataset size
TODO: fill in the number of recordings, training frames and test frames.

#figure(
  table(
    columns: (auto, auto, auto, auto),
    align: (left, right, right, right),
    table.header([*Data*], [*Recordings*], [*Training frames*], [*Test frames*]),
    [Forward], [TODO], [TODO], [TODO],
    [Backward], [TODO], [TODO], [TODO],
    [Total], [TODO], [TODO], [TODO],
  ),
  caption: [Size of the dataset.],
) <tab:dataset-size>

== Data processing <sec:data-processing>
During a recording, the phone stores every camera frame with its timestamp and logs the
steering and throttle commands and the indicator state separately, each with its own
timestamp. After recording, each frame is matched to the control command and indicator
state closest to it in time, which gives one labelled sample per frame
(@fig:labels-raw). Control values are stored in the device units of the serial protocol,
in the range $[-255, 255]$. The column names _left_ and _right_ are inherited from the
original OpenBot pipeline, which was designed for differential-drive robots; in this work
they hold the steering and the throttle respectively.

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

Takeover recordings (@sec:takeover-data) are treated differently: they are split as
sessions of their own with a test share of zero, so that all of them are used for training.
They consist of short corrections in the situations where a particular model failed, which
is precisely what the training data lack, whereas the test set should remain ordinary
driving that is comparable across all models. Keeping them in separate sessions also makes
it possible to choose which models are trained with them.

=== Processing in the web application
All of these steps are carried out from the web application (@sec:webapp) rather than from
the command line. New recordings uploaded by the phone appear on the _Inbox_ page, where
each one can be played back and faulty recordings removed before they are used
(@fig:web-visualize). The split is configured in a small form on the same page:
// Add " (@fig:web-split)" after "page" once the screenshot figure below is uncommented.
the recordings either form a new session or are added to an existing
one, a note describes the session, and the test share is set to 0.2 for ordinary
recordings or 0 for takeover recordings. A preview shows how each recording would be split
into forward and backward parts and which recordings would go to the test set, without
moving any files; the actual split then moves the recordings out of the inbox. The
_Sessions_ page lists every session with its note and its recordings, marking which ones
are in the test set and which forward and backward parts each contains (@fig:web-sessions).
When a model is trained, the sessions to use are selected on the _Train_ page, and the
training records are built from the training and test parts of exactly those sessions.

TODO: screenshot of the Inbox page with the split form (session, note, test share,
preview).
// #figure(
//   image("../figures/inbox_split_web.png", width: 95%),
//   caption: [Splitting new recordings into a session in the web application: new or
//     existing session, a note, the test share, and a preview of the split.],
// ) <fig:web-split>
