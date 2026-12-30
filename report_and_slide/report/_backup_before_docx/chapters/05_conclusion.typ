= Conclusion and Future Work <ch:conclusion>

== Conclusion
The aim of this thesis was to build an RC car that uses a smartphone as its only sensor and
computer, and that learns to drive around a track from camera images through imitation
learning. This aim was reached: the best model, CIL-Mobile-Fast, completed 56 of 60
closed-loop trials on the track, including every forward trial.

The objectives of @ch:intro were achieved as follows:
- *Vehicle platform.* A WLtoys 144001 was converted into an OpenBot-compatible car: the
  original receiver board and servo were replaced by a standalone ESC and a standard
  servo, both driven by a LilyGO T-Display-S3 with new firmware, and 3D-printed parts
  hold the phone and the board (@sec:base-car, @sec:mods, @sec:firmware).
- *Android application.* The OpenBot application was changed to control the car by
  steering and throttle, and extended with reverse driving and the Autopilot Session
  screen, which drives forward and backward with two models (@sec:android).
- *Data collection.* Driving data were recorded on an indoor track, with noise, recovery
  and takeover recordings in addition to normal driving: with 56,492 frames,
  about 32 minutes of driving (@sec:data-collection).
- *Policy learning.* Three models were trained with the turn-weighted loss:
  CIL-Mobile-Fast, PilotNet and a recurrent model with a command input, supported by a
  web application that runs the training pipeline (@sec:models, @sec:webapp).
- *Deployment and evaluation.* The models were run on the phone with TensorFlow Lite and
  evaluated on six track segments with ten trials each (@sec:deployment, @sec:res-closed).
- *Extensions.* A new application, OpenBot Pilot, runs the same driving models on LiteRT
  on the phone's CPU, GPU or NPU (@sec:pilot). A U-Net trained on automatically generated
  labels segments the floor and the lane tape, and drives an obstacle stop and a lane
  departure warning on the phone (@sec:unet, @sec:adas).

The evaluation gave three main findings. First, the simple single-frame model
CIL-Mobile-Fast drove best on the track. Second, the offline metrics did not predict the
driving result: the recurrent model was the best model offline but the weakest on the
track, with 41 of 60 trials. Third, a larger model was not better: PilotNet, with seven
times as many parameters as CIL-Mobile-Fast, completed fewer trials and was not faster on
the phone.

// TODO(user): add the main results of @ch:extensions once they are measured.

== Limitations <sec:limitations>
The results of this thesis have several limitations, which were discussed in
@sec:learning-discussion and @sec:ext-issues. Each driving model was trained only once,
so the differences between the models include the effect of the random initialisation.
Each segment was driven ten times per model, on one evening under one lighting condition,
on one indoor track. The throttle was predicted by the models, so the models also drove at
different speeds, and the distance driven before a failure and the number of collisions
were not recorded. The extensions of @ch:extensions have not yet been evaluated on the car;
the obstacle stop counts distances in rows of the mask rather than in centimetres, and its
corridor does not bend with the steering.

== Future work
Several ideas could not be carried out within the time of this thesis.

*Additional camera.* The car sees the track only through the phone's camera, which faces
the direction of forward travel. When the car reverses, the backward model therefore looks
away from the direction it drives in. A second camera, for example one facing backwards,
could give the backward model a view of where the car is going, and could also widen the
field of view for the forward model.

*GPU and NPU inference.* The original application uses TensorFlow Lite 2.4.0, and all
models of @ch:learning were run on the phone's CPU. OpenBot Pilot (@sec:pilot) can now run
them on the GPU or the NPU. Measuring the speed of each backend, and using the time it
saves for larger models or for running the driving model and the U-Net side by side, is
the next step.

*Faster recurrent model.* The recurrent model needs about 54 ms per frame because it runs
its convolutional network on all three input frames each time, so it skips about every
second camera frame. Since two of the three frames were already processed in earlier
steps, the features of each frame could be computed once and reused. This could make the
model about as fast as the single-frame models, and would show whether its slower
reaction contributes to its failures on the track.

*Driver assistance.* The obstacle stop could follow the path of the car by bending its
corridor with the steering, so that it watches the path through a turn rather than the
wall at its side. With a calibrated camera, the free floor could be measured in
centimetres and the stop threshold set from the speed of the car (@sec:ext-issues).

*Harder environments.* The models were trained and tested on one indoor track. Future work
could test them on a larger track, in other rooms, with obstacles on the track, or
outdoors, to see how well the approach generalises to new environments.
