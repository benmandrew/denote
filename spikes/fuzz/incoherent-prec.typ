// Precedence tables that print two different terms alike (see README).
// Compile with `--input v=` one of the keys below; each pair is the same page.
// `check-prec: false` turns off the check that stops the first three tables
// (tests/errors/prec-*.typ). The check does not see the last two, which
// compile with it on.
#import "/lib.typ": *
#set page(width: auto, height: auto, margin: 2pt)
#let ll = symdef(none, "ll", args: 2, check-prec: false, prec: 60, assoc: "left",
  notation: (a, b) => $#a #comp($+$, class: "binary") #b$)
#let rr = symdef(none, "rr", args: 2, check-prec: false, prec: 60, assoc: "right",
  notation: (a, b) => $#a #comp($+$, class: "binary") #b$)
#let ng = symdef(none, "ng", args: 1, check-prec: false, prec: 60, assoc: "left",
  notation: a => $#comp($-$)#a$)
#let iv = symdef(none, "iv", args: 1, check-prec: false, tight: true, prec: 10,
  notation: a => $#a^#comp($-1$)$)
#let pl = symdef(none, "pl", args: 2, check-prec: false, prec: 60,
  notation: (a, b) => $#a #comp($+$, class: "binary") #b$)
// Two prefix and postfix symbols with one argument at one level.
#let pre = symdef(none, "pre", args: 1, prec: 60, assoc: "left",
  notation: a => $#comp($-$)#a$)
#let post = symdef(none, "post", args: 1, prec: 60, assoc: "left",
  notation: a => $#a#comp($!$)$)
// Two symbols with the same notation at different levels.
#let lo = symdef(none, "lo", args: 2, prec: 60, assoc: "left",
  notation: (a, b) => $#a #comp($+$, class: "binary") #b$)
#let hi = symdef(none, "hi", args: 2, prec: 70, assoc: "left",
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
  // Not checked: prefix and postfix at one level.
  fix-1: $ pre(post(a)) $,
  fix-2: $ post(pre(a)) $,
  // Not checked: one notation at two levels.
  glyph-1: $ lo(hi(a, b), c) $,
  glyph-2: $ lo(a, hi(b, c)) $,
).at(sys.inputs.v)
