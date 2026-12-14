// Plain Typst: an outer script moves into an empty slot of a base `attach`
// (crates/typst-library/src/math/ir/resolve.rs:447), also through an
// equation. So the inverse of `a_b` and the subscript of `a^(-1)` print
// alike. A filled slot stays outside: `#($a^(-1)$)^(-1)` is nested. An outer
// script also passes a nested level to an empty slot below it, so the
// subscript of `a_b^(-1)` and the inverse of `(a_b)_c` print alike. Compile
// with --input v=NAME and compare the PDF pages (see README).
#set page(width: auto, height: auto, margin: 2pt)
#let cases = (
  sup-of-sub: $ #($a_b$)^(-1) $,
  sub-of-sup: $ #($a^(-1)$)_b $,
  merged: $ a_b^(-1) $,
  sup-of-sup: $ #($a^(-1)$)^(-1) $,
  sub-of-merged: $ #($a_b^(-1)$)_c $,
  sup-of-nested: $ #($ #($a_b$)_c $)^(-1) $,
)
#cases.at(sys.inputs.at("v", default: "merged"))
