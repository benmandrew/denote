// error: print two terms alike (assoc): one level holds two symbols with different `assoc`, so ll(rr(a, b), c) can print like rr(a, ll(b, c))
#import "/lib.typ": *
#let ll = symdef(none, "ll", args: 2, prec: 60, assoc: "left", notation: (a, b) => $#a + #b$)
#let rr = symdef(none, "rr", args: 2, prec: 60, assoc: "right", notation: (a, b) => $#a + #b$)
$ ll(rr(a, b), c) $
