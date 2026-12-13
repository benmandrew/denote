// error: denote: the first argument must be a namespace
#import "/lib.typ": *
#let bad = symdef("algebra", "op", notation: $x$)
