// Linking, declarations and the alt-text rewrite leave the layout unchanged.
#import "/tests/symbols.typ": *
#import "/tests/pair.typ": pair, variant
#set page(width: auto, height: auto, margin: 2pt)
#show: if variant == "denote" { alt-text } else { it => it }
#show: links(gop, ginv, fcomp)

#declare(gop)[The group operation.]
#pair($ a compose b^(-1) $, $ gop(a, ginv(b)) $)
#pair($ (f compose g)(x) $, $ fapp(fcomp(f, g), x) $)
#pair[Inline $a compose b$.][Inline $gop(a, b)$.]
