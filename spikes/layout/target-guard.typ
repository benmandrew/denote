#set page(width: auto, height: auto, margin: 2pt)
#let wrap(tag, attrs, body) = context {
  if target() == "html" { html.elem(tag, attrs: attrs, body) } else { body }
}
#let gop(x, y) = wrap("mrow", (intent: "compose($l,$r)"), $#wrap("mrow", (arg: "l"), x) #wrap("mo", (data-sym: "g.op"), $compose$) #wrap("mrow", (arg: "r"), y)$)
$ gop(a, b^(-1)) $
