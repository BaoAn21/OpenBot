#import "../template.typ": ai-added, ai-inline, docx-note

= Conclusions and Future Work <ch:conclusion>

#ai-added[
This chapter summarises the thesis. @sec:thesis-summary reviews how the objectives were
achieved, @sec:rq-answers answers the research questions of @sec:problem, @sec:limitations
states the limitations of the work, and @sec:future outlines directions for future work.
]

== Summary of the Thesis <sec:thesis-summary>
The aim of this thesis was to build an RC car that uses a smartphone as its only sensor and
computer, and that learns to drive around a track from camera images through imitation
learning. This aim was reached: the best model, CIL-Mobile-Fast, completed 56 of 60
closed-loop trials on the track, including every forward trial.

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
- *Extensions.* A new application, OpenBot Pilot, runs the same driving models on LiteRT on
  the phone's CPU, GPU or NPU, and a U-Net trained on automatically generated labels drives
  an obstacle detection and a lane departure warning from the phone's single camera
  (@ch:extensions).

// TODO(user): add the main results of @ch:extensions once they are measured.

== Answers to the Research Questions <sec:rq-answers>
#ai-added[
*RQ1 – Feasibility.* Yes. With about half an hour of demonstrations, enriched with
noise-injected, recovery and takeover data, a smartphone-only RC car with Ackermann steering
completed all 40 forward trials, including both junction turns, and 16 of 20 reversing
trials with the CIL-Mobile-Fast model, running at about 50 frames per second on the phone's
CPU.

*RQ2 – Temporal context.* Not on this platform. The recurrent model, which sees three
frames spanning 200 ms, was the best model on every offline metric, but it was the weakest
on the track (41 of 60 trials), with most failures at one junction, and it needs 2.7 times
as long per frame as the single-frame models. Whether a faster implementation of the
recurrent model would change this result remains open (@sec:future).

*RQ3 – Evaluation.* No. The offline metrics did not predict the closed-loop ranking: the
model that was best offline was the worst on the track. This agrees with the observations of
OpenBot and of Codevilla et al., and it shows that a driving policy must be evaluated in
closed loop.

In addition, a larger model was not better: PilotNet, with seven times as many parameters
as CIL-Mobile-Fast, completed fewer trials and was not faster on the phone.
]

== Limitations <sec:limitations>
#ai-added[
The conclusions are subject to the limitations of the evaluation discussed in
@sec:threats: each model was trained once, each segment was driven ten times under one
lighting condition, the models drove at their own predicted speeds, and all experiments
took place on one indoor track with one car and one phone. The models also did not learn to
vary the throttle beyond its average (@sec:offline-compare), so their speed control is
limited.
]

The extensions of @ch:extensions have not yet been evaluated on the car, and the obstacle
detection measures the free floor in rows of the image rather than in centimetres, since the
camera has not been calibrated.

== Future Work <sec:future>
Several ideas could not be carried out within the time of this thesis.

- *Additional camera.* The car sees the track only through the phone's camera, which faces
  the direction of forward travel. When the car reverses, the backward model therefore looks
  away from the direction it drives in. A second camera, for example one facing backwards,
  could give the backward model a view of where the car is going, and could also widen the
  field of view for the forward model.
- *GPU and NPU inference.* The original application uses TensorFlow Lite 2.4.0, and all
  models of @ch:evaluation were run on the phone's CPU. OpenBot Pilot (@sec:pilot) can now
  run them on the GPU or the NPU. Measuring the speed of each backend, and using the time it
  saves for larger models or for running the driving model and the U-Net side by side, is
  the next step.
- *Faster recurrent model.* The recurrent model needs about 54 ms per frame because it runs
  its convolutional network on all three input frames each time, so it skips about every
  second camera frame. Since two of the three frames were already processed in earlier
  steps, the features of each frame could be computed once and reused. This could make the
  model about as fast as the single-frame models, and would show whether its slower reaction
  contributes to its failures on the track.
- #ai-inline[*More robust evaluation.* Training each model several times with different
  random seeds, driving more trials under several lighting conditions, using the Fixed
  throttle mode to compare steering alone, and recording the distance between failures would
  make the comparison of the models more reliable.]
- *Driver assistance.* The obstacle detection could follow the path of the car by bending
  its corridor with the steering, so that it watches the path through a turn rather than the
  wall at its side. With a calibrated camera, the free floor could be measured in
  centimetres and the stop threshold set from the speed of the car (@sec:ext-issues).
- *Harder environments.* The models were trained and tested on one indoor track. Future
  work could test them on a larger track, in other rooms, with obstacles on the track, or
  outdoors, to see how well the approach generalises to new environments.

#docx-note[
GHI CHÚ – THÔNG TIN CẦN BỔ SUNG CHO CHƯƠNG 6 (now Chapter 7)

+ Mục 6.2 trả lời các câu hỏi nghiên cứu mới đặt ở Mục 1.3; nếu sinh viên thay đổi câu hỏi
  nghiên cứu thì cần cập nhật tương ứng.
+ Nếu bổ sung các thí nghiệm đề xuất ở ghi chú Chương 5 (nhiều seed, Fixed throttle,
  ablation, ánh sáng), cần cập nhật lại kết luận và các con số ở Mục 6.1–6.2.
+ Nên bổ sung danh sách công bố khoa học của sinh viên (nếu có), tương tự mục "List of
  Publications" trong luận văn mẫu.
+ Có thể thêm một đoạn về ý nghĩa thực tiễn (ứng dụng cho giảng dạy, phòng thí nghiệm, chi
  phí so với các nền tảng ở Bảng 2.1).
]
