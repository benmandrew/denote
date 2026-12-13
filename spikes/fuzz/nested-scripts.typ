// In HTML, Typst merges a superscript on a subscripted base into <msubsup>,
// but the arg wrapper of a denote argument stops the merge (see README).
// Compile with --features html --format html.
#import "/tests/symbols.typ": *
#let plain(a) = $#a^(-1)$
$ x_1^(-1) $
$ plain(x_1) $
$ ginv(x_1) $
