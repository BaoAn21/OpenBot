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
  hold the phone and the board (@ch:hardware, @ch:firmware).
- *Android application.* The OpenBot application was changed to control the car by
  steering and throttle, and extended with reverse driving and the Autopilot Session
  screen, which drives forward and backward with two models (@ch:app).
- *Data collection.* Driving data were recorded on an indoor track, with noise, recovery
  and takeover recordings in addition to normal driving: with 56,492 frames,
  about 32 minutes of driving (@ch:dataset).
- *Policy learning.* Three models were trained with the turn-weighted loss:
  CIL-Mobile-Fast, PilotNet and a recurrent model with a command input, supported by a
  web application that runs the training pipeline (@ch:training).
- *Deployment and evaluation.* The models were run on the phone with TensorFlow Lite and
  evaluated on six track segments with ten trials each (@ch:results).

The evaluation gave three main findings. First, the simple single-frame model
CIL-Mobile-Fast drove best on the track. Second, the offline metrics did not predict the
driving result: the recurrent model was the best model offline but the weakest on the
track, with 41 of 60 trials. Third, a larger model was not better: PilotNet, with seven
times as many parameters as CIL-Mobile-Fast, completed fewer trials and was not faster on
the phone.

== Future work
Several ideas could not be carried out within the time of this thesis.

*Additional camera.* The car sees the track only through the phone's camera, which faces
the direction of forward travel. When the car reverses, the backward model therefore looks
away from the direction it drives in. A second camera, for example one facing backwards,
could give the backward model a view of where the car is going, and could also widen the
field of view for the forward model.

*Newer TensorFlow Lite version.* The application uses TensorFlow Lite 2.4.0, and all
models in this work were run on the phone's CPU. Upgrading the application to a newer
version could make it easier to use the GPU and the NPU of modern phones, which could
speed up inference and allow larger models.

*Faster recurrent model.* The recurrent model needs about 54 ms per frame because it runs
its convolutional network on all three input frames each time, so it skips about every
second camera frame. Since two of the three frames were already processed in earlier
steps, the features of each frame could be computed once and reused. This could make the
model about as fast as the single-frame models, and would show whether its slower
reaction contributes to its failures on the track.

*Harder environments.* The models were trained and tested on one indoor track. Future work
could test them on a larger track, in other rooms, with obstacles on the track, or
outdoors, to see how well the approach generalises to new environments.
