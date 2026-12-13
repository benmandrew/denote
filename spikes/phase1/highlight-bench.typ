// Highlighting cost: labels vs state, on 1,000 equations (2,000 occurrences).
// Run: typst compile --input mode=<none|label|state> --input hl=<0|1> highlight-bench.typ out.pdf
#set page(width: 10cm, height: auto, margin: 2pt)
#let mode = sys.inputs.at("mode", default: "none")
#let hl = sys.inputs.at("hl", default: "0") == "1"
#let n = int(sys.inputs.at("n", default: "1000"))
#let colours = state("denote-colours", (:))
// A nested `$…$` inside maths drops its label, so label the equation body.
#let un(b) = if type(b) == content and b.func() == math.equation { b.body } else { b }
#let comp(id, body) = if mode == "label" {
  [#un(body)#label("denote:" + id)]
} else if mode == "state" {
  context {
    let c = colours.get().at(id, default: none)
    if c == none { body } else { text(fill: c, body) }
  }
} else { body }
#let gop(x, y) = $#x #comp("algebra/group?op", $compose$) #y$
#let ginv(x) = $#x^#comp("algebra/group?inv", $-1$)$
#if hl and mode == "label" {
  show label("denote:algebra/group?op"): set text(fill: red)
  show label("denote:algebra/group?inv"): set text(fill: blue)
  for i in range(n) [$gop(a, ginv(b))$ ]
} else {
  if hl and mode == "state" { colours.update((
    "algebra/group?op": red, "algebra/group?inv": blue)) }
  for i in range(n) [$gop(a, ginv(b))$ ]
}
