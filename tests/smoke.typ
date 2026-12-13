#import "/lib.typ": *
#set page(width: auto, height: auto, margin: 4pt)
#let group = namespace("algebra/group")
#let gop = symdef(group, "op", args: 2, intent: "composed-with",
  notation: (a, b) => $#a #comp($compose$, class: "binary") #b$,
  speech: (a, b) => a + " composed with " + b)
#let ginv = symdef(group, "inv", args: 1, intent: "inverse:postfix", tight: true,
  notation: a => $#a^#comp($-1$)$,
  speech: a => "the inverse of " + a)
#let gid = symdef(group, "id", notation: $e$, intent: "identity", speech: "the identity")
#show: highlight((gop, red), (ginv, blue), (gid, green))
#declare(gop)[Group operation.]
#show: links(gop)
#deq($ gop(a, ginv(b)) = gid $)
#deq($ ginv(gop(a, b)) $)
#deq($ gop(gop(a, b), c) $)
