// Group composition in red, function composition in blue: same glyph,
// different symbols. The inverse is highlighted, the identity is not.
#import "/tests/symbols.typ": *
#set page(width: auto, height: auto, margin: 4pt)
#show: highlight((gop, red), (fcomp, blue), ("algebra/group?inv", green))
$ gop(a, ginv(b)) = gid $
$ fcomp(f, g) $
#show comp-label(nle): set text(fill: purple)
$ nle(nadd(a, b), c) $
