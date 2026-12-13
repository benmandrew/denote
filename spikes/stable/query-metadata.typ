#set page(width: auto, height: auto, margin: 2pt)
#let occ(id, args, body) = [#metadata((symbol: id, args: args))<denote-occ>#body]
#let gop(x, y) = occ("algebra/group?op", 2, $#x compose #y$)
#let ginv(x) = occ("algebra/group?inv", 1, $#x^(-1)$)
$ gop(a, ginv(b)) $
