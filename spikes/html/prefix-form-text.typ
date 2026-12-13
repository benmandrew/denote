// Typst 0.15.1, plain Typst. In HTML export, `(-"t")` gives
//   <mrow><mo>(</mo><mrow><mo>−</mo><mtext>t</mtext></mrow><mo>)</mo></mrow>
// with no `form` on the minus. MathML Core counts <mtext> as space-like, so the
// inner <mrow> is an embellished operator in the middle of its row: infix, with
// 0.2222em on each side. Firefox 153 draws ( −t ); the PDF and Chrome 158 draw
// (−t). The second equation (<mi>, not space-like) is correct in both browsers.
// Draft upstream issue: typst-issue-prefix-form.md.
// Compile: typst compile --features html --format html prefix-form-text.typ
$ (-"t") $
$ (-t) $
