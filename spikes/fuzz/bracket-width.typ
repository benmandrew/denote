// Plain Typst: why `x_(lr([a, #"t"]))` and the same with `sym.bracket.l` and
// `sym.bracket.r` differ in width. With literal brackets the comma is inside a
// delimited group and the space after it stays. With symbols the comma
// separates the arguments of `lr`, which joins them with a bare comma
// (`crates/typst-library/src/math/lr.rs`, line 33), so the space is lost. In
// script style a space next to text is a gap (`text-in-script.typ`). Escaping
// the comma keeps the space. Not a Typst bug.
// Run: typst eval 'query(<out>).first().value' --in fuzz/bracket-width.typ
#let (lb, rb) = (sym.bracket.l, sym.bracket.r)
#let w(c) = calc.round(measure(c).width.pt(), digits: 3)
#context [#metadata((
  literal: w($ x_(lr([a, #"t"])) $),
  literal-no-space: w($ x_(lr([a,#"t"])) $),
  symbol: w($ x_(lr(#lb a, #"t" #rb)) $),
  symbol-escaped-comma: w($ x_(lr(#lb a\, #"t" #rb)) $),
  display-literal: w($ lr([a, #"t"]) $),
  display-symbol: w($ lr(#lb a, #"t" #rb) $),
))<out>]
