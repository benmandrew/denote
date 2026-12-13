// query: query(math.equation).map(it => it.alt)
// The rewrite reaches equations inside context blocks, tables and grids.
#import "/tests/symbols.typ": *
#show: alt-text
Outside $gop(a, b)$.
#context [In context $ginv(a)$ and #context $nadd(a, #here().page())$.]
#context deq(math.equation(alt: "kept as written", $gop(a, b)$))
#table(columns: 2, $fcomp(f, g)$, [cell])
#grid(columns: 2, $ginv(gop(a, b))$)
#context [$gop(a, b)$ again]
#context [$ginv(a)$, $ginv(a)$, $gop(a, b)$ and #math.equation(alt: "explicit", $ginv(a)$)]
#table(table.header($nadd(a, b)$), $vx$, table.footer($ginv(b)$))
