// Typst gives `-sin` a 1/6 em gap, written as the lspace of sin. In denote's
// HTML the argument is wrapped in <mrow arg>, where sin comes first, so Typst
// writes lspace="0em". Compile with --features html --format html.
#import "/tests/symbols.typ": *
$ -sin(a) $
$ nneg(sin(a)) $
// The same after an infix component in script style: `x_(a compose sin(a))`
// has the gap; in display style Typst writes none, so display is unaffected.
$ x_(a compose sin(a)) $
$ x_(gop(a, sin(a))) $
$ a compose sin(a) $
$ gop(a, sin(a)) $
// After a comma in a notation. In display style both give the sum
// lspace="0em". In script style Typst writes no lspace on the hand-written
// sum, so the browser's operator dictionary gives it 1/6 em, while in the
// wrapper the sum comes first and gets lspace="0em".
#let gg = symdef(none, "gg", args: 2, bracket: (false, false), notation: (a, b) => $#comp($gcd$, class: "large") (#a, #b)$)
#let ss = symdef(none, "ss", args: 3, notation: (i, n, x) => $#comp($sum$, class: "large")_(#i)^(#n) #x$)
$ gcd (a, sum_(i)^(n) x) $
$ gg(a, ss(i, n, x)) $
$ x_(gcd (a, sum_(i)^(n) x)) $
$ x_(gg(a, ss(i, n, x))) $
