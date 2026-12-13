// Dimensions of the track (Chapter 4), drawn with cetz. Coordinates are in metres; the
// corridor and branch sizes are the measured ones, the size of the central block is not.
#import "@preview/cetz:0.3.4": canvas, draw

#let tape = rgb("#2f6db5")
#let dim = luma(90)

#let track-dimensions = canvas(length: 2.6cm, {
  import draw: *

  // dimension line with arrows at both ends and a label beside it
  let dimension(a, b, label, anchor, offset, size: 8pt) = {
    line(a, b, stroke: 0.6pt + dim, mark: (start: "straight", end: "straight", scale: 0.6))
    let mid = ((a.at(0) + b.at(0)) / 2 + offset.at(0), (a.at(1) + b.at(1)) / 2 + offset.at(1))
    content(mid, text(size: size, fill: dim, label), anchor: anchor, padding: 0)
  }

  // wall on the left, along the whole corridor
  line((0, -0.25), (0, 2.75), stroke: 2pt + luma(40))
  content((-0.05, 2.65), text(size: 8pt)[Wall], anchor: "east")

  // central block between the two branches
  rect((0.3, 0.2), (1.3, 2.3), stroke: 0.8pt + luma(40), fill: luma(235))
  content((0.8, 1.25), text(size: 8pt)[Central block])

  // tape lines closing branch B (bottom) and branch A (top)
  line((0.3, -0.12), (0.3, 0), (0.8, 0), stroke: 1.6pt + tape)
  line((0.3, 2.62), (0.3, 2.5), (0.8, 2.5), stroke: 1.6pt + tape)

  content((0.55, 2.4), text(size: 8pt, weight: "bold")[A])
  content((0.55, 0.1), text(size: 8pt, weight: "bold")[B])

  // corridor length and width
  dimension((-0.2, 0), (-0.2, 2.5), [2.5 m], "east", (-0.03, 0))
  line((-0.24, 0), (0.3, 0), stroke: (paint: dim, thickness: 0.4pt, dash: "dotted"))
  line((-0.24, 2.5), (0.3, 2.5), stroke: (paint: dim, thickness: 0.4pt, dash: "dotted"))
  dimension((0, 1.0), (0.3, 1.0), [0.3 m], "south", (0, 0.04), size: 7pt)

  // branch length and width (branch A; branch B has the same size)
  dimension((0.3, 2.75), (0.8, 2.75), [0.5 m], "south", (0, 0.03))
  dimension((0.9, 2.3), (0.9, 2.5), [0.2 m], "west", (0.03, 0))
})
