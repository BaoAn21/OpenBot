// Figures of Chapter 1: the system overview, coloured by the chapter that describes each
// part, and the closed-loop results as a bar chart.
#import "@preview/fletcher:0.5.8" as fletcher: diagram, node, edge

#let c-ch2 = rgb("#cfe2f7")  // Chapter 2: learning (data, models, training)
#let c-ch3 = rgb("#fbe0c3")  // Chapter 3: vehicle platform and deployment
#let c-ch4 = rgb("#d6efd2")  // Chapter 4: extensions

#let blk(pos, body, fill, name: none, w: 25mm, dash: none) = node(
  pos, align(center, body), fill: fill,
  stroke: (paint: luma(90), thickness: 0.6pt, dash: dash),
  corner-radius: 3pt, inset: 5pt, width: w, name: name, shape: fletcher.shapes.rect,
)
#let lbl(body) = text(size: 6.5pt, fill: luma(60), body)
#let arr = "-|>"

#let system-overview = {
  set text(size: 8pt)
  diagram(
    spacing: (5.5mm, 8mm),
    // training computer
    blk((1, 0), [*Training computer*\ dataset, training], c-ch2, w: 30mm),
    blk((3, 0), [*Web application*\ sessions, runs, publishing], c-ch3, w: 30mm),
    // phone and car
    blk((0, 1), [*Phone camera*\ 1280 × 720 frames], c-ch3),
    blk((1, 1), [*Driving model*\ TensorFlow Lite], c-ch2),
    blk((2, 1), [*Android app*\ Autopilot Session], c-ch3),
    blk((3, 1), [*ESP32-S3*\ firmware], c-ch3),
    blk((3, 2), [*Servo, ESC*\ steering, motor], c-ch3, w: 25mm),
    blk((2, 2), [*Gamepad*\ driving, command], c-ch3, w: 28mm),
    // extensions
    blk((1, 3), [*U-Net*\ floor and lane tape], c-ch4, w: 30mm, dash: "dashed"),
    blk((2, 3), [*OpenBot Pilot app*\ LiteRT: CPU, GPU, NPU], c-ch4, w: 34mm, dash: "dashed"),

    edge((0, 1), (1, 1), arr, label: lbl[256 × 96], label-side: left),
    edge((1, 1), (2, 1), arr, label: lbl[$hat(s), hat(t)$], label-side: left),
    edge((2, 1), (3, 1), arr, label: lbl[USB serial], label-side: left),
    edge((3, 1), (3, 2), arr, label: lbl[PWM], label-side: left),
    edge((2, 2), (2, 1), arr),
    edge((2, 1), (3, 0), arr, label: lbl[recordings], label-side: right),
    edge((3, 0), (1, 0), "<|-|>", label: lbl[sessions, models], label-side: right),
    edge((1, 0), (1, 1), arr, label: lbl[`.tflite`], label-side: right),
    edge((0, 1), (0, 3), (1, 3), arr, stroke: (dash: "dashed")),
    edge((1, 3), (2, 3), arr, stroke: (dash: "dashed"), label: lbl[mask], label-side: left),
    edge((2, 3), (3.8, 3), (3.8, 1), (3, 1), arr, stroke: (dash: "dashed"),
      label: lbl[same protocol], label-side: right),
  )
}

#let chapter-legend = {
  set text(size: 8pt)
  let item(fill, body, dash: none) = box(baseline: 20%, rect(width: 9pt, height: 9pt,
    fill: fill, stroke: (paint: luma(90), thickness: 0.6pt, dash: dash))) + h(3pt) + body
  item(c-ch2)[Chapter 2] + h(14pt) + item(c-ch3)[Chapter 3] + h(14pt) + item(c-ch4,
    dash: "dashed")[Chapter 4]
}

// Successful closed-loop trials out of ten per segment (Table of the closed-loop results).
#let closed-loop-data = (
  ("CIL-Mobile-Fast", rgb("#2f6db5"), (10, 10, 10, 10, 8, 8)),
  ("PilotNet", rgb("#e08a2c"), (10, 3, 10, 10, none, none)),
  ("Recurrent model", rgb("#3c9a4a"), (9, 9, 8, 1, 9, 5)),
)

#let closed-loop-chart = {
  set text(size: 8pt)
  let bh = 3.6cm  // height of 10 trials
  let bw = 4.2mm  // bar width
  let bar(v, fill) = if v == none {
    box(width: bw, height: bh + 9pt, align(bottom + center, text(size: 6.5pt, fill: luma(110))[–]))
  } else {
    box(width: bw, height: bh + 9pt, align(bottom + center, stack(dir: ttb, spacing: 1.5pt,
      text(size: 6.5pt)[#v], rect(width: bw, height: bh * v / 10,
        fill: fill, stroke: none))))
  }
  let segments = ("S1", "S2", "S3", "S4", "S5", "S6")
  let group(i) = stack(dir: ltr, spacing: 1pt,
    ..closed-loop-data.map(m => bar(m.at(2).at(i), m.at(1))))
  grid(
    columns: (auto, auto),
    column-gutter: 4pt,
    row-gutter: 5pt,
    align: (right + bottom, left + bottom),
    box(height: bh + 9pt, align(horizon, rotate(-90deg, reflow: true)[Successful trials (of 10)])),
    box(stroke: (left: 0.6pt, bottom: 0.6pt), inset: (left: 4pt, bottom: 0pt),
      stack(dir: ltr, spacing: 7mm, ..range(6).map(group))),
    [],
    stack(dir: ltr, spacing: 7mm, h(4pt),
      ..segments.map(s => box(width: 3 * bw + 2pt, align(center, s)))),
    [],
    align(center, closed-loop-data.map(m => box(baseline: 20%, rect(width: 9pt, height: 9pt,
      fill: m.at(1), stroke: none)) + h(3pt) + m.at(0)).join(h(12pt))),
  )
}
