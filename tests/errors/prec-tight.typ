// error: print two terms alike (tight): iv is tight and its argument does not bind more loosely, so iv(pl(a, b)) can print like pl(a, iv(b))
#import "/lib.typ": *
#let pl = symdef(none, "pl", args: 2, prec: 60, notation: (a, b) => $#a + #b$)
#let iv = symdef(none, "iv", args: 1, tight: true, prec: 10, notation: a => $#a^(-1)$)
$ iv(pl(a, b)) $
