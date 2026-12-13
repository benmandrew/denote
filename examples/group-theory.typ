// A short worked example of denote: group theory basics.
//   PDF:  typst compile --root .. --pdf-standard ua-1 group-theory.typ
//   HTML: typst compile --root .. --features html --format html group-theory.typ
#import "../lib.typ": *

#set document(title: [Group theory basics with denote])
#set text(lang: "en")
#set heading(numbering: "1.")
#set math.equation(numbering: "(1)")

// --- Declarations ----------------------------------------------------------
#let group = namespace("algebra/group")
#let fun = namespace("sets/function")

/// Group operation: `gop(a, b)` is $a compose b$.
#let gop = symdef(group, "op", args: 2, intent: "composed-with",
  notation: (a, b) => $#a #comp($compose$, class: "binary") #b$,
  speech: (a, b) => a + " composed with " + b)
/// Group inverse: `ginv(a)` is $a^(-1)$.
#let ginv = symdef(group, "inv", args: 1, intent: "inverse:postfix", tight: true,
  notation: a => $#a^#comp($-1$)$,
  speech: a => "the inverse of " + a)
/// Identity element.
#let gid = symdef(group, "id", intent: "identity", notation: $e$, speech: "the identity")
/// Function composition: same glyph as the group operation, different symbol.
#let fcomp = symdef(fun, "comp", args: 2, intent: "composition",
  notation: (f, g) => $#f #comp($compose$, class: "binary") #g$,
  speech: (f, g) => f + " after " + g)
/// Function application, delimited by its own parentheses.
#let fapp = symdef(fun, "app", args: 2, tight: true, bracket: (true, false),
  intent: (f, x) => f + "(" + x + ")",
  notation: (f, x) => $#f (#x)$,
  speech: (f, x) => f + " of " + x)

#let va = vardef("a", ns: group, notation: $a$)
#let vb = vardef("b", ns: group, notation: $b$)
#let vc = vardef("c", ns: group, notation: $c$)
#let vf = vardef("f", ns: fun, notation: $f$)
#let vg = vardef("g", ns: fun, notation: $g$)

// --- Styling (all optional) --------------------------------------------------
#show: alt-text
#show: links(gop, ginv, gid, fcomp)
#show: highlight((gop, rgb("#c0392b")), (fcomp, rgb("#2471a3")))
#hover-assets()

= Groups

#declare(gop)[A *group* is a set $G$ with an operation $gop(va, vb)$] that is associative,
$ gop(gop(va, vb), vc) = gop(va, gop(vb, vc)), $ <assoc>
#declare(gid)[has an identity element $gid$] with $gop(gid, va) = va = gop(va, gid)$,
and #declare(ginv)[gives every element an inverse $ginv(va)$] with
$ gop(va, ginv(va)) = gid = gop(ginv(va), va). $

The brackets in @assoc are added by `denote`: an argument that is itself a compound
occurrence is bracketed, unless its symbol is tight, as the inverse is.

= Inverses of products

Inverting a product reverses the order of the factors:
$ ginv(gop(va, vb)) = gop(ginv(vb), ginv(va)). $

= Two compositions

Group composition and #declare(fcomp)[function composition] share the glyph $compose$,
but `denote` tells them apart. With highlighting on, group composition is red and
function composition is blue:
$ fapp(fcomp(vf, vg), va) = fapp(vf, fapp(vg, va)). $

Every equation in this document has alt text generated from the declarations,
so it passes PDF/UA-1 without hand-written alt text. In HTML export, every
occurrence carries a MathML `intent` and its identity in `data-denote-symbol`.
