// The same call with the field in brackets compiles.
#let group = (op: (a, b) => $#a compose #b$)
#(group.op)($a$, $b$)
