// error: print two terms alike (unary): one level holds a symbol with one argument and one with more, and both have `assoc`, so ng(ll(a, b)) can print like ll(ng(a), b)
#import "/lib.typ": *
#let ll = symdef(none, "ll", args: 2, prec: 60, assoc: "left", notation: (a, b) => $#a + #b$)
#let ng = symdef(none, "ng", args: 1, prec: 60, assoc: "left", notation: a => $-#a$)
$ ng(ll(a, b)) $
