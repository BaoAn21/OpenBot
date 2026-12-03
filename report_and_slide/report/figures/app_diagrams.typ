// Diagrams of the Android application (Chapter 5), drawn with fletcher in the style of
// architectures.typ. Colours: phone processing blue, model input orange, model grey,
// microcontroller and actuators green.
#import "@preview/fletcher:0.5.8" as fletcher: diagram, node, edge

#let c-phone = rgb("#dbe8f6")
#let c-cmd = rgb("#fbe3c8")
#let c-model = rgb("#ececec")
#let c-mcu = rgb("#dcefdc")

#let blk(pos, body, fill, name: none, w: auto) = node(
  pos, align(center, body), fill: fill, stroke: 0.6pt + luma(90), corner-radius: 2pt,
  inset: 5pt, width: w, name: name, shape: fletcher.shapes.rect,
)
#let arr = "-|>"

// One autopilot step, from the camera frame to the actuators. The top row runs on the
// phone from left to right, the bottom row continues from right to left to the car.
#let app-pipeline = {
  set text(size: 8pt)
  set par(justify: false)
  show raw: set text(size: 8pt)
  diagram(
    spacing: (6mm, 9mm),
    blk((0, 0), [Camera\ CameraX, ~30 fps], c-phone, w: 26mm),
    blk((1, 0), [Frame selection\ skip if inference busy], c-phone, w: 26mm),
    blk((2, 0), [Preprocessing\ crop top third,\ scale to 256 × 96], c-phone, w: 26mm),
    blk((3, 0), [TFLite model\ $(hat(s), hat(t)) in [-1, 1]$\ × 255], c-model, w: 26mm),
    blk((3, -1), [Indicator state\ (command $c$)], c-cmd, w: 26mm),
    blk((3, 1), [Throttle mode\ and direction clamp], c-phone, w: 26mm),
    blk((2, 1), [USB serial\ 115200 baud\ `c<s>,<t>`], c-phone, w: 26mm),
    blk((2, 2), [Heartbeat timer\ `h750` every 250 ms], c-phone, w: 26mm),
    blk((1, 1), [T-Display-S3\ firmware], c-mcu, w: 26mm),
    blk((0, 1), [Steering servo\ and ESC\ (RC pulses)], c-mcu, w: 26mm),

    edge((0, 0), (1, 0), arr),
    edge((1, 0), (2, 0), arr),
    edge((2, 0), (3, 0), arr),
    edge((3, -1), (3, 0), arr),
    edge((3, 0), (3, 1), arr),
    edge((3, 1), (2, 1), arr),
    edge((2, 2), (2, 1), arr),
    edge((2, 1), (1, 1), arr),
    edge((1, 1), (0, 1), arr),
  )
}

// The frame history of a sequence model: every camera frame is recorded, inference runs
// only on some of them, and the stack is taken at the training ages 200, 100 and 0 ms.
#let frame-history = {
  set text(size: 8pt)
  set par(justify: false)
  let n = 10
  let picked = (3, 6, 9)
  let ages = ("200 ms", "100 ms", "0 ms")
  let inferred = (1, 5, 9)
  diagram(
    spacing: (2.5mm, 5mm),
    node((-2, 0), align(right)[Camera frames\ (every 33 ms)]),
    node((-2, 1), align(right)[Inference]),
    ..range(n).map(i => node(
      (i, 0), [], name: label("f" + str(i)), width: 8mm, height: 6mm,
      shape: fletcher.shapes.rect, corner-radius: 1pt, stroke: 0.6pt + luma(90),
      fill: if i in picked { c-phone } else { white },
    )),
    ..picked.zip(ages).map(((i, a)) => node((i, -1), a)),
    ..inferred.map(i => node(
      (i, 1), [], name: label("i" + str(i)), shape: circle, radius: 2.2pt,
      fill: if i == 9 { black } else { luma(150) }, stroke: none,
    )),
    ..picked.map(i => edge(label("i9"), label("f" + str(i)), arr,
      bend: if i == 9 { 0deg } else if i == 6 { 25deg } else { 18deg })),
    edge((0, 2), (9, 2), "-|>", stroke: 0.5pt + luma(120),
      text(fill: luma(90))[time (newest frame on the right)], label-side: right),
  )
}
