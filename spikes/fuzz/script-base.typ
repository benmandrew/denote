// A label or metadata on the base of a subscript changes the layout when the
// base glyph has maths kerning (P), but not when it has none (x). Compile with
// --input v=NAME and compare the PDF pages with v=ref (see README).
#import "/lib.typ": *
#set page(width: auto, height: auto, margin: 2pt)
#let cases = (
  ref: $ P_e $,
  label: $ #[#[$P$].body<lbl>]_e $,
  metadata: $ #[#metadata(none)P]_e $,
  comp: $ #comp($P$)_e $,
  ref-x: $ x_e $,
  comp-x: $ #comp($x$)_e $,
  ref-sup: $ P^e $,
  comp-sup: $ #comp($P$)^e $,
)
#cases.at(sys.inputs.at("v", default: "ref"))
