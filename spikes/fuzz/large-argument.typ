// Typst gives `-sin` a 1/6 em gap, written as the lspace of sin. In denote's
// HTML the argument is wrapped in <mrow arg>, where sin comes first, so Typst
// writes lspace="0em". Compile with --features html --format html.
#import "/tests/symbols.typ": *
$ -sin(a) $
$ nneg(sin(a)) $
