#let wrap(tag, attrs, body) = context {
  if target() == "html" { html.elem(tag, attrs: attrs, body) } else { body }
}
// A: component alone in a wrapper
$ a #wrap("mrow", (data-sym: "g.op"), $compose$) b $
// B: class on the outside of the wrapper
$ a #math.class("binary", wrap("mrow", (data-sym: "g.op"), $compose$)) b $
// C: html.elem directly, no context
$ a #math.class("binary", html.elem("mrow", attrs: (data-sym: "g.op"), $compose$)) b $
