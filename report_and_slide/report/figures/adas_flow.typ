// Flow of the obstacle detection and lane departure warning (Chapter 6): automatic labels and
// training on the computer, the U-Net and the two rules on the phone. Drawn with fletcher, like
// system_architecture.typ.
#import "@preview/fletcher:0.5.8" as fletcher: diagram, node, edge

#let c-phone = rgb("#dbe8f6")
#let c-pc    = rgb("#dcefdc")
#let c-out   = rgb("#fbe3c8")

#let blk(pos, body, fill, name: none, w: 30mm) = node(
  pos, align(center, body), fill: fill, stroke: 0.6pt + luma(90), corner-radius: 2pt,
  inset: 4pt, width: w, name: name, shape: fletcher.shapes.rect,
)
#let group(nodes, fill) = node(
  enclose: nodes, fill: fill.lighten(55%), stroke: (paint: luma(120), thickness: 0.5pt,
  dash: "dashed"), corner-radius: 4pt, inset: 8pt,
)
#let lbl(body) = text(size: 6.5pt, fill: luma(50), body)
#let title(pos, body) = node(pos, text(size: 7.5pt, weight: "bold", body))
#let arr = "-|>"

#let adas-flow = {
  set text(size: 7.5pt)
  set par(justify: false)
  show raw: set text(size: 6.5pt)
  diagram(
    spacing: (8mm, 5mm),
    // training computer: automatic labels and training
    title((0, -0.8), [Training computer (offline)]),
    blk((0, 0), [*Recordings*\ obstacle runs, driving data], c-pc, name: <rec>),
    blk((0, 1), [*Depth*\ Depth Anything V2], c-pc, name: <depth>),
    blk((0, 2), [*Rough floor*\ depth-gradient rule], c-pc, name: <rough>),
    blk((0, 3), [*GrabCut*\ refined floor border], c-pc, name: <grab>),
    blk((0, 4), [*Lane tape*\ blue (HSV) on the floor], c-pc, name: <tape>),
    blk((0, 5), [*Labels*\ 256 × 96: other, floor, tape], c-pc, name: <labels>),
    blk((0, 6), [*U-Net training*\ TensorFlow → `.tflite`], c-pc, name: <train>),
    group((<rec>, <depth>, <rough>, <grab>, <tape>, <labels>, <train>), c-pc),

    // phone: segmentation and the two rules
    title((1.5, -0.8), [Smartphone (OpenBot Pilot)]),
    blk((1.5, 0), [*Camera*\ 1280 × 720], c-phone, name: <cam>),
    blk((1.5, 1), [*Crop*\ 256 × 96], c-phone, name: <crop>),
    blk((1.5, 2), [*U-Net*\ LiteRT, CPU], c-phone, name: <unet>),
    blk((1.5, 3), [*Mask*\ other, floor, tape per pixel], c-phone, name: <mask>),
    blk((1, 4.3), [*Obstacle detection*\ free rows in the corridor], c-phone, name: <obst>,
      w: 27mm),
    blk((2, 4.3), [*Lane departure*\ tape in the bottom zone], c-phone, name: <lane>, w: 27mm),
    blk((1, 5.5), [*Stop rule*\ < 30 rows for 100 ms], c-phone, name: <stop>, w: 27mm),
    blk((2, 5.5), [*Indicator off?*\ side with more tape], c-phone, name: <side>, w: 27mm),
    group((<cam>, <crop>, <unet>, <mask>, <obst>, <lane>, <stop>, <side>), c-phone),

    // what the driver and the car get
    blk((1, 6.9), [*Warn or brake*\ reverse pulse, forward throttle 0], c-out, name: <brake>,
      w: 27mm),
    blk((2, 6.9), [*Warning*\ ◀ LANE or LANE ▶], c-out, name: <warn>, w: 27mm),

    edge(<rec>, <depth>, arr),
    edge(<depth>, <rough>, arr, label: lbl[inverse depth], label-side: left),
    edge(<rough>, <grab>, arr),
    edge(<grab>, <tape>, arr),
    edge(<tape>, <labels>, arr),
    edge(<labels>, <train>, arr),
    edge(<train>, (0.5, 6), (0.5, 2), <unet>, arr),
    edge(<cam>, <crop>, arr),
    edge(<crop>, <unet>, arr),
    edge(<unet>, <mask>, arr),
    edge(<mask>, <obst>, arr),
    edge(<mask>, <lane>, arr),
    edge(<obst>, <stop>, arr),
    edge(<lane>, <side>, arr),
    edge(<stop>, <brake>, arr),
    edge(<side>, <warn>, arr),
  )
}
