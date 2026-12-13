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
