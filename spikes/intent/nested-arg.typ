// MathCAT 0.7.8 fails when the last argument of an intent holds only another
// element with `arg` (see README). An overline without an intent gives this
// shape, because Typst 0.15.1 drops overline from MathML.
#import "/tests/symbols.typ": *
#let bar = symdef(none, "bar", args: 1, intent: none, tight: true,
  bracket: (false,), notation: a => $overline(#a)$)
$ gop(a, bar(b)) $
$ gop(bar(a), b) $
$ nadd(a, bar(b)) $
$ ginv(bar(a)) $
