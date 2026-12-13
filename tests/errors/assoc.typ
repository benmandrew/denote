// error: has `assoc` but no `prec`
#import "/lib.typ": *
#let bad = symdef(none, "bad", args: 2, assoc: "left", notation: (a, b) => $#a + #b$)
