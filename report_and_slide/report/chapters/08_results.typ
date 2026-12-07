= Experiments and Results <ch:results>

This chapter evaluates the three driving models of @ch:training, CIL-Mobile-Fast,
PilotNet and the recurrent model, offline on the recorded test data and closed loop on the
track. @sec:eval-method describes how the models were trained and evaluated. Each of the
following three sections presents the results of one model: its training, its offline
metrics, its predictions on test frames, its closed-loop results on the track and its
inference speed. @sec:res-compare then compares the three models, and the chapter ends
with a discussion. The closed-loop evaluation follows the protocol of OpenBot
@muller2021openbot, adapted to the track and manoeuvres of this work.

== Evaluation method <sec:eval-method>

=== Trained models
Five models were trained on the whole dataset of @tab:dataset-size: the three forward
models, CIL-Mobile-Fast, PilotNet and the recurrent model, on the forward data of
sessions 15 to 33, which hold all forward recordings, and the two backward models,
CIL-Mobile-Fast and the recurrent model, on the backward data of the ten sessions that
contain reversing (15, 23, 25 to 27, 32 and 34 to 37). PilotNet was trained for forward
driving only. All models of a driving direction therefore share the same training data
and the same test split, 6,000 frames forward and 4,224 backward, and were trained with
the same loss (@sec:loss) and settings (@sec:training-setup). Each model was trained once,
and the checkpoint with the lowest validation loss was kept and deployed on the phone.

For every model, the training and validation loss and the two steering metrics defined
below were recorded after every epoch. They are shown in one figure per model, with one
row per driving direction: the loss (`loss` on the training data, `val_loss` on the
validation data), the steering within 0.1 (`angle_metric`, `val_angle_metric`) and the
steering direction (`direction_metric`, `val_direction_metric`).

=== Offline metrics <sec:offline-eval>
Each model is evaluated on the test split of the dataset (@ch:dataset), which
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

The OpenBot paper describes the last two metrics in words only; @eq:angle-metric and
@eq:direction-metric, including the condition $|hat(s)_i| < 0.1$ of the direction metric,
follow its open-source implementation @muller2021openbot. Because OpenBot's robot is driven
by a left and a right wheel speed, its implementation first computes a steering value as the
difference of the right and the left wheel speed. The car of this work predicts the steering
directly, so the metrics are computed on the steering output of the model. The
implementation is given in @lst:metrics of @sec:app-code-metrics.

OpenBot reports that these metrics are more
reliable than the validation loss, but that their correlation with the final driving
performance is still weak @muller2021openbot. Offline results are therefore reported for
completeness, and the comparison of the models rests on the closed-loop evaluation.
Because the checkpoint is selected by the validation loss (@sec:training-setup), it is not
necessarily the checkpoint with the best metrics. The checkpoint is also not selected by
these metrics, since the direction metric counts a predicted steering within 0.1 of zero
as the right direction whatever the target, so that a model that has not yet learned to
steer and predicts values close to zero scores high on it.

The predictions of each model are also shown on 20 frames drawn at random from the test
split. The frames are drawn with a fixed random seed, so all models of a driving direction
are shown on the same frames. Each frame carries two arrows, the recorded control in green
and the predicted control in orange; the tilt of an arrow shows the steering and its length
the throttle. The title of a frame is red when the predicted steering points the wrong way,
that is, when it is at least 0.1 away from zero and its sign differs from that of the
target.

=== Closed-loop protocol <sec:closed-loop>
OpenBot evaluates its driving policies at a T-junction: one trial consists of six segments,
two straights, two left turns and two right turns, and each policy is evaluated over three
trials @muller2021openbot. The evaluation in this work follows the same idea, with
segments taken from the manoeuvres of this work (@fig:track-paths). Six segments are
defined, numbered S1 to S6 and listed in @tab:segments, which together cover every
manoeuvre of the dataset: driving straight along the corridor in both directions, the right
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

Instead of three trials of all six segments, each segment was driven ten times by each
model, so that every model was evaluated on ten trials per segment. The command of a
segment is set before its start. CIL-Mobile-Fast and the recurrent model are evaluated as
pairs of a forward and a backward model of the same architecture on the Autopilot Session
screen (@sec:app-session), on all six segments. PilotNet was trained for forward driving
only (@sec:pilotnet) and is therefore evaluated on the four forward segments S1 to S4.

All trials were run with the same phone and car, in the _model_ throttle mode of the
Autopilot Session screen, in which the car drives at the throttle predicted by the model.
The models therefore differ not only in their steering but also in the speed at which they
drive. Every run was recorded with the screen's logging enabled.

TODO: confirm the start and end positions of each segment, and that all trials were driven
on the evening of 7 December 2026 under room lighting, as the logged runs were.

OpenBot reports four metrics per policy: the success rate, the distance driven before a
failure, the number of collisions and the inference speed @muller2021openbot. In this work,
the success of each trial and the inference speed are measured, while the distance driven
and the number of collisions were not recorded; instead, the cause of every failure was
noted.

- *Success.* A binary value per trial, indicating whether the segment was completed. On
  the straight segments, a trial fails as soon as the car runs over the boundary tape of
  the corridor, even when it returns to the corridor afterwards. In a turn, a trial fails
  when the car collides with an obstacle. TODO: the failure criterion while reversing. The
  success rate of a segment is the number of successful trials out of ten.
- *Inference speed.* For every processed frame, the Autopilot Session screen logs the time
  taken by the model, which includes the conversion of the camera image into the model's
  input and the TensorFlow Lite call, and for the recurrent model also the assembly of its
  three input frames from the frame history (@sec:app-seq). As in OpenBot, the inference
  speed in frames per second (FPS) is computed from the average inference time per frame
  @muller2021openbot. In addition, the rate at which frames were actually processed is
  computed from the timestamps of consecutive frames in the log, since a new camera frame
  is only processed once the inference of the previous one has finished. The values are
  computed from all frames driven by each model in the logged runs of the evaluation
  evening, between 2,493 and 3,522 frames per forward model.

== CIL-Mobile-Fast <sec:res-cil>

=== Training
The training curves of the forward and the backward CIL-Mobile-Fast model are shown in
@fig:curves-cil. Early stopping ended training after 63 epochs for the forward model and
after 72 epochs for the backward model; the kept checkpoints are from epochs 43 and 52. In
both runs, the training loss decreases steadily until the end of training, whereas the
validation loss decreases only during the first 10 to 30 epochs and then stays at about the
same level. At the kept checkpoint, the training and validation loss are 0.046 and 0.080
for the forward model and 0.059 and 0.128 for the backward model. In the 20 epochs that
followed before early stopping, the training loss decreased further, to 0.038 and 0.048,
while the validation loss did not improve. The validation loss fluctuates strongly from
epoch to epoch, most of all for the backward model, whose validation loss varies between
about 0.13 and 0.27 after epoch 10.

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
  caption: [Training curves of CIL-Mobile-Fast, forward model (top) and backward model
    (bottom), on the training data and the validation data (`val_`) per epoch. Training
    stopped 20 epochs after the lowest validation loss, which is the checkpoint that was
    kept.],
) <fig:curves-cil>

=== Offline results
On the test split, the forward model predicts 37.6 % of the frames within 0.1 of the target
steering and 73.3 % in the right direction, with a steering MAE of 0.197 and a throttle MAE
of 0.161. The backward model reaches 40.9 % and 75.1 %, with a steering MAE of 0.216 and a
throttle MAE of 0.142. At the kept checkpoint, the forward model predicts 48.7 % of the
training frames within 0.1 of the target, against 37.6 % of the validation frames; for the
backward model the two values are almost equal, 41.3 % and 40.9 %. The validation steering
within 0.1 continued to rise after the kept epoch: for the forward model, it is 43.4 % at
the last epoch 63, and for the backward model it reaches 45.2 % at epoch 67.

The predictions of the forward model on 20 random test frames are shown in
@fig:samples-cil-fwd, and those of the backward model in @fig:samples-cil-bwd of
@ch:appendix-eval. The model predicts the wrong direction on three of the 20 frames in each
driving direction. In all six, the target steering is zero: the driver drove straight,
while the model steered. On frame \#1049, recorded with command 0, the forward model steers
to the left by −0.10; on frame \#5819, recorded with the right-turn command while the
driver was still driving straight, it already steers to the right by 0.35. Where the driver
steered, the model often steered less: on frame \#98 the target is −0.51 and the prediction
−0.04, and on frame \#3260 the target is 0.50 and the prediction −0.03.

#figure(
  image("../figures/cil_fwd_eval_samples.png", width: 100%),
  caption: [Predictions of the forward CIL-Mobile-Fast model on 20 random frames of the
    forward test split. Green: recorded control; orange: predicted control. The arrow's
    tilt is the steering and its length the throttle. Above each frame are its index in the
    test split, its command, and the recorded (`true`) and predicted (`pred`) steering `s`
    and throttle `t`; a red title marks a steering prediction in the wrong direction.],
) <fig:samples-cil-fwd>

=== Closed-loop results
CIL-Mobile-Fast completed all 40 forward trials: both straights, S1 and S2, the right turn
into branch A (S3) and the left turn into branch B (S4) succeeded in ten out of ten trials.
Backward, it completed eight out of ten trials out of each branch (S5 and S6), 16 out of 20
in total. Over all six segments, it succeeded in 56 of 60 trials (93.3 %).

In addition to these trials, the pair of CIL-Mobile-Fast models drove a continuous logged
run of 144 s on the evening of the evaluation, in which the commands were changed while
the car was driving. The run consisted of nine cycles of a left turn into branch B,
reversing out of it, a right turn into branch A and reversing out of it, with the corridor
driven in between: nine left turns, nine right turns and eighteen reversing manoeuvres. The
operator took over once, for 0.9 s, during the sixteenth of the eighteen reversing
manoeuvres; the forward model drove all turns and straights without a takeover.

On the phone, the forward model needs 20.1 ms per frame on average (median 19.8 ms, 95th
percentile 25.3 ms), which corresponds to 49.7 FPS, and the backward model 20.0 ms. The
model processed 29.4 frames per second; only about 2 % of the camera frames arrived while
it was still busy with the previous frame and were skipped.

== PilotNet <sec:res-pilotnet>

=== Training
The training curves of PilotNet are shown in @fig:curves-pilotnet. Early stopping ended
training after 79 epochs, and the kept checkpoint is from epoch 59. As for the other models,
the training loss decreases steadily until the end of training, whereas the validation loss
decreases quickly during the first ten epochs and then only slowly, varying between 0.085
and 0.115 after epoch 10.
At the kept checkpoint, the training and validation loss are 0.014 and 0.085, and in the
following 20 epochs the training loss decreased further, to 0.010.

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
  caption: [Training curves of PilotNet (forward model only), on the training data and
    the validation data (`val_`) per epoch.],
) <fig:curves-pilotnet>

PilotNet stands out by the gap between its training and validation results. At the kept
checkpoint, its validation loss is six times its training loss, against 1.6 to 2.2 times
for the other four models, and the same holds for the steering within 0.1: PilotNet predicts
74.7 % of the training frames within 0.1 of the target steering, but only 34.9 % of the
validation frames, a gap that is clearly visible in @fig:curves-pilotnet (b). PilotNet thus
fits the training frames much more closely than the other models without predicting the
unseen frames any better, that is, it overfits the training data more strongly. It has
seven times as many parameters as CIL-Mobile-Fast (@tab:model-compare), 97 % of them in its
first fully connected layer, and uses no dropout (@sec:pilotnet). Because the kept
checkpoint is the one with the lowest validation loss, the deployed PilotNet model is
nevertheless the least overfitted checkpoint of the run, and its validation loss of 0.085
is close to the 0.080 of CIL-Mobile-Fast.

=== Offline results
On the forward test split, PilotNet predicts 34.9 % of the frames within 0.1 of the target
steering and 71.2 % in the right direction, with a steering MAE of 0.208 and a throttle MAE
of 0.155. The validation steering within 0.1 continued to rise after the kept epoch, to
40.0 % at the last epoch 79. The predicted throttle stays between 0.29 and 0.70 on 90 % of
the forward test frames, whatever the target.

The predictions of PilotNet on the same 20 forward frames as for CIL-Mobile-Fast are shown
in @fig:samples-pilotnet-fwd. PilotNet predicts the wrong direction on five of them. On
four of these, the target steering is zero; on frame \#1049 PilotNet steers to the left by
−0.25 and on frame \#5819 to the right by 0.30. On the fifth, frame \#4871, recorded with
the right-turn command, the driver steered to the right by 0.26 while PilotNet steered to
the left by −0.27. PilotNet also often steered less than the driver: on frame \#98 it
predicts 0.05 for a target of −0.51, and on frame \#3260 0.28 for a target of 0.50.

#figure(
  image("../figures/pilotnet_fwd_eval_samples.png", width: 100%),
  caption: [Predictions of PilotNet on the same 20 forward test frames as
    @fig:samples-cil-fwd, drawn in the same way.],
) <fig:samples-pilotnet-fwd>

=== Closed-loop results
PilotNet completed all ten trials of the straight S1 and of both turns, S3 and S4, but
only three of the ten trials of the straight S2, driving down the corridor towards branch B.
In one of the seven failed trials, the car collided with the wall. In the other six, it
reached the end of the segment, but only after running over the boundary tape and then
correcting so strongly back towards the corridor that it drove a sharp, C-shaped path;
these trials are counted as failures by the success criterion. In total, PilotNet completed
33 of 40 forward trials (82.5 %).

On the phone, PilotNet needs 19.5 ms per frame on average (median 19.1 ms, 95th percentile
25.1 ms), which corresponds to 51.3 FPS. It processed 29.3 frames per second and, like
CIL-Mobile-Fast, skipped only about 2 % of the camera frames.

== Recurrent model <sec:res-rnn>

=== Training
The training curves of the forward and the backward recurrent model are shown in
@fig:curves-rnn. Early stopping ended training after 75 epochs for the forward model and
after 47 epochs for the backward model; the kept checkpoints are from epochs 55 and 27. As
for CIL-Mobile-Fast, the training loss decreases steadily until the end of training,
whereas the validation loss decreases only during the first 10 to 30 epochs. At the kept
checkpoint, the training and validation loss are 0.046 and 0.076 for the forward model and
0.063 and 0.099 for the backward model, and in the following 20 epochs the training loss
decreased further, to 0.041 and 0.048, while the validation loss did not improve. The
validation loss fluctuates less from epoch to epoch than that of CIL-Mobile-Fast, in both
driving directions.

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
  caption: [Training curves of the recurrent model, forward model (top) and backward
    model (bottom), on the training data and the validation data (`val_`) per epoch.],
) <fig:curves-rnn>

=== Offline results
On the test split, the forward model predicts 42.9 % of the frames within 0.1 of the target
steering and 77.4 % in the right direction, with a steering MAE of 0.183 and a throttle MAE
of 0.150. The backward model reaches 41.6 % and 80.2 %, with a steering MAE of 0.191 and a
throttle MAE of 0.128. At the kept checkpoint, the forward model predicts 50.0 % of the
training frames within 0.1 of the target, against 42.9 % of the validation frames; for the
backward model the two values are almost equal, 42.3 % and 41.6 %. After the kept epoch,
the validation steering within 0.1 of the forward model rose to 44.9 % at epoch 74. The
backward model shows the weakness of the direction metric described in
@sec:offline-eval: it reached its highest validation direction, 99.5 %, after the first
epoch, before it had learned to steer, and dropped to about 61 % after the second
(@fig:curves-rnn (f)).

The predictions of the forward model on the same 20 forward frames are shown in
@fig:samples-rnn-fwd, and those of the backward model in @fig:samples-rnn-bwd of
@ch:appendix-eval. The model predicts the wrong direction on two of the 20 frames in each
driving direction, and in all four the target steering is zero. The two forward frames are
the same as for CIL-Mobile-Fast: on frame \#1049 the model steers to the left by −0.26 and
on frame \#5819 to the right by 0.42. Where the driver steered, the model also often steered
less, but less so than CIL-Mobile-Fast: on frame \#98 it predicts −0.22 for a target of
−0.51, and on frame \#3260 it follows the target of 0.50 with 0.38.

#figure(
  image("../figures/rnn_fwd_eval_samples.png", width: 100%),
  caption: [Predictions of the forward recurrent model on the same 20 frames as
    @fig:samples-cil-fwd. For the recurrent model, the newest of the three input frames is
    shown, the one the label belongs to.],
) <fig:samples-rnn-fwd>

=== Closed-loop results
The recurrent model completed nine of ten trials on each straight, S1 and S2; in the two
failed trials, the car ran over the boundary tape without colliding with anything. It
completed eight of ten right turns into branch A (S3), but only one of ten left turns into
branch B (S4): in the nine failed left turns, as in the two failed right turns, the car
collided with an obstacle at the junction. Backward, it completed nine of ten trials out of
branch A (S5), but only five of ten out of branch B (S6), the same branch whose left turn
it failed. In total, it completed 27 of 40 forward trials (67.5 %) and 14 of 20 backward
trials (70 %), 41 of 60 over all six segments (68.3 %).

TODO: describe what happened in the failed reversing trials (CIL-Mobile-Fast 2 of 10 on S5
and on S6, recurrent model 1 of 10 on S5 and 5 of 10 on S6).

On the phone, the forward model needs 54.2 ms per frame on average (median 53.9 ms, 95th
percentile 60.2 ms), which corresponds to 18.4 FPS, and the backward model 55.0 ms. The
model applies its convolutional network to each of the three frames of its input and then
runs the two LSTM layers. While it is busy, the next camera frame arrives and is skipped,
so it processes only about every second camera frame, 14.7 frames per second.

== Comparison of the models <sec:res-compare>

=== Offline results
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
  caption: [Offline evaluation on the test split (6,000 frames forward, 4,224 backward),
    using the checkpoint with the lowest validation loss. MAE is the mean absolute error
    of the normalised steering and throttle. The best model of each driving direction
    is in bold. PilotNet was trained for forward driving only.],
) <tab:offline>

The recurrent model is ahead of CIL-Mobile-Fast on every metric in both driving
directions. In the forward direction it predicts 5.3 percentage points more frames within
0.1 of the target steering and 4.1 points more in the right direction; in the backward
direction the gain is mostly in direction (5.1 points) and steering MAE (0.191 against
0.216). PilotNet is behind CIL-Mobile-Fast on the three steering metrics, with 2.7 percentage
points fewer frames within 0.1, 2.1 points fewer in the right direction and a steering MAE
of 0.208 against 0.197, and slightly ahead on the throttle MAE (0.155 against 0.161). Its
seven times larger number of parameters therefore brings no gain on the test split. The
margins between the models are small, however, and each model was trained only once, so
part of the differences may come from the random initialisation rather than the
architecture.

No model learned the throttle beyond its average: whatever the target, the predicted
throttle of the forward CIL-Mobile-Fast and recurrent models stays between about 0.4 and
0.6 of its maximum, that of PilotNet between 0.29 and 0.70 on 90 % of the frames, and that
of both backward models between about −0.85 and −0.65. On the 20 random test frames, the
predicted forward throttle of CIL-Mobile-Fast and the recurrent model stays between 0.37
and 0.78 whatever the target, so that on frame \#5819 the target of 0.29 is predicted as
0.72 and 0.71, and the predicted backward throttle stays between −0.63 and −0.81, for
targets between −0.33 and −1.00.

On the random test frames, the three forward models make similar mistakes. Frames \#1049
and \#5819, on which the driver drove straight, are predicted in the wrong direction by all
three. Every wrong-direction prediction of CIL-Mobile-Fast and the recurrent model is on a
frame with a target steering of zero, where the model steered by between 0.10 and 0.42. On
the frames with full steering lock, CIL-Mobile-Fast and the recurrent model predict between
0.81 and 1.00 in magnitude in the right direction.

=== Closed-loop results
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
  caption: [Closed-loop evaluation: successful trials out of ten per segment (@tab:segments),
    and in total per driving direction. The best result of each column is in bold.
    PilotNet has no backward model.],
) <tab:closed-loop>

CIL-Mobile-Fast is the only model that completed every forward trial, and it is ahead of
the recurrent model when reversing, 16 against 14 of 20 trials. PilotNet matches
CIL-Mobile-Fast on three of the four forward segments but fails on the straight S2. The
recurrent model is the weakest on the forward segments, mainly because of the left turn
into branch B.

=== Inference speed
The size and inference speed of the three forward models are summarised in @tab:speed.

#figure(
  {
  set text(size: 0.9em)
  set par(justify: false)
  table(
    inset: (x: 5pt, y: 5pt),
    columns: (auto, auto, auto, auto, auto, auto, auto),
    align: (left, right, right, right, right, right, right),
    table.header(
      [*Model*], [*Parameters*], [*Mean time*], [*95th perc.*], [*FPS*], [*Frames/s*],
      [*Skipped*],
    ),
    [CIL-Mobile-Fast], [1.32 M], [20.1 ms], [25.3 ms], [49.7], [29.4], [2 %],
    [PilotNet], [9.57 M], [19.5 ms], [25.1 ms], [51.3], [29.3], [2 %],
    [Recurrent model], [0.50 M], [54.2 ms], [60.2 ms], [18.4], [14.7], [≈ 50 %],
  )
  },
  caption: [Size and inference speed of the forward models on the phone: mean and 95th
    percentile of the inference time per frame, FPS computed from the mean inference time,
    and frames actually processed per second, computed from the timestamps of consecutive
    frames in the log. Skipped is the share of camera frames that arrived while the model
    was still busy with the previous frame. The median inference time is 19.8, 19.1 and
    53.9 ms, and the TensorFlow Lite files are 1.3, 9.6 and 0.5 MB in size.],
) <tab:speed>

CIL-Mobile-Fast and PilotNet need about 20 ms per frame and process all but about 2 % of
the camera frames, while the recurrent model needs 2.7 times as long and processes only
about every second frame. The size of a model does not predict its speed: the recurrent
model has the fewest parameters and is the slowest, and PilotNet, with seven times the
parameters of CIL-Mobile-Fast, is as fast. 97 % of PilotNet's parameters are in its first
fully connected layer (@sec:pilotnet), in which each weight is used once per frame; counted
over all layers, PilotNet performs about 69 million multiply-accumulate operations per frame
and CIL-Mobile-Fast about 36 million, a difference that is not visible in the measured
times. In OpenBot, PilotNet ran faster than CIL-Mobile-Fast, at 60 against 47 frames per
second @muller2021openbot; on the phone of this work, the two are equally fast.

== Discussion
CIL-Mobile-Fast is the best of the three models on the track. It is the only model that
completed every forward trial, it is ahead of the recurrent model when reversing, 16 against
14 of 20 trials, and it drove a continuous run of nine cycles of all manoeuvres with a
single takeover. It is also one of the two fastest models and processes almost every camera
frame. The architecture used unchanged from OpenBot is therefore the model of choice for
the car of this work.

The offline metrics did not predict this ranking. The recurrent model is ahead of both
single-frame models on every offline metric in both driving directions (@tab:offline), but
it is the weakest model on the track, with 27 of 40 forward trials against 40 for
CIL-Mobile-Fast. PilotNet is slightly behind CIL-Mobile-Fast offline and also behind it on
the track. OpenBot reports that the offline metrics are more reliable than the validation
loss but correlate only weakly with the driving performance @muller2021openbot, and the
results of this work agree with this: a few percentage points on the test split do not
translate into the closed-loop result, in which the model's own errors determine the frames
it sees next @ross2011dagger.

The failures are not spread evenly over the track. Nine of the thirteen failures of the
recurrent model on the forward segments occurred in the left turn into branch B, and its
weakest backward segment is reversing out of the same branch, so its difficulties
concentrate at one junction. PilotNet failed only on the straight S2, by overcorrecting
after running over the tape. Since every model was evaluated on the same segments, these
differences come from the models and not from the segments alone; CIL-Mobile-Fast completed
the same left turn and the same straight in all ten trials.

The recurrent model also differs from the single-frame models in its timing: it processes
a frame every 68 ms on average and its steering is based on a frame that is about 55 ms old
when the command is sent, whereas CIL-Mobile-Fast and PilotNet update the command every
34 ms. Whether this contributes to its failures was not tested in this work.

PilotNet confirms the observation of OpenBot that the larger network does not drive
better @muller2021openbot. With seven times the parameters of CIL-Mobile-Fast, it fits the
training data much more closely, but it is not better on the test split and not better on
the track, and on the phone of this work it is not faster either.

The evaluation has several limitations. Each model was trained only once, so the
differences between models include the effect of the random initialisation. Each segment
was driven ten times per model, on one evening under one lighting condition, and with the
throttle predicted by the models, so that the models also drove at different speeds. The
distance driven before a failure and the number of collisions, which OpenBot reports, were
not recorded.
