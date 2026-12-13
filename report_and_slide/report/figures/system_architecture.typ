// System architecture of the platform (Chapter 3): the phone, the vehicle and the training
// computer, with the data flow between them. Drawn with fletcher, like architectures.typ.
#import "@preview/fletcher:0.5.8" as fletcher: diagram, node, edge

#let c-phone = rgb("#dbe8f6")
#let c-car   = rgb("#fbe3c8")
#let c-pc    = rgb("#dcefdc")
#let c-in    = rgb("#ececec")

#let blk(pos, body, fill, name: none, w: 27mm) = node(
  pos, align(center, body), fill: fill, stroke: 0.6pt + luma(90), corner-radius: 2pt,
  inset: 4pt, width: w, name: name, shape: fletcher.shapes.rect,
)
#let group(nodes, title, fill) = node(
  enclose: nodes, fill: fill.lighten(55%), stroke: (paint: luma(120), thickness: 0.5pt,
  dash: "dashed"), corner-radius: 4pt, inset: 8pt,
)
#let lbl(body) = text(size: 6.5pt, fill: luma(50), body)
#let title(pos, body) = node(pos, text(size: 7.5pt, weight: "bold", body))
#let arr = "-|>"

#let system-architecture = {
  set text(size: 7.5pt)
  set par(justify: false)
  show raw: set text(size: 6.5pt)
  diagram(
    spacing: (11mm, 6mm),
    // training computer
    title((0, -0.8), [Training computer]),
    blk((0, 0), [*Web application*\ inbox, sessions], c-pc, name: <web>),
    blk((0, 1), [*Training*\ TensorFlow, GPU], c-pc, name: <train>),
    blk((0, 2), [*Publishing*\ `.tflite` models], c-pc, name: <pub>),
    group((<web>, <train>, <pub>), [], c-pc),
    // phone
    title((1.5, -0.8), [Smartphone (Xiaomi 14T)]),
    blk((1, 0), [*Data logger*\ frames, controls, command], c-phone, name: <logger>),
    blk((2, 0), [*Camera*\ 1280 × 720], c-phone, name: <cam>),
    blk((2, 1), [*Preprocessing*\ crop, 256 × 96], c-phone, name: <pre>),
    blk((2, 2), [*Driving model*\ TensorFlow Lite], c-phone, name: <model>),
    blk((2, 3), [*Autopilot Session*\ direction, takeover], c-phone, name: <session>),
    blk((2, 4), [*Serial link*\ USB host], c-phone, name: <serial>),
    group((<logger>, <cam>, <pre>, <model>, <session>, <serial>), [], c-phone),
    blk((1, 5.3), [*Gamepad*\ Bluetooth], c-in, name: <pad>, w: 24mm),
    // vehicle
    title((3.4, 2.2), [Vehicle (WLtoys 144001)]),
    blk((3.4, 3), [*Display*\ turn signals, reverse], c-car, name: <disp>),
    blk((3.4, 4), [*ESP32-S3*\ firmware], c-car, name: <mcu>),
    blk((3.0, 5.1), [*Servo*\ steering], c-car, name: <servo>, w: 17mm),
    blk((3.8, 5.1), [*ESC*\ motor], c-car, name: <esc>, w: 17mm),
    blk((3.8, 6.1), [*Battery*], c-car, name: <bat>, w: 17mm),
    group((<disp>, <mcu>, <servo>, <esc>, <bat>), [], c-car),

    edge(<cam>, <pre>, arr),
    edge(<pre>, <model>, arr),
    edge(<model>, <session>, arr, label: lbl[$hat(s), hat(t)$], label-side: left),
    edge(<session>, <serial>, arr),
    edge(<cam>, <logger>, arr),
    edge(<pad>, (1, 3), <session>, arr, label: lbl[driving, command], label-side: left,
      label-pos: 0.35),
    edge(<serial>, <mcu>, arr, label: lbl[USB-C: `c`, `i`, `h`], label-side: left),
    edge(<mcu>, <disp>, arr),
    edge(<mcu>, <servo>, arr),
    edge(<mcu>, <esc>, arr, label: lbl[PWM], label-side: left),
    edge(<bat>, <esc>, arr, stroke: (dash: "dotted")),
    edge(<logger>, <web>, arr, label: lbl[recordings], label-side: left),
    edge(<web>, <train>, arr),
    edge(<train>, <pub>, arr),
    edge(<pub>, <model>, arr, label: lbl[models], label-side: left, label-pos: 0.3),
  )
}
