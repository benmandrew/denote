// Plain Typst: the widths for the draft issue typst-issue-label-script.md.
// Run: typst eval 'query(<out>).first().value' --in fuzz/label-kerning.typ
#let P = $P$.body
#let x = $x$.body
#let w(c) = calc.round(measure(c).width.pt(), digits: 3)
#context [#metadata((
  plain: w($ P_e $),
  labelled: w($ #[#P<l>]_e $),
  plain-x: w($ x_e $),
  labelled-x: w($ #[#x<l>]_e $),
))<out>]
