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
    _Motivation._ Research platforms for autonomous driving rely on expensive sensors and
    onboard computers, which puts them out of reach of most students and small laboratories.
    A smartphone, by contrast, combines a good camera, an inertial measurement unit and a
    processor that can run neural networks in real time, and a radio-controlled (RC) car is a
    capable vehicle at low cost, which makes testing and research on autopilots safer and
    quicker. Traditional computer vision pipelines are sensitive to the environment: a small
    change in the lighting or in the obstacles can easily break the algorithm, and the code
    needs continuous tuning. To address this, this thesis studies a deep learning approach
    that learns to drive directly from demonstrations.

    _Proposed approach._ The work builds on the open-source OpenBot platform and extends it
    from differential-drive robots to an Ackermann-steered RC car with forward and reverse
    driving. It adopts OpenBot's conditional imitation learning and compares two single-frame
    models with a sequence model that sees a short history of frames.

    _Methodology._ A WLtoys 144001 RC car was rebuilt with a standalone ESC, a standard
    steering servo, an ESP32-S3 microcontroller and 3D-printed mounts, so that a smartphone is
    the only sensor and computer on the vehicle. Driving data (56,492 frames, about 32
    minutes) were recorded on an indoor track with normal, noise-injected, recovery and
    takeover driving. Three end-to-end models are trained by imitation learning with a
    turn-weighted loss: OpenBot's single-frame network CIL-Mobile-Fast, OpenBot's
    implementation of NVIDIA's PilotNet, and a recurrent model adapted from DonkeyCar that
    sees three frames spanning 200 ms. The models are converted to TensorFlow Lite and run on
    the phone. They are evaluated offline and in closed loop on the track, following the
    protocol of OpenBot: six segments covering straights, a left and a right turn and
    reversing out of both branches, each driven ten times per model. As an extension, a U-Net,
    trained on automatically generated labels, provides obstacle detection and a lane
    departure warning from the phone's single camera.

    _Results._ The single-frame model CIL-Mobile-Fast performed best on the track. It
    completed all 40 forward trials and 16 of 20 reversing trials, 56 of 60 in total, at 4.8 ms
    per frame on the phone. PilotNet, with seven times as many parameters, completed 36 of 40
    forward trials at 10.8 ms per frame and overfitted the training data more strongly. The
    recurrent model was the best model on every offline metric and completed 50 of 60 trials
    at 12.0 ms per frame. Offline metrics therefore did not predict the closed-loop ranking,
    which agrees with the observation of OpenBot. The U-Net for obstacle detection and lane
    departure warning needs 14.1 ms per frame on the phone's GPU; on the car, it braked for
    the obstacle in all 20 trials, with the room light on and off, and warned of a lane
    departure for the correct side in all ten trials.
  ],
  keywords: ("smartphone", "RC car", "imitation learning", "end-to-end driving", "OpenBot",
    "autopilot", "TensorFlow Lite", "LiteRT", "U-Net", "ESP32"),
  abbreviations: (
    ("AI", "Artificial Intelligence"),
    ("BC", "Behavioural Cloning"),
    ("BEC", "Battery Eliminator Circuit"),
    ("BN", "Batch Normalisation"),
    ("CIL", "Conditional Imitation Learning"),
    ("CNN", "Convolutional Neural Network"),
    ("DAgger", "Dataset Aggregation"),
    ("ESC", "Electronic Speed Controller"),
    ("FPS", "Frames Per Second"),
    ("GPU", "Graphics Processing Unit"),
    ("HSV", "Hue, Saturation, Value"),
    ("IMU", "Inertial Measurement Unit"),
    ("LiDAR", "Light Detection and Ranging"),
    ("LSTM", "Long Short-Term Memory"),
    ("MAE", "Mean Absolute Error"),
    ("MCU", "Microcontroller Unit"),
    ("ML", "Machine Learning"),
    ("MSE", "Mean Squared Error"),
    ("NNAPI", "Android Neural Networks API"),
    ("NPU", "Neural Processing Unit"),
    ("PWM", "Pulse-Width Modulation"),
    ("RC", "Radio-Controlled"),
    ("RNN", "Recurrent Neural Network"),
    ("TFLite", "TensorFlow Lite"),
    ("UART", "Universal Asynchronous Receiver-Transmitter"),
    ("USB", "Universal Serial Bus"),
  ),
)

#include "chapters/01_introduction.typ"
#include "chapters/02_background.typ"
#include "chapters/03_platform.typ"
#include "chapters/04_learning.typ"
#include "chapters/05_evaluation.typ"
#include "chapters/06_extensions.typ"
#include "chapters/07_conclusion.typ"

#bibliography("references.bib", title: "References", style: "ieee")

#show: appendix
#include "chapters/appendix.typ"
