// In script style, text before a literal `]` in `lr` lays out wider than
// before `sym.bracket.r`, which is what a component holds (see README).
// Compile with `--input v=` one of the keys below.
#set page(width: auto, height: auto, margin: 2pt)
#let (lb, rb) = (sym.bracket.l, sym.bracket.r)
#(
  script-literal: $ x_(lr([ a, #"t" ])) $,
  script-symbol: $ x_(lr(#lb a, #"t" #rb)) $,
  display-literal: $ lr([ a, #"t" ]) $,
  display-symbol: $ lr(#lb a, #"t" #rb) $,
  letter-literal: $ x_(lr([ a, t ])) $,
  letter-symbol: $ x_(lr(#lb a, t #rb)) $,
  bar-literal: $ x_(lr(| a, #"t" |)) $,
  bar-symbol: $ x_(lr(#sym.bar.v a, #"t" #sym.bar.v)) $,
).at(sys.inputs.v)
