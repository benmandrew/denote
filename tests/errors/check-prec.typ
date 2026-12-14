// error: `check-prec` must be true or false
#import "/lib.typ": *
#let bad = symdef(none, "bad", args: 2, check-prec: none, notation: (a, b) => $#a + #b$)
