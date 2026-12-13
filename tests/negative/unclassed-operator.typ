// Control: a lone operator wrapped without `math.class` loses its spacing in
// HTML. The spacing checker must report this file as different.
#import "/tests/pair.typ": pair
#let wrap(body) = context {
  if target() == "html" { html.elem("mrow", attrs: ("data-denote-comp": "x"), body) } else { body }
}
$ a #pair($+$, wrap($+$)) b $
