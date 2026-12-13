// Compile time of the alt-text rewrite on N equations in one opaque block.
// typst compile --root ../.. --input case=CASE --input n=1000 context-alt-bench.typ out.pdf
// CASE is one of:
//   context      N equations with distinct bodies and distinct alt text in one `context` block.
//   same-alt     N equations with distinct bodies and the same alt text in one `context` block.
//   table        N distinct equations in a table.
//   none         as `context`, without the rewrite.
//   label-rules  as `none`, plus N show-set rules on labels that match nothing,
//                to separate the cost of a long style chain from the cost of
//                comparing bodies.
#import "/lib.typ": alt-text
#import "/tests/symbols.typ": gop, ginv, gid
#let case = sys.inputs.at("case", default: "context")
#let n = int(sys.inputs.at("n", default: "1000"))
#let eqs = if case == "same-alt" {
  // `metadata` has no reading, so each body differs and every alt text is the same.
  range(n).map(i => $ gop(a, ginv(b)) = gid #metadata(i) $)
} else {
  range(n).map(i => $ gop(#str(i), ginv(b)) = gid $)
}
#let doc = if case == "table" { table(columns: 1, ..eqs) } else { context eqs.join() }
#if case == "label-rules" {
  for i in range(n) { doc = { show label("x" + str(i)): set math.equation(alt: "x"); doc } }
}
#show: if case in ("none", "label-rules") { it => it } else { alt-text }
#doc
