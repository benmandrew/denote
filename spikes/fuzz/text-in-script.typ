// In script style a space next to text is a 0.2222 em gap: `a compose "t"`
// and `a compose"t"` differ in a subscript, in PDF and HTML. denote keeps the
// gap in PDF but loses it in HTML, where the <mrow arg> wrapper means the
// space is no longer next to text. Compile with --input v=spaced|tight|denote,
// and with --features html --format html.
#import "/tests/symbols.typ": *
#set page(width: auto, height: auto, margin: 2pt)
#let cases = (
  spaced: $ x_(a compose #"t") $,
  tight: $ x_(a compose#"t") $,
  denote: $ x_(gop(a, #"t")) $,
)
#cases.at(sys.inputs.at("v", default: "spaced"))
