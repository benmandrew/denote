// Pairs that must be identical in PDF without the html feature. With the
// feature, or in HTML, they differ for reasons recorded in findings.md.
#import "/tests/symbols.typ": *
#import "/tests/pair.typ": pair
#set page(width: auto, height: auto, margin: 2pt)

// An occurrence with scripts as a script base: Typst merges the scripts.
#pair($ a^(-1)_b $, $ nidx(ginv(a), b) $)
#pair($ P^(-1)_b $, $ nidx(ginv(P), b) $)
#pair($ a^(-1)_b + c $, $ nadd(nidx(ginv(a), b), c) $)
// The same, with the outer script written by hand.
#pair($ a^(-1)_b $, $ ginv(a)_b $)
// An argument with scripts as the base of an occurrence's script.
#pair($ x_1^(-1) $, $ ginv(x_1) $)
