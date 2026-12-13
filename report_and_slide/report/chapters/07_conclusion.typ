#import "../template.typ": ai-added, ai-inline, docx-note

= Conclusions and Future Work <ch:conclusion>

This chapter summarises the thesis. @sec:thesis-summary reviews how the objectives were
achieved, @sec:rq-answers answers the research questions of @sec:problem, @sec:limitations
states the limitations of the work, and @sec:future outlines directions for future work.

== Summary of the Thesis <sec:thesis-summary>
The aim of this thesis was to build an RC car that uses a smartphone as its only sensor and
computer, and that learns to drive around a track from camera images through imitation
learning. This aim was reached: the best model, CIL-Mobile-Fast, completed 56 of 60
closed-loop trials on the track, including every forward trial. In addition, the same camera
was used for an obstacle detection and a lane departure warning, which stopped or warned the
car in all of their trials.

The objectives of @sec:objectives were achieved as follows:

- *Vehicle platform.* A WLtoys 144001 was converted into an OpenBot-compatible car: the
  original receiver board and servo were replaced by a standalone ESC and a standard servo,
  both driven by a LilyGO T-Display-S3 with new firmware, and 3D-printed parts hold the
  phone and the board (@sec:hardware and @sec:firmware).
- *Android application.* The OpenBot application was changed to control the car by
  steering and throttle, and extended with reverse driving, the Autopilot Session screen,
  which drives forward and backward with two models, and support for sequence models
  (@sec:android).
- *Data collection.* Driving data were recorded on an indoor track, with noise, recovery and
  takeover recordings in addition to normal driving: 56,492 frames, about 32 minutes of
  driving (@sec:data-collection and @sec:dataset-size).
- *Policy learning.* Three models were trained with the turn-weighted loss:
  CIL-Mobile-Fast, PilotNet and a recurrent model with a command input, supported by a web
  application that runs the training pipeline (@sec:webapp and @sec:models to
  @sec:training-setup).
- *Deployment and evaluation.* The models were run on the phone with TensorFlow Lite and
  evaluated offline and on six track segments with ten trials each (@ch:evaluation).
- *Extensions.* A U-Net trained on automatically generated labels drives an obstacle
  detection and a lane departure warning from the phone's single camera (@ch:extensions).
  It reaches a mean IoU of 0.852 against the automatic labels and needs 14.1 ms per frame on
  the phone's GPU. On the car, the obstacle detection braked for the obstacle in all 20
  trials, with the room light on and off, and the lane departure warning warned for the
  correct side in all ten trials.

The platform is inexpensive to reproduce. Without the smartphone, its parts cost 2,970,000
VND (@tab:bom), about \$114, while the platforms of @tab:cost with their own onboard computer
cost \$250 to about \$770. A phone that the user already owns, or an old one, provides the
camera, the computer and the WiFi. The source code is available as a fork of OpenBot
(@sec:platform-intro), and the web application runs the whole pipeline from the recordings to
a model on the phone (@sec:webapp), so that the car can be rebuilt and trained without
writing code.

== Answers to the Research Questions <sec:rq-answers>
*RQ1 – Feasibility.* Yes. With about half an hour of demonstrations, enriched with
noise-injected, recovery and takeover data, a smartphone-only RC car with Ackermann steering
completed all 40 forward trials, including both junction turns, and 16 of 20 reversing
trials with the CIL-Mobile-Fast model, which needs 4.8 ms per frame on the phone's CPU and
processes every camera frame. In the morning, under daylight, the right turn into branch A
was harder for all models, with six or seven of ten successful trials.

*RQ2 – Temporal context.* Not clearly on this platform. The recurrent model, which sees
three frames spanning 200 ms, was the best model on every offline metric and completed 50 of
60 trials on the track, close to the 56 of CIL-Mobile-Fast; only its lower success in forward
driving (34 against 40 of 40 trials) is statistically significant. It needs 12.0 ms per
frame, about 2.5 times as long as CIL-Mobile-Fast, but still processes every camera frame.

*RQ3 – Evaluation.* No. The offline metrics did not predict the closed-loop ranking: the
model that was best offline was not the best on the track. This agrees with the
observations of OpenBot and of Codevilla et al., and it shows that a driving policy must be
evaluated in closed loop.

*RQ4 – Single-camera driver assistance.* Yes, under the tested conditions. The U-Net
reached a mean IoU of 0.852 against the automatic labels and needs 14.1 ms per frame on the
phone's GPU. On the car, the obstacle detection braked in all 20 trials, with the room light
on and off, including a bag that never appeared in the training data, and the lane departure
warning warned for the correct side in all ten trials. At a high speed, the car still touched
the obstacle, since the stop threshold does not depend on the speed.

In addition, a larger model was not better: PilotNet, with seven times as many parameters
as CIL-Mobile-Fast, completed fewer trials and was slower on the phone.

== Limitations <sec:limitations>
The conclusions are subject to the limitations of the evaluation discussed in
@sec:threats: each model was trained once, each segment was driven ten times at night
and ten times in the morning, the models drove at their own predicted speeds, and all experiments
took place on one indoor track with one car and one phone. The models also did not learn to
vary the throttle beyond its average (@sec:offline-compare), so their speed control is
limited. On the platform side, the end-to-end latency from a camera frame to the steering
command at the servo, the delay of the serial link and the time the car needs to stop when
the link to the phone is lost were not measured; the firmware's heartbeat timeout
(@sec:fw-failsafe) only gives the upper limit after which it stops the motor.

The extensions of @ch:extensions were tested on the car in only 30 trials, with two large
obstacles, and a small, low obstacle was missed in a further test (@sec:ext-issues). The
obstacle detection stops the car even where steering past the obstacle would be enough, and
it measures the free floor in rows of the image rather than in centimetres, since the camera
has not been calibrated; at a high speed, the car still touched the obstacle before it
stopped.

== Future Work <sec:future>
Several ideas could not be carried out within the time of this thesis.

- *Additional camera.* The car sees the track only through the phone's camera, which faces
  the direction of forward travel. When the car reverses, the backward model therefore looks
  away from the direction it drives in. A second camera, for example one facing backwards,
  could give the backward model a view of where the car is going, and could also widen the
  field of view for the forward model.
- *More robust evaluation.* Training each model several times with different
  random seeds, driving more trials under several lighting conditions, using the Fixed
  throttle mode to compare steering alone, and recording the distance between failures and
  the takeovers per minute would make the comparison of the models more reliable.
- *Ablation study.* Training the models with and without the turn-weighted loss, with and
  without the noise, recovery and takeover recordings, and with different numbers and
  spacings of the frames of the recurrent model would show how much each design choice
  contributes.
- *Failure analysis.* The camera frames logged at each failure could be inspected, and a
  saliency method such as the one used for PilotNet @bojarski2017explaining could show which
  parts of the image the models attend to when they fail.
- *Driver assistance.* The obstacle detection could follow the path of the car by bending
  its corridor with the steering, so that it watches the path through a turn rather than the
  wall at its side. With a calibrated camera, the free floor could be measured in
  centimetres and the stop threshold set from the speed of the car (@sec:ext-issues).
- *Harder environments.* The models were trained and tested on one indoor track. Future
  work could test them on a larger track, in other rooms, or outdoors, to see how well the approach generalises to new environments.

