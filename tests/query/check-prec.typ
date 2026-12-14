// query: query(<denote-occ>).map(it => it.value).map(v => (v.symbol, v.prec, v.assoc, v.at("check-prec")))
// The three tables of `errors/prec-*.typ` compile when either symbol of the
// pair opts out of the check.
#import "/lib.typ": *
#let ll = symdef(none, "ll", args: 2, prec: 60, assoc: "left", notation: (a, b) => $#a + #b$)
#let rr = symdef(none, "rr", args: 2, prec: 60, assoc: "right", check-prec: false, notation: (a, b) => $#a + #b$)
#let ng = vardef("ng", args: 1, prec: 60, assoc: "left", check-prec: false, notation: a => $-#a$)
#let pl = symdef(none, "pl", args: 2, prec: 60, notation: (a, b) => $#a + #b$)
#let iv = symdef(none, "iv", args: 1, tight: true, prec: 10, check-prec: false, notation: a => $#a^(-1)$)
$ ll(rr(a, b), c) $
$ ng(ll(a, b)) $
$ iv(pl(a, b)) $
