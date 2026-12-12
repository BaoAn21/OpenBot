#import "../template.typ": ai-added, ai-inline, docx-note

= Experimental Evaluation <ch:evaluation>

== Introduction <sec:eval-intro>
This chapter evaluates the three driving models of @ch:learning: CIL-Mobile-Fast, PilotNet
and the recurrent model. They are evaluated offline on the recorded test data and in closed
loop on the track. The closed-loop evaluation follows the protocol of OpenBot
@muller2021openbot, adapted to the track and manoeuvres of this work.

@sec:eval-method describes how the models were trained and evaluated. Each of the next three
sections, @sec:res-cil to @sec:res-rnn, presents the results of one model: its training, its
offline metrics, its predictions on test frames, its closed-loop results on the track and its
inference speed. @sec:res-compare then compares the three models, #ai-inline[including a
statistical analysis of the closed-loop results], and @sec:discussion discusses the findings
and the limitations of the evaluation. @sec:eval-summary summarises the chapter.

== Experimental Setup <sec:eval-method>

=== Trained Models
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

=== Offline Metrics <sec:offline-eval>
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
they are still only weakly related to the final driving performance @muller2021openbot,
#ai-inline[in line with the findings of Codevilla et al. @codevilla2018offline].
The offline results are therefore reported for completeness, and the comparison of the
models is based on the closed-loop evaluation. #ai-inline[The implementation of the metrics is
listed in @sec:app-code-metrics.]

The checkpoint is selected by the validation loss (@sec:training-setup), so it is not
necessarily the checkpoint with the best metrics. The metrics are not used to select the
checkpoint, because the direction metric counts any predicted steering within 0.1 of zero
as the right direction. A model that has not yet learned to steer, and predicts values
close to zero, would therefore get a high score.

=== Closed-Loop Protocol <sec:closed-loop>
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
only (@sec:pilotnet), so it is evaluated on the four forward segments S1 to S4 only. #ai-inline[In total, 160 trials were
driven.]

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

== Results: CIL-Mobile-Fast <sec:res-cil>

=== Training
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

=== Offline Results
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

=== Closed-Loop Results
CIL-Mobile-Fast completed all 40 forward trials. Both straights (S1 and S2), the right
turn into branch A (S3) and the left turn into branch B (S4) succeeded in ten out of ten
trials. Backward, it completed eight out of ten trials out of each branch (S5 and S6), 16
out of 20 in total. Over all six segments, it succeeded in 56 of 60 trials (93.3 %).

On the phone, the forward model needs 20.1 ms per frame on average (median 19.8 ms, 95th
percentile 25.3 ms), which corresponds to 49.7 FPS. The backward model needs 20.0 ms. The
model processed 29.4 frames per second. Only about 2 % of the camera frames were skipped
because they arrived while the model was still busy with the previous frame.

== Results: PilotNet <sec:res-pilotnet>

=== Training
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

=== Offline Results
On the forward test split, PilotNet (@fig:samples-pilotnet-fwd) predicts 34.9 % of the frames within 0.1 of the target
steering and 71.2 % in the right direction. Its steering MAE is 0.208 and its throttle MAE
0.155. The validation steering within 0.1 kept rising after the kept epoch, up to 40.0 % at
the last epoch (79). The predicted throttle stays between 0.29 and 0.70 on 90 % of the
forward test frames, whatever the target.

#figure(
  image("../figures/pilotnet_fwd_eval_samples.png", width: 100%),
  caption: [Predictions of PilotNet on the same 20 test frames as @fig:samples-cil-fwd.],
) <fig:samples-pilotnet-fwd>

=== Closed-Loop Results
PilotNet completed all ten trials of the straight S1 and of both turns (S3 and S4). On
the straight S2, driving down the corridor towards branch B, it completed only three of
ten trials. In one of the seven failed trials, the car hit the wall. In the other six, it
reached the end of the segment, but only after running over the boundary tape and then
steering back so strongly that it drove a sharp, C-shaped path. These trials count as
failures. In total, PilotNet completed
33 of 40 forward trials (82.5 %).

On the phone, PilotNet needs 19.5 ms per frame on average (median 19.1 ms, 95th percentile
25.1 ms), which corresponds to 51.3 FPS. It processed 29.3 frames per second and, like
CIL-Mobile-Fast, skipped only about 2 % of the camera frames.

== Results: Recurrent Model <sec:res-rnn>

=== Training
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

=== Offline Results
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

=== Closed-Loop Results
The recurrent model completed nine of ten trials on each straight (S1 and S2). In the two
failed trials, the car ran over the boundary tape but did not hit anything. It completed
eight of ten right turns into branch A (S3), but only one of ten left turns into branch B
(S4). In the nine failed left turns, and in the two failed right turns, the car hit an
obstacle at the junction. Backward, it completed nine of ten trials out of branch A (S5),
but only five of ten out of branch B (S6), the same branch where its left turn failed. In
total, it completed 27 of 40 forward trials (67.5 %) and 14 of 20 backward trials (70 %),
or 41 of 60 over all six segments (68.3 %).

On the phone, the forward model needs 54.2 ms per frame on average (median 53.9 ms, 95th
percentile 60.2 ms), which corresponds to 18.4 FPS. The backward model needs 55.0 ms. The
model runs its convolutional network on each of its three input frames and then runs the two
LSTM layers. While it is busy, the next camera frame arrives and is skipped. It therefore
processes only about every second camera frame, 14.7 frames per second.

== Comparison of the Models <sec:res-compare>

=== Offline Results <sec:offline-compare>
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
once. Part of the differences may therefore come from the random initialisation rather than from the architecture
#ai-inline[@codevilla2019limitations].

No model learned the throttle beyond its average. Whatever the target, the predicted
throttle stays between about 0.4 and 0.6 of its maximum for the forward CIL-Mobile-Fast and
recurrent models, between 0.29 and 0.70 on 90 % of the frames for PilotNet, and between
about −0.85 and −0.65 for both backward models. On the 20 random test frames, the predicted
forward throttle of CIL-Mobile-Fast and the recurrent model stays between 0.37 and 0.78
whatever the target. For example, on frame \#5819 the target of 0.29 is predicted as 0.72
and 0.71. The predicted backward throttle stays between −0.63 and −0.81, for targets
between −0.33 and −1.00.

=== Closed-Loop Results <sec:res-closed>
The number of successful trials per segment of the three models is given in
@tab:closed-loop.

#figure(
  {
  set text(size: 0.9em)
  set par(justify: false)
  table(
    columns: 10,
    align: (left,) + (center,) * 9,
    table.header(
      [*Model*], [*S1*], [*S2*], [*S3*], [*S4*], [*S5*], [*S6*], [*Forward*\ (S1–S4)],
      [*Backward*\ (S5–S6)], [*Total*],
    ),
    [CIL-Mobile-Fast], [*10*], [*10*], [*10*], [*10*], [8], [8], [*40/40*\ (100%)],
      [*16/20*\ (80%)], [*56/60*\ (93.3%)],
    [PilotNet], [*10*], [3], [*10*], [*10*], [–], [–], [33/40\ (82.5%)], [–], [–],
    [Recurrent model], [9], [9], [8], [1], [*9*], [5], [27/40\ (67.5%)], [14/20\ (70%)],
      [41/60\ (68.3%)],
  )
  },
  caption: [Closed-loop evaluation: successful trials out of ten per segment.],
) <tab:closed-loop>

CIL-Mobile-Fast is the only model that completed every forward trial, and it is better
than the recurrent model when reversing (16 against 14 of 20 trials). PilotNet matches
CIL-Mobile-Fast on three of the four forward segments but fails on the straight S2. The
recurrent model is the weakest on the forward segments, mainly because of the left turn
into branch B.

=== Inference Speed <sec:speed>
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
  caption: [Size and inference speed of the forward models on the phone.],
) <tab:speed>

CIL-Mobile-Fast and PilotNet need about 20 ms per frame and process all but about 2 % of the
camera frames. The recurrent model needs 2.7 times as long and processes only about every
second frame.

The size of a model does not predict its speed. The recurrent model has the fewest
parameters but is the slowest, and PilotNet, with seven times the parameters of
CIL-Mobile-Fast, is just as fast. 97 % of PilotNet's parameters are in its first fully
connected layer (@sec:pilotnet), where each weight is used only once per frame. Counted over
all layers, PilotNet needs about 69 million multiply-accumulate operations per frame and
CIL-Mobile-Fast about 36 million, but this difference does not show in the measured times.
In OpenBot, PilotNet ran faster than CIL-Mobile-Fast (60 against 47 frames per second)
@muller2021openbot; on the phone used in this work, the two are equally fast.

=== Statistical Analysis of the Closed-Loop Results <sec:stats>
// Checked 2026-12-12: every interval and p-value below was recomputed (Wilson, z = 1.96;
// two-sided Fisher exact test) and matches.
#ai-added[
With ten trials per segment, the closed-loop success rates are subject to considerable
sampling uncertainty. @tab:stats gives 95 % Wilson confidence intervals for the success
rates, and Fisher's exact test for the pairwise differences between the models
(two-sided).

#figure(
  {
  set text(size: 0.9em)
  table(
    columns: (auto, auto, auto, auto),
    align: (left, center, center, center),
    table.header([*Comparison / rate*], [*Successes*], [*95 % CI*], [*p-value*]),
    [CIL-Mobile-Fast, total], [56/60], [84.1 – 97.4 %], [],
    [Recurrent model, total], [41/60], [55.8 – 78.7 %], [],
    [CIL-Mobile-Fast, forward], [40/40], [91.2 – 100 %], [],
    [PilotNet, forward], [33/40], [68.1 – 91.3 %], [],
    [Recurrent model, forward], [27/40], [52.0 – 79.9 %], [],
    [CIL-Mobile-Fast, backward], [16/20], [58.4 – 91.9 %], [],
    [Recurrent model, backward], [14/20], [48.1 – 85.5 %], [],
    [CIL-Mobile-Fast vs. recurrent, total], [56/60 vs. 41/60], [], [< 0.001],
    [CIL-Mobile-Fast vs. recurrent, forward], [40/40 vs. 27/40], [], [< 0.001],
    [CIL-Mobile-Fast vs. PilotNet, forward], [40/40 vs. 33/40], [], [0.012],
    [PilotNet vs. recurrent, forward], [33/40 vs. 27/40], [], [0.196],
    [CIL-Mobile-Fast vs. recurrent, backward], [16/20 vs. 14/20], [], [0.716],
  )
  },
  caption: [Uncertainty of the closed-loop success rates. Confidence intervals are 95 %
    Wilson intervals; p-values are from a two-sided Fisher's exact test.],
) <tab:stats>

The advantage of CIL-Mobile-Fast over the recurrent model, overall and in forward driving,
and over PilotNet in forward driving, is statistically significant at the 5 % level. The
difference between PilotNet and the recurrent model, and the difference between
CIL-Mobile-Fast and the recurrent model when reversing, are not: with 20 to 40 trials, these
differences could arise by chance. The trials of one segment are treated as independent
here; since they were driven in sequence on one evening, this is an approximation.
]

== Discussion <sec:discussion>

=== Best Model on the Track
CIL-Mobile-Fast is the best of the three models on the track. It is the only model that
completed every forward trial, and it is better than the recurrent model when reversing (16
against 14 of 20 trials#ai-inline[, although this difference is not significant]). It is also
one of the two fastest models and processes almost every camera frame. The architecture,
used unchanged from OpenBot, is therefore the best choice for the car in this work.

=== Offline Metrics versus Closed-Loop Performance
The offline metrics did not predict this ranking. The recurrent model is better than both
single-frame models on every offline metric in both driving directions (@tab:offline), but
it is the weakest model on the track, with 27 of 40 forward trials against 40 for
CIL-Mobile-Fast. PilotNet is slightly worse than CIL-Mobile-Fast both offline and on the
track. OpenBot reports that the offline metrics are only weakly related to the driving
performance @muller2021openbot, #ai-inline[and Codevilla et al. reached the same conclusion in
simulation @codevilla2018offline;] the results of this work agree. A few percentage points on
the test split do not carry over to the closed-loop result, where the model's own errors
decide which frames it sees next @ross2011dagger.

=== Distribution of Failures
The failures are not spread evenly over the track. Nine of the thirteen forward failures of
the recurrent model happened in the left turn into branch B, and its weakest backward
segment is reversing out of the same branch, so its problems are at one junction. PilotNet
failed only on the straight S2, by steering back too strongly after running over the tape.
Every model was evaluated on the same segments, so these differences come from the models
and not only from the segments: CIL-Mobile-Fast completed the same left turn and the same
straight in all ten trials.

=== Temporal Context and Reaction Time
The recurrent model also differs from the single-frame models in its timing. It processes a
frame every 68 ms on average, and its steering is based on a frame that is about 55 ms old
when the command is sent. CIL-Mobile-Fast and PilotNet update the command every 34 ms.
#ai-inline[A slower and later reaction could explain part of its failures, especially in the
sharpest manoeuvre, the left turn into branch B, but] whether this adds to its failures was
not tested in this work. #ai-inline[The offline advantage of the recurrent model shows that the
frame history does carry useful information; on this platform, however, this advantage is
outweighed in closed loop.]

=== Model Size
PilotNet confirms the observation of OpenBot that the larger network does not drive better
@muller2021openbot. With seven times the parameters of CIL-Mobile-Fast, it fits the training
data much more closely #ai-inline[(training loss 0.014 against validation loss 0.085)], but
it is not better on the test split or on the track, and on the phone used in this work it is
not faster either.

=== Threats to Validity <sec:threats>
#ai-added[
The evaluation has several limitations:

- *Single training run.* Each model was trained only once, so the differences between the
  models include the effect of the random initialisation @codevilla2019limitations.
- *Number of trials and conditions.* Each segment was driven ten times per model, on one
  evening under one lighting condition. As @tab:stats shows, some differences are within
  the sampling uncertainty.
- *Speed confound.* The throttle was predicted by the models, so the models also drove at
  different speeds; the Fixed throttle mode (@sec:app-session), which would compare the
  steering alone, was not used in the evaluation.
- *Missing measures.* The distance driven before a failure and the number of collisions,
  which OpenBot reports, were not recorded.
- *Single environment.* All data and trials come from one indoor track, so the results do
  not show how the models generalise to other environments.
]

== Chapter Summary <sec:eval-summary>
#ai-added[
This chapter evaluated the three driving models offline on 10,224 held-out frames and in 160
closed-loop trials on six track segments. CIL-Mobile-Fast completed 56 of 60 trials,
including all 40 forward trials, at 20 ms per frame, and is the best model for the car.
PilotNet, with seven times as many parameters, completed 33 of 40 forward trials at the same
speed. The recurrent model was the best on every offline metric but the weakest on the
track, with 41 of 60 trials, most of its failures concentrated at one junction, and it needs
54 ms per frame. The advantage of CIL-Mobile-Fast over the other two models in forward
driving is statistically significant. The results confirm that offline metrics are poor
predictors of closed-loop driving, and that neither a larger network nor temporal context
automatically improves a camera-only policy on a phone.
]

#docx-note[
GHI CHÚ – THÔNG TIN CẦN BỔ SUNG CHO CHƯƠNG 5

+ Mục 5.6.4 (phân tích thống kê) là phần mới, được tính từ đúng số liệu thử nghiệm trong báo
  cáo (khoảng tin cậy Wilson 95 %, kiểm định Fisher hai phía). Sinh viên cần kiểm tra lại
  cách tính và có thể trích dẫn tài liệu về phương pháp thống kê.
+ Huấn luyện lặp lại với nhiều seed (ví dụ 3–5 lần mỗi mô hình) và báo cáo trung bình ± độ
  lệch chuẩn của các chỉ số offline – đây là bổ sung quan trọng nhất để kết luận vững hơn.
+ Thử nghiệm ở chế độ Fixed throttle để so sánh riêng khả năng lái (loại bỏ yếu tố tốc độ
  khác nhau giữa các mô hình).
+ Đánh giá dưới các điều kiện ánh sáng khác (sáng, chiều, tối) – hiện chỉ có một buổi tối.
+ Ablation study (đề xuất): có/không turn-weighted loss; có/không dữ liệu
  noise/recovery/takeover; số khung hình và khoảng cách khung hình của mô hình hồi quy. Đây
  là cách tự nhiên để tăng khối lượng chương thực nghiệm lên tương đương luận văn mẫu.
+ Chỉ số bổ sung: quãng đường trung bình trước khi thất bại, số lần can thiệp (takeover) mỗi
  phút – web app đã có tính năng này (Mục 3.6) nhưng chưa có số liệu trong báo cáo.
+ Phân tích lỗi bằng hình ảnh: ảnh chụp/khung hình tại thời điểm mô hình hồi quy thất bại ở
  cua trái vào nhánh B; có thể thêm saliency map để giải thích mô hình nhìn vào đâu.
+ So sánh độ trễ khi chạy trên GPU delegate / NNAPI (nếu có thể) để bổ sung cho Mục 5.6.3.
+ Số liệu 69 triệu và 36 triệu phép MAC ở Mục 5.6.3 lấy từ báo cáo gốc; nên nêu cách tính.
]
