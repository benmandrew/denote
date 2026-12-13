// MathCAT 0.7.8 fails on an intent read by its generic rule ("f of x")
// whose last argument is a constant (see README).
#import "/tests/symbols.typ": *
#let neg = symdef(none, "neg", args: 1, intent: "negative",
  notation: a => $#comp($-$) #a$)
#let pair = symdef(none, "pair", args: 2, intent: "pair", tight: true,
  bracket: (false, false), notation: (a, b) => $(#a, #b)$)
$ neg(gid) $
$ neg(a) $
$ pair(gid, a) $
$ pair(a, gid) $
$ gop(a, gid) $
$ ginv(gid) $
