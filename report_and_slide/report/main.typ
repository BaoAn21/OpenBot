#import "template.typ": thesis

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
    and  onboard computers, which puts them out of reach of most students
    and small laboratories. A smartphone, by contrast, combines a good camera, IMU
    and a processor that can run neural networks in real time, and a
    radio-controlled (RC) car provides good vehicle at low cost, making autopilot testing
    and research safer and quicker
    In the previous part of this project, I tried using traditional Computer Vision technique
    to achieve autopilot, however, this technique is sensitive with envinronment, slightly changing
    in lightning condition or small change in obstacle easily break the algorithm, and the code
    need continuous tuning and fixing. In order to fix that, this thesis will research about 
    Deep Learning approach, which can learn generalize

    _Proposed approach._ Based on the open-source OpenBot platform. I will using it idea of
    immitation learning and comparison between single frame model vs sequence model.

    _Methodology._ Driving data were recorded on an indoor track:
    Two end-to-end policies are trained by imitation learning and compared:
    OpenBot's single-frame network CIL-Mobile-Fast, and a recurrent model adapted from
    DonkeyCar that sees a short sequence of frames and was extended with a command input.
    Both are trained with OpenBot's turn-weighted loss, converted to TensorFlow Lite and run
    on the phone. They are evaluated offline on held-out recordings and in closed loop on
    the track, following OpenBot's evaluation protocol of six segments per trial over
    three trials, by success rate, distance driven, boundary crossings and inference speed.

    _Results._ TODO: closed-loop success rate and distance of the two policies, which
    model performed better and on which manoeuvres, inference speed on the phone, and the
    main limitation observed (e.g. sensitivity to lighting or the reverse manoeuvre).
  ],
  keywords: ("smartphone", "RC car", "imitation learning", "OpenBot", "autopilot", "TFLite", "ESP32"),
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
    ("TFLite", "TensorFlow Lite"),
    ("UART", "Universal Asynchronous Receiver-Transmitter"),
    ("USB", "Universal Serial Bus"),
  ),
)

#include "chapters/01_introduction.typ"
#include "chapters/02_background.typ"
#include "chapters/03_hardware.typ"
#include "chapters/04_firmware.typ"
#include "chapters/05_android_app.typ"
#include "chapters/06_dataset.typ"
#include "chapters/07_models.typ"
#include "chapters/08_results.typ"
#include "chapters/09_conclusion.typ"

#bibliography("references.bib", title: "References", style: "ieee")
