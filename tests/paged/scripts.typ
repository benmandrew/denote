// Pairs that must be identical in PDF without the html feature. With the
// feature, or in HTML, they differ for reasons recorded in findings.md.
#import "/tests/symbols.typ": *
#import "/tests/pair.typ": pair
#set page(width: auto, height: auto, margin: 2pt)

// An occurrence with a subscript as the base of a superscript: Typst
// merges the scripts, as in `x_i^2`.
#pair($ a_b^(-1) $, $ ginv(nidx(a, b)) $)
#pair($ P_b^(-1) $, $ ginv(nidx(P, b)) $)
#pair($ a_b^(-1) + c $, $ nadd(ginv(nidx(a, b)), c) $)
// Any other merge would print like the term above, so the base gets
// brackets.
#pair($ (a^(-1))_b $, $ nidx(ginv(a), b) $)
// The same, with the outer script written by hand.
#pair($ a^(-1)_b $, $ ginv(a)_b $)
// An argument with scripts as the base of an occurrence's script.
#pair($ x_1^(-1) $, $ ginv(x_1) $)
