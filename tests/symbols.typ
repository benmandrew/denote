// Symbols shared by the tests.
#import "/lib.typ": *

#let group = namespace("algebra/group")
#let gop = symdef(group, "op", args: 2, intent: "composed-with",
  notation: (a, b) => $#a #comp($compose$, class: "binary") #b$,
  speech: (a, b) => a + " composed with " + b)
#let ginv = symdef(group, "inv", args: 1, intent: "inverse:postfix", tight: true,
  notation: a => $#a^#comp($-1$)$,
  speech: a => "the inverse of " + a)
#let gid = symdef(group, "id", intent: "identity", notation: $e$, speech: "the identity")

// Same glyph as gop, different symbol.
#let fun = namespace("sets/function")
#let fcomp = symdef(fun, "comp", args: 2, intent: "composition",
  notation: (f, g) => $#f #comp($compose$, class: "binary") #g$,
  speech: (f, g) => f + " after " + g)
#let fapp = symdef(fun, "app", args: 2, tight: true, bracket: (true, false),
  intent: (f, x) => f + "(" + x + ")",
  notation: (f, x) => $#f (#x)$,
  speech: (f, x) => f + " of " + x)

#let num = namespace("arith")
#let nadd = symdef(num, "add", args: 2, intent: "plus", prec: 60, assoc: "left",
  notation: (a, b) => $#a #comp($+$, class: "binary") #b$,
  speech: (a, b) => a + " plus " + b)
#let nsub = symdef(num, "sub", args: 2, intent: "minus", prec: 60, assoc: "left",
  notation: (a, b) => $#a #comp($-$, class: "binary") #b$,
  speech: (a, b) => a + " minus " + b)
#let nmul = symdef(num, "mul", args: 2, intent: "times", prec: 70, assoc: "left",
  notation: (a, b) => $#a #comp($dot$, class: "binary") #b$,
  speech: (a, b) => a + " times " + b)
#let nneg = symdef(num, "neg", args: 1, intent: "negative", prec: 75,
  notation: a => $#comp($-$) #a$,
  speech: a => "negative " + a)
#let nle = symdef(num, "le", args: 2, prec: 30,
  notation: (a, b) => $#a #comp($<=$, class: "relation") #b$,
  speech: (a, b) => a + " is at most " + b)
#let ndiv = symdef(num, "div", args: 2, intent: "divide", tight: true, bracket: (false, false),
  notation: (a, b) => $frac(#a, #b)$,
  speech: (a, b) => "the fraction " + a + " over " + b + ", end fraction")

// A script notation; Typst merges its subscript with a base's superscript.
#let nidx = symdef(num, "idx", args: 2, tight: true, bracket: (true, false),
  notation: (a, b) => $#a _#b$, speech: (a, b) => a + " sub " + b)

// A large operator with limits. With its class the component keeps the
// operator's limits and spacing as a script base.
#let nsum = symdef(num, "sum", args: 3, bracket: (false, false, true), prec: 65,
  notation: (i, n, x) => $#comp($sum$, class: "large")_(#i)^(#n) #x$,
  speech: (i, n, x) => "the sum from " + i + " to " + n + " of " + x)

#let vx = vardef("x", notation: $x$)
#let vf = vardef("f", args: 1, tight: true, bracket: (false,),
  notation: x => $#comp($f$) (#x)$,
  speech: x => "f of " + x)
