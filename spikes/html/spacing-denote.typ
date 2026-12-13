#let wrap(attrs, body) = context {
  if target() == "html" { html.elem("mrow", attrs: attrs, body) } else { body }
}
#let arg(n, x) = wrap((data-denote-arg: n, arg: n), x)
#let comp(cls, x) = math.class(cls, wrap((data-denote-comp: ""), x))
#let gop(x, y) = wrap((data-denote: "g.op"), $#arg("l", x) #comp("binary", $compose$) #arg("r", y)$)
#let add(x, y) = wrap((data-denote: "add"), $#arg("l", x) #comp("binary", $+$) #arg("r", y)$)
#let addbad(x, y) = wrap((data-denote: "add"), $#arg("l", x) #wrap((data-denote-comp: ""), $+$) #arg("r", y)$)
$ gop(a, b^(-1)) $
$ add(a, -b) $
$ addbad(a, b) $
