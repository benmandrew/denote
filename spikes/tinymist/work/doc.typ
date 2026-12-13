/// Group composition: `gop(a, b)` renders $a compose b$.
/// - a (content): left operand
/// - b (content): right operand
#let gop(a, b) = $#a compose #b$
/// Group inverse.
#let ginv(a) = $#a^(-1)$
$ gop(a, ginv(b)) $
#gop($a$, $b$)
$ go $
