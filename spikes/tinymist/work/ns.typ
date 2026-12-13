/// Group composition: `gop(a, b)` renders $a compose b$.
/// - a (content): left operand
/// - b (content): right operand
#let gop(a, b) = $#a compose #b$
#let group = (op: gop)
$ group.op(a, b) $
#group.op($a$, $b$)
$ group.o $
