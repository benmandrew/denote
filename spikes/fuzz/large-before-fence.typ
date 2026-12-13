// A large operator before a bracketed argument in HTML. Compile with
// --features html --format html, with --input v=ref and v=denote, and compare
// the markup between the operator and the bracket (see README).
#import "/lib.typ": *
#set page(width: auto, height: auto, margin: 2pt)
#let lsum = symdef(none, "lsum", args: 3, bracket: (false, false, true),
  notation: (i, n, x) => $#comp($sum$, class: "large")_(#i)^(#n) #x$)
#let plus = symdef(none, "plus", args: 2, prec: 10,
  notation: (a, b) => $#a #comp($+$, class: "binary") #b$)
#let cases = (
  ref: $ sum_(i)^(n) (x + 1) $,
  denote: $ lsum(i, n, plus(x, 1)) $,
)
#cases.at(sys.inputs.at("v", default: "ref"))
