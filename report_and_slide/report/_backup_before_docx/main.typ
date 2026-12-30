#import "template.typ": thesis, appendix

#show: thesis.with(
  title: "Deep Learning Application on Smartphones for Autonomous Vehicles",
  thesis-type: "GRADUATION THESIS",
  kind: "THESIS",
  major: "Computer Science",
  supervisors: ("Dr. Le Trong Nhan",),
  students: (("Tran Cao Bao An", "2370297"),),
  place-date: "Ho Chi Minh City, December 2027",
  commitment: [
    I pledge that this thesis is based on my own work under the guidance of my
    supervisor. All studies, data, references, numbers, and statistics presented here
    are reliable and honestly cited. The work meets the requirements set by the Faculty
    of Computer Science and Engineering.
  ],
  acknowledgement: [
    First and foremost, I would like to express my deepest gratitude to my thesis
    supervisor, *Dr. Le Trong Nhan*, for the invaluable guidance, encouragement, and support
    throughout the course of this work.

    I sincerely thank the lecturers of the *Faculty of Computer Science and
    Engineering* at *Ho Chi Minh City University of Technology* for the knowledge and
    experience they have shared with me during my study.
  ],
  abstract: [
    _Motivation._ Research platforms for autonomous driving rely on expensive sensors
    and onboard computers, which puts them out of reach of most students and small
    laboratories. A smartphone, by contrast, combines a good camera, an IMU and a processor
    that can run neural networks in real time, and a radio-controlled (RC) car is a good
    vehicle at low cost, which makes testing and research on autopilots safer and quicker.
    Traditional computer vision techniques are sensitive to the environment: a small change
    in the lighting or in the obstacles can easily break the algorithm, and the code needs
    continuous tuning and fixing. To address this, this thesis studies a deep learning
    approach, which can learn to generalise.

    _Proposed approach._ The work is based on the open-source OpenBot platform. It uses
    OpenBot's idea of imitation learning and compares single-frame models with a sequence
    model. It then extends the platform with a newer runtime and with camera-based driver
    assistance.

    _Methodology._ Driving data were recorded on an indoor track. Three end-to-end models
    are trained by imitation learning and compared: OpenBot's single-frame network
    CIL-Mobile-Fast, OpenBot's implementation of NVIDIA's PilotNet, and a recurrent model
    that sees a short sequence of frames. The models are converted to TensorFlow Lite and
    run on the phone. They are evaluated in closed loop on the track, following the idea of
    OpenBot's evaluation: six segments covering straights, a left and a right turn and
    reversing out of both branches, each driven ten times per model. The models are
    compared by success rate and inference speed. As extensions, a new application,
    OpenBot Pilot, runs the same models on LiteRT on the phone's CPU, GPU or NPU, and a
    U-Net, trained on labels generated automatically from monocular depth following
    OpenBot-Fleet, segments the floor and the lane tape for an obstacle stop and a lane
    departure warning.

    _Results._ The single-frame model CIL-Mobile-Fast performed best on the track. It completed all 40 forward
    trials and 16 of 20 reversing trials, 56 of 60 in total, at 20 ms per frame (50 frames
    per second) on the phone. PilotNet, with seven times as many parameters, completed 33
    of 40 forward trials at the same speed and overfitted the training data more strongly.
    The recurrent model was the best model on every offline metric, but the weakest on the
    track, with 41 of 60 trials, and it needs 54 ms per frame. Offline metrics therefore did not
    predict the closed-loop result, which agrees with the observation of OpenBot.
    // TODO(user): add one or two sentences with the measured results of the extensions.
  ],
  keywords: ("smartphone", "RC car", "imitation learning", "OpenBot", "autopilot", "TFLite", "LiteRT", "U-Net", "ESP32"),
  abbreviations: (
    ("AI", "Artificial Intelligence"),
    ("BC", "Behavioural Cloning"),
    ("BN", "Batch Normalisation"),
    ("CIL", "Conditional Imitation Learning"),
    ("CNN", "Convolutional Neural Network"),
    ("ESC", "Electronic Speed Controller"),
    ("FPS", "Frames Per Second"),
    ("GPU", "Graphics Processing Unit"),
    ("MAE", "Mean Absolute Error"),
    ("MCU", "Microcontroller Unit"),
    ("ML", "Machine Learning"),
    ("MSE", "Mean Squared Error"),
    ("PWM", "Pulse-Width Modulation"),
    ("RC", "Radio-Controlled"),
    ("SLAM", "Simultaneous Localisation and Mapping"),
    ("TFLite", "TensorFlow Lite"),
    ("UART", "Universal Asynchronous Receiver-Transmitter"),
    ("USB", "Universal Serial Bus"),
  ),
)

#include "chapters/01_introduction.typ"
#include "chapters/02_learning.typ"
#include "chapters/03_platform.typ"
#include "chapters/04_extensions.typ"
#include "chapters/05_conclusion.typ"

#bibliography("references.bib", title: "References", style: "ieee")

#show: appendix
#include "chapters/appendix.typ"
