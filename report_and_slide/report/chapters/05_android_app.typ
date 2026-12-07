#import "../figures/app_diagrams.typ": frame-history

= Software Applications <ch:app>

This chapter describes the two applications developed in this work: the Android
application that runs on the phone mounted on the car, and a web application on the
training computer that manages the recorded data, the training runs and the deployment of
models to the phone.

== Android application

=== Base: the OpenBot robot app
The Android application is a fork of the OpenBot robot app @muller2021openbot. OpenBot
already provides most of what a smartphone-driven robot needs: access to the camera,
on-device inference with TensorFlow Lite, a data logger that records camera frames together
with the control commands and the phone's sensors, support for Bluetooth gamepads, and
communication with the microcontroller over USB serial. These parts were reused with minor
changes, which allowed the work to concentrate on what this vehicle and task require.
@tab:app-changes summarises which components were reused and which were added or modified,
and @fig:app-screens (a) shows the main screen of the application.

#figure(
  placement: auto,
  table(
    columns: (auto, 1fr),
    align: left,
    table.header([*Component*], [*Status in this work*]),
    [Camera pipeline, TensorFlow Lite inference], [Reused from OpenBot],
    [Data logger (frames, controls, phone sensors)], [Reused; the indicator log is used as
      the high-level command],
    [Gamepad support], [Reused; indicator buttons toggle like a car's turn-signal stalk,
      with a third button for reverse],
    [Upload of recordings and download of models], [Reused; served by the web application
      of @sec:webapp],
    [Vehicle control and serial protocol], [Modified: steering and throttle instead of
      left and right wheel speeds (@sec:app-control)],
    [Indicator states], [Modified: a reverse state added to left, off and right],
    [Autopilot Session screen], [Added (@sec:app-session)],
    [Autopilot Memory and Autopilot Seq screens], [Added, for models that take their own
      previous outputs or a short sequence of frames as input],
  ),
  caption: [Components of the Android application reused from OpenBot and those added or
    modified in this work.],
) <tab:app-changes>

=== Features of the application <sec:app-features>
The main screen (@fig:app-screens (a)) groups the application's functions into screens.
Those used in this work are:

- *Free Roam.* Manual driving with a Bluetooth gamepad, used to test the car and the
  firmware without recording.
- *Data Collection.* Manual driving while the data logger records camera frames, the
  control commands, the indicator state and the phone's sensors (@ch:dataset). Each
  recording is compressed and uploaded to the training computer when logging stops.
  A noise function inherited from OpenBot, switched with the gamepad's _options_
  button, adds random disturbances to the steering sent to the car but not to the
  recorded command, so that the recordings contain the driver's corrections
  (@sec:data-collection).
- *Robot Info.* Shows the connection state, the robot type reported by the
  microcontroller and the commands currently sent to it.
- *Autopilot.* OpenBot's original autopilot, which drives with a single-frame model.
- *Autopilot Memory* and *Autopilot Seq.* Drive with a model that also receives its own
  previous outputs, or a short sequence of frames (@sec:app-seq).
- *Autopilot Session.* Autonomous runs in both directions with two models, takeover by the
  person and logging for the evaluation (@sec:app-session).
- *Model Management.* Lists the models on the phone. Models published on the training
  computer are downloaded automatically: the phone finds the training computer on the local
  network by its advertised service (`_openbot-server._tcp`) and downloads every model it
  does not yet have, or that has changed.

OpenBot's other screens, such as object tracking and point-goal navigation, remain in the
application but are not used in this work.

=== Ackermann control <sec:app-control>
OpenBot was designed for differential-drive robots, which steer by driving their left and
right wheels at different speeds; its control commands are therefore pairs of left and
right wheel speeds. The car used in this work has Ackermann steering, with a steering servo
and a single drive motor (@ch:hardware), so the application's control command was changed
to a pair of steering and throttle values. Both are expressed in device units in the range
$[-255, 255]$: positive steering turns right and positive throttle drives forward. They are
sent to the microcontroller as the message `c<steering>,<throttle>` (@sec:app-serial).

Several parts reused from OpenBot, including its phone and web controllers and its object
tracker, still produce a normalised left/right pair $(l, r) in [-1, 1]^2$. These are
converted at a single point in the code,

$ s = (l - r) / 2 dot 255, quad t = (l + r) / 2 dot 255, $

where $s$ is the steering and $t$ the throttle, so the rest of the reused code did not need
to change. The driving models of this work output the steering and the throttle directly.

The indicator state, which in OpenBot only drives the turn-signal LEDs, has four values in
this work: $-1$ (left), $0$ (off), $1$ (right) and $2$ (reverse). It is sent to the
microcontroller, whose display shows the turn signals and the reverse light, and it is also
the high-level command given to the driving models (@ch:training).

=== Communication with the microcontroller <sec:app-serial>
The phone is connected to the microcontroller with a USB-C cable and acts as the USB host.
When the board is attached, Android asks the user once for permission to access it, after
which the application opens it as a serial port at 115200 baud (8 data bits, no parity,
one stop bit) using OpenBot's USB serial library. All messages are the text lines of
@tab:protocol, and they are sent on three occasions:

- *Drive commands* (`c<steering>,<throttle>`) are sent each time a new command is
  produced: on every processed frame while a model drives, and on every input from the
  gamepad during manual driving.
- *Indicator messages* (`i...`) are sent only when the indicator state changes.
- *Heartbeats* (`h750`) are sent every 250 ms by a timer, independently of the screen in
  use. The firmware stops the car if no heartbeat arrives within 750 ms (@sec:fw-protocol),
  so the car stops if the application crashes, the phone is disconnected or the cable is
  loose, even when no drive command is pending.

In addition, the Robot Info screen sends the feature request `f`, and the board's reply
identifies the robot type that the screen displays.

=== Autopilot pipeline <sec:app-pipeline>
All autopilot screens process the camera images in the same way. The
camera delivers frames through Android's CameraX library at about 30 frames per second. For
each frame:

+ *Frame selection.* Inference runs on a separate background thread. If the previous
  inference has not finished when a frame arrives, the frame is skipped, so the
  inference rate adapts to the speed of the phone and the commands are never delayed by
  a queue of old frames.
+ *Preprocessing.* The upper third of the frame (240 of 720 rows), which shows mostly the
  room above the track, is cropped away, and the rest is scaled to the model's input size
  of 256 × 96 pixels. This is the same crop and size that the data logger uses to store
  the training frames, so the model sees the same images on the phone as in training.
+ *Inference.* The image is passed to the TensorFlow Lite model together with the
  current indicator state as the command input. The model outputs the steering and the
  throttle in $[-1, 1]$, which are multiplied by 255 to obtain device units.
+ *Command.* Depending on the screen and its settings, the throttle may be replaced or
  limited (@sec:app-session), and the command is sent to the microcontroller as a
  `c<steering>,<throttle>` message (@sec:app-serial).

The screen shows the current inference rate, so that the effective control frequency is
visible while driving.

=== Autopilot Session screen <sec:app-session>
The Autopilot Session screen (@fig:app-screens (b)) runs a complete autonomous run on a
track that is driven in both directions. It works as follows:
- *Two models.* One model is selected for driving forward and one for driving backward.
  Both are loaded when the screen opens, so that switching between them is immediate,
  but only the active one is evaluated on each camera frame.
- *Direction by indicator.* The active model is chosen by the indicator: in the reverse
  state the backward model drives, otherwise the forward model. The indicator can be
  changed with the on-screen direction button, with the gamepad or from a remote
  controller, and its value is also the command input of the active model, exactly as it
  was logged during data collection.
- *Change of direction.* On every change of direction the car stops for 0.5 s before the
  other model takes over.
- *Throttle sign.* The throttle is constrained to be non-negative when driving forward
  and non-positive when driving backward. This is necessary because some models have a
  linear throttle output, and with the ESC in forward/reverse mode a small throttle of
  the wrong sign would reverse the car in the middle of a run. The direction is therefore
  decided by the indicator, and the model only decides the speed.

Three throttle modes can be selected:
- *Model.* The model controls both the steering and the throttle.
- *Fixed.* Every model drives at the same constant speed, adjustable from the gamepad,
  so that runs with different models compare their steering alone.
- *Manual.* The person holding the gamepad controls the throttle while the model steers.

In every mode, moving the gamepad's steering stick while the
autopilot is active hands control to the person; the models resume driving 0.3 s after the
stick has returned to the centre. In the Model and Fixed modes, the gamepad's throttle also
hands control to the person, whereas in the Manual mode the throttle belongs to the person
anyway, so only the steering does. @lst:takeover shows this logic: the gamepad input is
stored for every event, and as long as the takeover lasts, the driving step sends it to the
car on every frame instead of the model's output.

#figure(
  ```java
  @Override
  protected void handleJoystickControl(Control control) {
    if (binding == null || !binding.autoSwitch.isChecked()) {
      super.handleJoystickControl(control);  // autopilot off: drive
      return;
    }
    humanControl = control;
    final boolean takesOver =
        control.getSteering() != 0
            || (throttleMode != ThrottleMode.MANUAL
                && control.getThrottle() != 0);
    if (takesOver) {
      humanUntilMs = Long.MAX_VALUE;         // until the stick is released
      super.handleJoystickControl(control);  // at once, not next frame
    } else if (humanUntilMs == Long.MAX_VALUE) {
      // the models resume TAKEOVER_RELEASE_MS (300 ms) after the release
      humanUntilMs = SystemClock.elapsedRealtime() + TAKEOVER_RELEASE_MS;
    }
  }

  private boolean isTakenOver() {
    return SystemClock.elapsedRealtime() < humanUntilMs;
  }
  ```,
  caption: [Takeover by the person on the Autopilot Session screen
    (`AutopilotSessionFragment`, comments shortened).],
) <lst:takeover>

When logging is enabled, the run is recorded in the same format as the data logger's
recordings, so that the training pipeline can read it. In addition, a log is written with
one row per processed frame, stating who drove it (the model, the person during a
takeover, or the pause after a change of direction) together with the model's prediction.
These logs are used in the evaluation of @ch:results, and the segments driven by the
person can be extracted as new training data.

=== Sequence models <sec:app-seq>
OpenBot's autopilot passes a single camera frame to the model. The recurrent model of
@sec:rnn instead takes three frames, $(bold(I)_(t-6), bold(I)_(t-3), bold(I)_t)$, stacked
along the colour channels into one input with nine channels instead of three. The
application therefore treats such models as a separate model type and runs them in two
places: the Autopilot Seq screen, which drives with a single sequence model and was used to
test these models on the track, and the Autopilot Session screen (@sec:app-session), where
a sequence model can be selected for either direction.

The main requirement is that the model sees frames spaced in time as they were during
training. The training frames were recorded at 30 frames per second, so the offsets of 0,
3 and 6 frames correspond to ages of 0, 100 and 200 ms. On the phone, however, a new
inference starts only when the previous one has finished (@sec:app-pipeline), so the frames
on which successive inferences run are separated by the inference time rather than by
33 ms. A stack built from the last three processed frames would therefore show the model
more apparent motion than it was trained on. Instead, every camera frame is written,
together with its timestamp, into a _frame history_: a ring buffer of the most recent frames
that is filled on the camera thread, independently of the inference. When the model runs,
the frame whose age is closest to each required age is taken from the history
(@fig:frame-history). If the history does not yet reach back far enough, as directly after
the screen is opened, the oldest available frame is repeated, so that the model sees a
stationary car, as at the start of a recording.

#figure(
  frame-history,
  caption: [Frame history of a sequence model. Every camera frame is recorded, but
    inference runs only on some of them (dots). The latest inference takes the frames
    closest to the ages used in training (shaded), not the frames of the previous
    inferences.],
) <fig:frame-history>

The number of frames is read from the shape of the model's input, but the offsets are not
stored in the TensorFlow Lite file. They are therefore written into the model's file name as
a tag such as `_seq0-3-6` during training, kept when the model is published from the web
application (@sec:webapp), and read by the application when the model is loaded. The frames
are packed into the input in the same channel order as in training: for each pixel, the three
colour values of the oldest frame first and those of the current frame last. An incorrect
order would not cause an error, since the model would still produce plausible outputs, but
it would no longer receive the motion it was trained on.

On the Autopilot Session screen, each direction that uses a sequence model has its own frame
history, and every camera frame is added to both. The history is not cleared when the
direction changes: the 0.5 s stop is longer than the 200 ms covered by the stack, so the
first stack after the stop contains only frames of the stationary car.

#figure(
  placement: auto,
  grid(
    columns: (32%, 32%),
    gutter: 24pt,
    image("../figures/OpenBot_mainscreen.jpg"),
    image("../figures/autopilot_session_screen.jpg"),
    [(a) Main screen], [(b) Autopilot Session],
  ),
  caption: [The Android application. (a) The main screen, with the screens added in this
    work (Autopilot Seq, Autopilot Memory and Autopilot Session) next to those reused from
    OpenBot. (b) The Autopilot Session screen with a forward and a backward model selected;
    the label at the top shows the current direction and command.],
) <fig:app-screens>

=== Development environment and build <sec:app-build>
The application is written almost entirely in Java (139 source files, one in Kotlin) and is
built with Gradle. The `android/` directory of the repository is a single Gradle project
that contains two applications, the robot application used in this work and OpenBot's
separate controller application, together with a shared library. The main versions are
given in @tab:app-build.

#figure(
  table(
    columns: (auto, auto),
    align: left,
    table.header([*Component*], [*Version*]),
    [Java Development Kit (JDK)], [17],
    [Gradle (wrapper)], [7.6.6],
    [Android Gradle Plugin], [7.4.2],
    [Kotlin], [1.8.0],
    [Compile SDK / target SDK / minimum SDK], [API level 33 / 32 / 21],
    [TensorFlow Lite (with GPU delegate)], [2.4.0],
    [CameraX], [1.0.0],
  ),
  caption: [Build environment of the Android application.],
) <tab:app-build>

The JDK version is fixed by the project: the Java and Kotlin sources are compiled for Java
17, and Gradle 7.6 cannot run on newer JDKs. On the development computer, whose default
JDK is newer, Gradle fails with the error "Unsupported class file major version 71", so
JDK 17 is selected explicitly before building by setting the `JAVA_HOME` environment
variable to its installation directory.

The application can be built in two ways:
- *Android Studio.* The `android/` directory is opened as a project and the `robot` run
  configuration is selected; Android Studio builds the application and installs it on a
  phone connected over USB.
- *Command line.* Inside `android/`, the command `./gradlew :robot:assembleDebug` builds
  the robot application alone and writes the installable package to
  `robot/build/outputs/apk/debug/robot-debug.apk`, which is then installed on the phone.
  `./gradlew checkStyle` verifies that the Java code follows the formatting of
  google-java-format, which the OpenBot project uses, and `./gradlew applyStyle` applies
  it.

== Web application for data and training <sec:webapp>
Training a driving model involves many repeated steps: copying recordings from the phone,
splitting them into forward and backward data, building the training records, running the
training, inspecting the results and copying the selected model back to the phone.
Performing these steps by hand from the command line was slow and error-prone, so a web
application was developed on the training computer to perform them from a browser. It does
not implement any new processing of its own: each action runs the same command-line
scripts that are described in @ch:dataset and @ch:training, as a separate background process, so that a
training run continues even if the web server is restarted.

The application is organised into the following pages:

- *Inbox.* Recordings uploaded by the phone arrive here. Each recording can be played back
  frame by frame together with its steering, throttle and command (@fig:web-visualize),
  which makes it possible to discard faulty recordings before they are used for training.
  From this page the recordings are split into a new session.
- *Sessions.* Lists every session with its recordings, their assignment to the training or
  test set and their forward and backward parts (@fig:web-sessions).
- *Train.* Selects the direction, the sessions, the model and its options, and shows the
  exact command that will be run. Training runs are queued and executed one at a time on
  the GPU, with the loss curves updated live.
- *Models.* Shows the metrics, loss curves and evaluation plots of each trained model, and
  publishes a selected checkpoint to the phone, from which the Android application
  downloads it (@fig:web-models).
- *Autopilot runs.* Receives the logs of the Autopilot Session screen, reports the number
  of takeovers per minute for each model, and extracts the person's takeovers as new
  recordings. Each run can be played back with the model's predictions next to the
  commands that were sent to the car, with the takeovers marked (@fig:web-takeover).

=== Implementation <sec:webapp-impl>
The web application extends OpenBot's existing training server in the `policy/` part of
the repository and runs in the same Conda environment as the training (Python 3.9,
TensorFlow 2.9). It is started with `python -m openbot.server` and listens on port 8000.
It consists of the following parts:

- *Server.* The server is written in Python with aiohttp, an asynchronous web framework,
  so that long operations such as reading a large session do not block other requests.
  It provides a JSON interface for the pages, serves the recorded images and the model
  files, and receives the uploads of the phone. As in OpenBot, the server announces itself
  on the local network with Zeroconf, so that the Android application finds it without
  entering an address.
- *Pages.* The pages are written in plain JavaScript as ES modules, without a framework
  and without a build step, so that a change to a page takes effect on the next reload of
  the browser. The charts, such as the steering and throttle of a recording or the loss
  curves of a training run, are drawn on an HTML canvas by a small module of the
  application.
- *Jobs.* Every action that changes data or trains a model starts the corresponding
  script as a separate process in its own session. Its output is written to a log file,
  and its state is kept in a file, so that the server can be restarted, for example after
  a change to its code, without stopping a running training; after the restart it finds
  the job again. Training runs and the actual split of the inbox are executed one at a
  time from a queue, since the computer has a single GPU, while previews and reports start
  immediately.
- *Data.* The application keeps no database. It reads the recordings, sessions and models
  directly from the folders that the scripts use, so that the application and the
  command-line scripts always see the same data.

#figure(
  image("../figures/data_visualize_web.png", width: 95%),
  caption: [Playback of a recording in the web application: the camera frame, the steering
    and throttle at that moment, the command, and the steering and throttle over the whole
    recording.],
  placement: auto,
) <fig:web-visualize>

#figure(
  image("../figures/data_train_test_web.png", width: 95%),
  caption: [A session in the web application: each recording with its assignment to the
    training or test set and the forward runs it contains.],
  placement: auto,
) <fig:web-sessions>

#figure(
  image("../figures/training_model_web.png", width: 95%),
  caption: [A trained model in the web application: publishing it to the phone, its
    metrics, its training curves and its evaluation on the test set.],
  placement: auto,
) <fig:web-models>

#figure(
  image("../figures/takeover_screen.png", width: 95%),
  caption: [Playback of an autopilot run in the web application. Solid lines are the
    steering and throttle sent to the car and dashed lines the model's predictions; the
    shaded interval is a takeover, in which the person drove.],
  placement: auto,
) <fig:web-takeover>
