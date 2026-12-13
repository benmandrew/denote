#set page(width: auto, height: auto, margin: 2pt)
#let mode = sys.inputs.at("mode", default: "denote")
#let hl = sys.inputs.at("hl", default: "0") == "1"
#let un(b) = if type(b) == content and b.func() == math.equation { b.body } else { b }
#let comp(b) = [#[#metadata("denote-comp")#un(b)]<denote-comp>]
#let occ(id, body) = {
  show <denote-comp>: it => [#metadata(id)<denote-comp-id>#it.children.slice(1).join()#label("denote:" + id)]
  body
}
#let gop(x, y) = occ("op", $#x #comp($compose$) #y$)
#let ginv(x) = occ("inv", $#x^#comp($-1$)$)
#show label("denote:op"): set text(fill: if hl { red } else { black })
#show label("denote:inv"): set text(fill: if hl { blue } else { black })
#if mode == "denote" [
  $ gop(a, ginv(b)) $
  $ ginv(gop(a, b)) $
] else [
  $ a compose b^(-1) $
  $ a compose b^(-1) $
]
