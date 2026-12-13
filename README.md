# denote

A Typst package for *semantic maths markup*, in the spirit of [sTeX](https://github.com/slatex/sTeX). Each symbol gets an identity separate from its notation, so group composition and function composition can both be written `∘` and still be told apart. From those identities `denote` adds optional highlighting and links, generated alt text for PDF/Universal Accessibility (PDF/UA-1), and MathML 4 `intent` in HTML export. With styling off, the output is identical to the hand-written notation.

> [!WARNING]
> Typst's HTML export is experimental and may change in any Typst release. It needs `--features html`, and `denote`'s MathML output may break with it. PDF output does not depend on it.

```typ
#import "@local/denote:0.1.0": *

#let group = namespace("algebra/group")
#let gop = symdef(group, "op", args: 2, intent: "composed-with",
  notation: (a, b) => $#a #comp($compose$, class: "binary") #b$,
  speech: (a, b) => a + " composed with " + b)
#let ginv = symdef(group, "inv", args: 1, intent: "inverse:postfix", tight: true,
  notation: a => $#a^#comp($-1$)$,
  speech: a => "the inverse of " + a)

#show: alt-text
$ gop(a, ginv(b)) $
```

This renders as $a ∘ b^{-1}$ with the alt text "a composed with the inverse of b".

See [`docs/manual.md`](docs/manual.md) for the full reference and known limitations, and [`examples/group-theory.typ`](examples/group-theory.typ) for a worked document. `denote` 0.1.0 is tested on Typst 0.15.1.

## Licence

MIT. `tests/tools/mathml-operators.json` is derived from [typst-assets](https://github.com/typst/typst-assets) (Apache-2.0).
