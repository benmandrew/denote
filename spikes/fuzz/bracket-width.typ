// Plain Typst: the widths for the draft issue typst-issue-text-bracket.md.
// Run: typst eval 'query(<out>).first().value' --in fuzz/bracket-width.typ
#let (lb, rb) = (sym.bracket.l, sym.bracket.r)
#let w(c) = calc.round(measure(c).width.pt(), digits: 3)
#context [#metadata((
  same-char: str(rb) == "]",
  script-literal: w($ x_(lr([a, #"t"])) $),
  script-symbol: w($ x_(lr(#lb a, #"t" #rb)) $),
  display-literal: w($ lr([a, #"t"]) $),
  display-symbol: w($ lr(#lb a, #"t" #rb) $),
  no-comma-literal: w($ x_(lr([a #"t"])) $),
  no-comma-symbol: w($ x_(lr(#lb a #"t" #rb)) $),
  letter-literal: w($ x_(lr([a, t])) $),
  letter-symbol: w($ x_(lr(#lb a, t #rb)) $),
))<out>]
