// Precedence tables that print two different terms alike (see README).
// Compile with `--input v=` one of the keys below; each pair is the same page.
#import "/lib.typ": *
#set page(width: auto, height: auto, margin: 2pt)
#let ll = symdef(none, "ll", args: 2, prec: 60, assoc: "left",
  notation: (a, b) => $#a #comp($+$, class: "binary") #b$)
#let rr = symdef(none, "rr", args: 2, prec: 60, assoc: "right",
  notation: (a, b) => $#a #comp($+$, class: "binary") #b$)
#let ng = symdef(none, "ng", args: 1, prec: 60, assoc: "left",
  notation: a => $#comp($-$)#a$)
#let iv = symdef(none, "iv", args: 1, tight: true, prec: 10,
  notation: a => $#a^#comp($-1$)$)
#let pl = symdef(none, "pl", args: 2, prec: 60,
  notation: (a, b) => $#a #comp($+$, class: "binary") #b$)
#(
  // One level, "left" and "right".
  assoc-1: $ ll(rr(a, b), c) $,
  assoc-2: $ rr(a, ll(b, c)) $,
  // A unary and a binary symbol at one level.
  unary-1: $ ng(ll(a, b)) $,
  unary-2: $ ll(ng(a), b) $,
  // A tight symbol below its argument.
  tight-1: $ iv(pl(a, b)) $,
  tight-2: $ pl(a, iv(b)) $,
).at(sys.inputs.v)
