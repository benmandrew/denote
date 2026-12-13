// Every pair must be pixel-identical in PDF and spacing-equivalent in HTML.
#import "/tests/symbols.typ": *
#import "/tests/pair.typ": pair
#set page(width: auto, height: auto, margin: 2pt)

#pair($ a compose b^(-1) $, $ gop(a, ginv(b)) $)
#pair($ (a compose b)^(-1) $, $ ginv(gop(a, b)) $)
#pair($ (a compose b) compose c $, $ gop(gop(a, b), c) $)
#pair($ a compose b = e $, $ gop(a, b) = gid $)
#pair($ f compose g $, $ fcomp(f, g) $)
#pair($ a + b $, $ nadd(a, b) $)
#pair($ a + (b + c) $, $ nadd(a, nadd(b, c)) $)
#pair($ x + a + b $, $ x + nadd(a, b) $)
#pair($ -a + b $, $ -nadd(a, b) $)
// A space next to text stays as a gap in HTML, which the argument wrapper
// hides (spikes/fuzz/text-in-script.typ), so this minus has none.
#let tneg = symdef(namespace("t"), "neg", args: 1, intent: "negative",
  notation: a => $#comp($-$)#a$, speech: a => "minus " + a)
#pair($ -#"t" $, $ tneg(#"t") $)
#pair($ a <= b $, $ nle(a, b) $)
#pair($ frac(a, b + c) $, $ ndiv(a, nadd(b, c)) $)
#pair($ f(a + b) $, $ fapp(f, nadd(a, b)) $)
#pair($ x + 1 $, $ vx + 1 $)
#pair($ f(x) $, $ vf(vx) $)
#pair[Inline $a compose b$ and $a + b$.][Inline $gop(a, b)$ and $nadd(a, b)$.]
// Precedence: nadd, nsub and nmul associate to the left; nneg binds tighter.
#pair($ a + b + c $, $ nadd(nadd(a, b), c) $)
#pair($ a + b <= c $, $ nle(nadd(a, b), c) $)
#pair($ a + b dot c $, $ nadd(a, nmul(b, c)) $)
#pair($ (a + b) dot c $, $ nmul(nadd(a, b), c) $)
#pair($ a - b + c $, $ nadd(nsub(a, b), c) $)
#pair($ a - (b + c) $, $ nsub(a, nadd(b, c)) $)
#pair($ -a + b $, $ nadd(nneg(a), b) $)
#pair($ -(a + b) $, $ nneg(nadd(a, b)) $)
#pair($ (a compose b) + c $, $ nadd(gop(a, b), c) $)
#pair($ sum_(i)^(n) x + 1 $, $ nadd(nsum(i, n, x), 1) $)
#pair[Inline $sum_(i)^(n) x$.][Inline $nsum(i, n, x)$.]
