// A large operator with limits as a component. Typst decides limits and the
// spacing after the operator from the script base's class, and a labelled
// base is a group with no class of its own: introspection tags surround a
// labelled element (crates/typst-library/src/math/ir/resolve.rs:175).
// Compile with --input v=NAME to PDF, and to HTML with --features html, and
// compare with v=ref (see README).
#import "/lib.typ": *
#set page(width: auto, height: auto, margin: 2pt)
#let s = $sum$.body
#let plain = symdef(none, "plain", args: 3, notation: (a, b, c) => $#comp($sum$)_(#a)^(#b) #c$)
#let large = symdef(none, "large", args: 3, notation: (a, b, c) => $#comp($sum$, class: "large")_(#a)^(#b) #c$)
#let cases = (
  ref: [$ sum_i^n x $ $sum_i^n x$],
  // A labelled sum, or a labelled class element: both lose the limits in
  // HTML and the thin space before x in PDF.
  label: [$ #[#s<q>]_i^n x $ $#[#s<q>]_i^n x$],
  label-outside: [$ #[#math.class("large", s)<q>]_i^n x $ $#[#math.class("large", s)<q>]_i^n x$],
  // The label inside the class element: the class sets the limits again.
  label-inside: [$ #math.class("large", [#s<q>])_i^n x $ $#math.class("large", [#s<q>])_i^n x$],
  // denote without and with a class on the component.
  comp: [$ plain(i, n, x) $ $plain(i, n, x)$],
  comp-large: [$ large(i, n, x) $ $large(i, n, x)$],
)
#cases.at(sys.inputs.at("v", default: "ref"))
