// A function stored in a dictionary cannot be called with method syntax.
// Expected (Typst 0.15.1): error "cannot directly call dictionary keys as functions".
#let group = (op: (a, b) => $#a compose #b$)
$ group.op(a, b) $
#group.op($a$, $b$)
