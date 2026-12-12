#import "../template.typ": ai-added, ai-inline, docx-note

= Introduction <ch:intro>

This thesis studies whether a small car that sees its environment only through the camera
of a smartphone, and that performs all of its computation on that phone, can learn to drive
around a track from human demonstrations. The work combines three strands: a low-cost
vehicle platform built around a smartphone, a data collection and training pipeline for
end-to-end driving policies, and a closed-loop evaluation of several neural network
architectures on the real vehicle.

In @sec:motivation we motivate the work by the cost of current autonomous driving research
platforms. @sec:camera-only discusses why camera-only driving and smartphones are an
attractive combination for research and teaching. @sec:problem states the problem and the
research questions of the thesis, and @sec:objectives the objectives derived from them.
@sec:scope delimits the scope of the work. Finally, @sec:contributions summarises the
contributions and @sec:outline gives the outline of the thesis.

== Autonomous Driving and the Cost of Research Platforms <sec:motivation>
Although autonomous driving has advanced rapidly over the past decade, the vehicles used in
both industry and academic research remain expensive to build and operate. A typical
research vehicle perceives its surroundings through a suite of sensors, including several
LiDAR units, radars, surround-view cameras and a GPS/IMU unit. Even small-scale research
cars (@fig:research-car) carry a dedicated onboard computer, such as a Raspberry Pi or an
NVIDIA Jetson (@fig:onboard-computers), which can be hard to obtain and adds to the cost.

// TODO(user): give the source of each photo in the captions of the next two figures.
#figure(
  image("../figures/donkeycar_with_lidar.jpg", width: 62%),
  caption: [A small-scale research car with a 2D LiDAR (RPLIDAR), a camera and a
    single-board computer.],
) <fig:research-car>

#figure(
  {
  set par(justify: false)
  grid(
    columns: 3,
    gutter: 8pt,
    align: horizon + center,
    image("../figures/rasbperi_nowatermark.jpg"),
    image("../figures/raspberry_with_camera.jpg"),
    image("../figures/nvidia_jetson_nowatermark.jpg"),
    [(a) Raspberry Pi], [(b) Raspberry Pi with a camera module],
    [(c) NVIDIA Jetson Orin Nano Developer Kit],
  )
  },
  caption: [Onboard computers commonly used on small-scale self-driving cars.],
) <fig:onboard-computers>

#ai-added[
This cost has two consequences for research and education. First, it limits the number of
groups that can experiment with real vehicles, so much of the work in learning-based
driving is carried out only in simulation. Second, testing on a full-size vehicle is slow
and risky: every new policy must be validated carefully before it can be driven, and a
failure can damage the vehicle or its surroundings. A small, inexpensive vehicle on which a
policy can be trained and tested within hours, and on which a collision is harmless,
therefore lowers the barrier to experimenting with learning-based driving (@tab:cost).
]

Small self-driving platforms that carry their own computer cost several hundred dollars
(@tab:cost): OpenBot lists a DonkeyCar with a Raspberry Pi at \$250, the JetBot with an
NVIDIA Jetson at \$250 and the AWS DeepRacer with an Intel Atom computer at \$400
@muller2021openbot. When a smartphone takes the place of the computer and the camera, the
body only has to carry the actuators and a microcontroller, and OpenBot's body costs \$50
without the smartphone @muller2021openbot. In this work, the smartphone is not counted
either. The user is assumed to own one already, or to use an old phone, which still has a
camera, an IMU and WiFi built in; OpenBot points out that second-hand smartphones are sold
cheaply and can be given a second life as a robot @muller2021openbot. The car built in this
work uses an RC car with an ESC and a steering servo, but it needs no Raspberry Pi and no
camera, since the phone provides both; only a small microcontroller is added
(@ch:platform). Without the smartphone, it costs about \$100.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, left, right),
    table.header([*Platform*], [*Onboard computer*], [*Cost*]),
    [AWS DeepRacer], [Intel Atom], [\$400],
    [DonkeyCar], [Raspberry Pi], [\$250],
    [JetBot], [NVIDIA Jetson], [\$250],
    [OpenBot], [Smartphone (not included)], [\$50],
    [This work], [Smartphone (not included)], [about \$100],
  ),
  caption: [Cost of small self-driving platforms. The first four rows are the retail costs
    reported by OpenBot @muller2021openbot; the cost of the smartphone is not included.],
) <tab:cost>

== Camera-Only Driving and Smartphones as Robot Computers <sec:camera-only>
The camera is the least expensive automotive sensor while carrying the most information
about the scene, and it is the primary sense through which humans drive. Whether cameras
alone are sufficient for autonomous driving remains an open question in industry: Waymo,
which operates driverless robotaxis, combines LiDAR, radar and cameras @waymo2024sixth,
whereas Tesla has removed radar and ultrasonic sensors from its vehicles and relies on
eight cameras, without LiDAR or high-definition maps, for its supervised driver-assistance
system @tesla_vision @karpathy2021cvpr (@fig:waymo-tesla). In academic research, early work
on end-to-end learning, such as NVIDIA's PilotNet @bojarski2016pilotnet, demonstrated that
a single front-facing camera is sufficient to learn a steering policy directly from human
demonstrations.

// TODO(user): give the source of both photos in the caption.
#figure(
  {
  set par(justify: false)
  grid(
    columns: 2,
    gutter: 10pt,
    align: horizon + center,
    image("../figures/waymo_car.png", height: 3.4cm),
    image("../figures/teslamodely.jpg", height: 3.4cm),
    [(a) Waymo: LiDAR, radar and cameras], [(b) Tesla Model Y: cameras only],
  )
  },
  caption: [Two approaches to sensing in industry: Waymo combines LiDAR, radar and cameras
    @waymo2024sixth, while Tesla relies on cameras, without radar, ultrasonic sensors or
    LiDAR @tesla_vision @karpathy2021cvpr.],
) <fig:waymo-tesla>

At the same time, modern smartphones integrate a high-quality camera, an inertial
measurement unit and a processor capable of running neural networks in real time, which
allows a phone to serve as the complete sensing and computing unit of a small robot
@muller2021openbot. #ai-inline[Phones are mass-produced, improve every year, and come with a
mature software ecosystem, so that the drivers for the camera and the sensors, as well as
libraries for on-device inference, are available without effort from the robotics
community.] A smartphone mounted on a radio-controlled (RC) car therefore offers a low-cost
platform on which camera-only autonomous driving can be studied without dedicated sensors
or computers.

#ai-added[
Classical computer vision pipelines for lane or track following, which detect edges or
colour markings and compute a steering command with hand-designed rules, are a natural
first approach on such a platform. They are, however, sensitive to the environment: a
change of lighting, a reflection on the floor or an unexpected obstacle can break the
hand-designed rules, and the code needs continuous tuning. Learning-based approaches
instead learn the mapping from images to controls from examples, and can be made robust to
such variations by including them in the training data. This thesis follows the
learning-based approach.
]

== Problem Statement and Research Questions <sec:problem>
Motivated by these observations, this thesis investigates whether an RC car, which sees its
environment solely through the monocular camera of a smartphone and performs all
computation on that phone, can learn to drive around a track from human demonstrations. The
vehicle learns to predict steering and throttle directly from camera images, for both
forward and reverse driving, and it follows a high-level command (go straight, turn left,
turn right, reverse) given by the user.

#ai-added[
Three research questions guide the work:

- *RQ1 – Feasibility.* Can a smartphone-only RC car with Ackermann steering, trained by
  imitation learning on about half an hour of driving data, reliably complete the
  manoeuvres of an indoor track, including turns at junctions and reversing?
- *RQ2 – Temporal context.* Does a model that sees a short sequence of frames, and can
  therefore perceive the motion of the car, drive better than a model that sees a single
  frame?
- *RQ3 – Evaluation.* Do offline metrics computed on recorded test data predict how well a
  model drives in closed loop on the real track?
]

== Objectives <sec:objectives>
The aim of this thesis is to develop an RC car that uses a smartphone as its computer and
learns to drive around a track from camera images through imitation learning. To achieve
this aim, the following objectives are defined:

- *Vehicle platform.* Convert an Ackermann-steered RC car into an OpenBot-compatible robot,
  with a smartphone mount and an ESP32-S3 microcontroller that receives commands from the
  phone and drives the steering servo and the electronic speed controller (ESC).
- *Android application.* Modify the OpenBot Android application to control the car by
  steering and throttle instead of left and right wheel speeds, and extend its features to
  forward and reverse driving.
- *Data collection.* Prepare a test track and record driving demonstrations on it with the
  application's data-logging function, pairing each camera image with the steering,
  throttle and a command signal given by the human driver.
- *Policy learning.* Train end-to-end driving policies by imitation learning, with the
  conditional imitation learning network CIL-Mobile-Fast @muller2021openbot
  @codevilla2018cil, PilotNet and a recurrent model, supported by a small web application
  that simplifies running the training pipeline.
- *Deployment and evaluation.* Deploy the trained models on the smartphone with TensorFlow
  Lite and evaluate them in closed loop on the track, in addition to offline metrics.
- *Extensions.* Run the driving models on a newer runtime, LiteRT, and add obstacle
  detection and a lane departure warning that use only the phone's single camera.

== Scope and Limitations <sec:scope>
#ai-added[
The thesis is deliberately limited in several respects, which are discussed again in
@sec:threats and @sec:limitations:

- *Environment.* All data were collected and all experiments were carried out on one
  indoor track, marked with tape, in one building. Outdoor driving, other rooms and dynamic
  obstacles are outside the scope.
- *Sensors.* The only sensor used by the driving policies is the phone's rear
  (world-facing) camera. The phone's IMU, GPS and other sensors are recorded but not used
  as model inputs.
- *Learning method.* Only supervised imitation learning (behavioural cloning, with
  noise-injected, recovery and takeover data) is studied. Reinforcement learning and
  simulation-to-reality transfer are not considered.
- *Hardware.* One car and one phone (Xiaomi 14T) are used throughout, and all models run on
  the phone's CPU.
]

== Contributions <sec:contributions>
The main contributions of this thesis are:

- *An Ackermann-steering extension of OpenBot.* The OpenBot Android application and its
  serial protocol are extended from differential drive to steering-and-throttle control,
  with turn-indicator and reverse commands. Together with new firmware for an ESP32-S3
  board that drives a steering servo and an ESC, this allows an RC car to be driven by a
  smartphone, with the phone as the only sensor and computer on the vehicle (@ch:platform).
- *A camera-only driving dataset and training pipeline.* Driving demonstrations recorded on
  a purpose-built track, organised into sessions, and a pipeline that turns them into
  training data for end-to-end policies, accompanied by a lightweight web interface for
  running it (@ch:platform and @ch:learning).
- #ai-inline[*A recurrent conditional driving policy.* DonkeyCar's recurrent pilot is
  extended with a high-level command input, a wider frame spacing and a turn-weighted loss,
  and the Android application is extended to run sequence models with correctly spaced
  frames on the phone (@ch:platform and @ch:learning).]
- *A closed-loop evaluation of camera-only imitation learning on a real vehicle.* Three
  models, two single-frame models provided by OpenBot (PilotNet and CIL-Mobile-Fast) and
  the recurrent model, are compared offline and in 160 closed-loop trials on the track
  (@ch:evaluation).
- *Obstacle detection and lane departure warning with a single camera.* A small U-Net,
  trained on automatically generated labels, segments the floor and the lane tape in the
  image of the phone's single camera, and drives an obstacle detection and a lane departure
  warning on the phone, without any other sensor (@ch:extensions).

== Thesis Outline <sec:outline>
The remainder of the thesis is organised as follows. Chapters 3 to 6 each begin with a
short introduction and end with a chapter summary.

- @ch:background reviews the background of this work: end-to-end driving, imitation
  learning and its distribution shift, conditional and temporal driving models, the
  evaluation of driving policies, and small-scale platforms such as OpenBot and DonkeyCar.
- @ch:platform describes the smartphone-based vehicle platform: the modified RC car, the
  firmware of the microcontroller and its serial protocol, the Android application on the
  phone and the web application on the training computer.
- @ch:learning describes how the driving policies are learned: the driving task and track,
  the collection and processing of the dataset, the three model architectures, the loss
  function, the training procedure and the deployment on the phone.
- @ch:evaluation presents the offline and closed-loop evaluation of the models and
  discusses the results.
- @ch:extensions presents the extensions of the platform: the OpenBot Pilot application on
  LiteRT, and obstacle detection and lane departure warning with the phone's single camera.
- @ch:conclusion concludes the thesis, answers the research questions and outlines future
  work.

The appendices list selected source code and additional test predictions.

#docx-note[
GHI CHÚ – THÔNG TIN CẦN BỔ SUNG CHO CHƯƠNG 1

+ Câu hỏi nghiên cứu (RQ1–RQ3) ở Mục 1.3 được rút ra từ mục tiêu và kết quả sẵn có trong
  báo cáo; sinh viên cần xác nhận đây đúng là các câu hỏi muốn trả lời, hoặc điều chỉnh
  lại.
+ Bối cảnh tại Việt Nam / chi phí cụ thể: nên bổ sung 1–2 đoạn với số liệu chi phí (ví dụ
  giá một bộ Jetson + LiDAR so với tổng chi phí xe của đề tài) để củng cố động lực ở Mục
  1.1. Hiện báo cáo chưa có bảng chi phí linh kiện (xem ghi chú Chương 3).
+ Mục 1.2: đoạn so sánh với phương pháp thị giác máy tính truyền thống được viết lại từ
  phần Abstract; nếu sinh viên đã thử một phương pháp truyền thống (dò vạch băng keo xanh)
  thì nên nêu kết quả ngắn để làm cơ sở so sánh.
+ Phạm vi (Mục 1.5) là mục mới, tổng hợp từ các hạn chế nêu ở Mục 8.6 của báo cáo gốc; cần
  kiểm tra lại cho đầy đủ.
]
