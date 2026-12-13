// In HTML, a component that is a large operator with limits loses them:
// Typst decides limits from the base, and the component wrapper hides the
// operator (see README). Compile with --features html --format html.
#import "/lib.typ": *
#let total = symdef(none, "total", args: 3, bracket: (false, false, true),
  notation: (a, b, c) => $#comp($sum$)_(#a)^(#b) #c$)
$ sum_(i)^(n) x $
$ total(i, n, x) $
