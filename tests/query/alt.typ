// query: query(math.equation).map(it => it.alt)
#import "/tests/symbols.typ": *
#deq($ gop(a, ginv(b)) = gid $)
#deq($ ginv(gop(a, b)) $)
#deq($ gop(gop(a, b), c) $)
#deq($ nle(ndiv(a, nadd(b, c)), vx) $)
#deq($ fapp(fcomp(f, g), vx) $)
#deq($ x^2 + frac(1, 2) $)
#deq(math.equation(alt: "kept as written", $gop(a, b)$))
