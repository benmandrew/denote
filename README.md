# denote

`denote` is a Typst package for *semantic maths markup*. It gives each mathematical symbol an identity that is separate from its notation, in the spirit of [sTeX](https://github.com/slatex/sTeX) for LaTeX. Group composition and function composition can both be written `∘` and still be told apart.

From those identities `denote` produces four things:

- **Identity.** Every occurrence of a symbol carries its identity and argument structure as `metadata` that `query` can read.
- **Highlighting and linking.** Optional colour by symbol, and optional links from each occurrence to the symbol's declaration.
- **Alt text.** Equation alt text generated from the declarations, so a document can pass PDF/Universal Accessibility (PDF/UA-1) export without hand-written alt text.
- **MathML intent.** In Typst's experimental HTML export, every occurrence carries a MathML 4 `intent` attribute and its identity in `data-denote-*` attributes.

With all styling off, a `denote` document looks the same as the hand-written notation. The tests check that the PDF page content is byte-identical and that the HTML spacing is equivalent.

## Quick start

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

The equation renders as $a ∘ b^{-1}$ with the alt text "a composed with the inverse of b". `examples/group-theory.typ` is a worked document that uses every feature.

## Declaring symbols

A *symbol* has an identity, an *arity* (its number of arguments), a notation and a speech function. `symdef` returns a function for a symbol with arguments, and content for a symbol without any.

| Function | Purpose |
|---|---|
| `namespace(path)` | A namespace; `namespace("algebra/group")` and the name `op` give the identity `algebra/group?op`. |
| `symdef(ns, name, args:, notation:, speech:, intent:, tight:, bracket:, class:)` | Declare a constant symbol. `ns` may be `none`. |
| `vardef(name, ns:, …)` | Declare a variable. Same parameters; the intent defaults to `none`, so assistive technology reads the glyph. |
| `comp(body, class:)` | Inside a notation, mark the glyphs that are the symbol itself, as opposed to its arguments. These are highlighted and linked. |

The parameters of `symdef`:

- `notation`: `(a, b, …) => content`, or content when `args` is 0. All of a 0-ary notation is its component.
- `speech`: `(a, b, …) => str` over the arguments' speech, used for alt text. It defaults to the name.
- `intent`: a MathML intent concept name such as `"composed-with"`, with optional properties such as `"inverse:postfix"`. A function `($a, $b, …) => str` gives full control. `auto` derives a name from the identity, and `none` emits no intent.
- `tight`: the notation binds tighter than any infix operator (a script, a call or a delimited form), so it never gets brackets as an argument.
- `bracket`: whether compound arguments get brackets. An array gives one boolean per position; use `false` where the notation already delimits the argument, as a fraction does.
- `class`: the maths class of the whole occurrence, for a symbol whose notation is a lone operator.

Give `class:` to every operator component, such as `comp($+$, class: "binary")` or `comp($<=$, class: "relation")`. In HTML export a component is wrapped in an `<mrow>`, and a wrapped operator only keeps its spacing when its class is given. A single-glyph component without a class is left unwrapped for that reason, so it carries no `data-denote-comp`.

Notation functions are called in maths, so their names need at least two letters: Typst typesets a single-letter call such as `f(a)` as text. Bind each symbol to a plain name (`gop`), since Tinymist gives no hover or go-to-definition for namespaced calls such as `group.op(a, b)` in maths.

## Brackets

An argument that is itself a compound occurrence gets parentheses, so `ginv(gop(a, b))` renders as $(a ∘ b)^{-1}$ and not as $a ∘ b^{-1}$. A symbol marked `tight` is never bracketed, and a position marked `false` in `bracket` is never bracketed. Bracketed arguments are bracketed in alt text and in MathML too.

This is *minimal bracketing*. It has no precedence levels, so `nle(nadd(a, b), c)` renders as $(a + b) ≤ c$. Full precedence handling is planned for version 0.2.

Only the arguments of `denote` symbols are bracketed. Hand-written notation around an occurrence is left as it is, so `$-nadd(a, b)$` renders as $-a + b$; write `$-(nadd(a, b))$` for the negation of a sum.

## Styling

| Function | Purpose |
|---|---|
| `#show: highlight((gop, red), (ginv, blue))` | Colour the components of each symbol. Symbols may also be given as identity strings. |
| `#show comp-label(gop): set text(fill: red)` | The label on every component of a symbol, for your own show rules. |
| `#declare(gop)[…]` | Place the symbol's declaration: the target of its links. Only the first declaration is linked to. |
| `#show: links(gop, ginv)` | Link each component to its symbol's declaration, in PDF only. An occurrence of a symbol that is not declared in the document stays unlinked. |

## Alt text

`#show: alt-text` gives every equation generated alt text. It rewrites the evaluated document before any equation is shown, keeping labels, numbering and set rules. Put it after your template's show rules. It cannot reach equations inside `context` blocks; wrap those in `deq($ … $)`, which builds one equation with generated alt text. Alt text an equation already has is kept.

Typst does not let a show rule on `math.equation` set alt text for PDF/UA-1, because the original equation stays in the tagged document ([quarto-cli#13870](https://github.com/quarto-dev/quarto-cli/issues/13870) hit the same limit). That is why `alt-text` rewrites the document instead.

## HTML export

Compile with `typst compile --features html --format html`. All HTML code runs only when `target()` is `"html"`, so a PDF compile needs no feature flag. Each occurrence becomes:

```html
<mrow data-denote-symbol="algebra/group?op" data-denote-kind="constant" intent="composed-with($a,$b)">
  <mrow arg="a" data-denote-arg="a">…</mrow>
  <mrow data-denote-comp="algebra/group?op"><mo>∘</mo></mrow>
  <mrow arg="b" data-denote-arg="b">…</mrow>
</mrow>
```

Argument names are positional (`a`, `b`, …) at every level. MathML 4 stops the search for `$a` at any element with `intent` or `arg`, so names can repeat in nested occurrences. An identity is not a valid intent concept name, so `intent: auto` lowercases it and replaces other characters with `-`: `algebra/group?op` becomes `algebra-group-op`. The full identity is always in `data-denote-symbol`.

`#hover-assets()` adds an opt-in stylesheet and script that highlight every occurrence of a symbol while one of them is hovered. The files are `assets/hover.css` and `assets/hover.js`.

## Reading the metadata

Every occurrence is a `metadata` element labelled `<denote-occ>`:

```sh
typst eval 'query(<denote-occ>).map(it => it.value)' --in doc.typ
```

Each value holds the identity, namespace, name, kind, arity, argument structure and speech. `declaration(sym)` and `identity(sym)` return the same information for a symbol in Typst code. `denote` builds no symbol list; a list package can read this metadata.

## Relation to sTeX and MathML intent

`denote` borrows sTeX's symbol declarations, notation components, namespaces (sTeX's modules) and variables. It does not implement sTeX's module inheritance, structures or the SMGloM library. Its HTML output has the same shape as the `data-ftml-*` annotations that [FLAMS](https://github.com/KWARC/FLAMS) reads, but uses its own attribute names.

The `intent` output follows the [MathML 4 intent](https://www.w3.org/TR/mathml4/) chapter and uses the W3C [core concept](https://w3c.github.io/mathml-docs/intent-core-concepts/) names where the author gives them. The tests check the output against the MathCAT screen-reader engine, which NVDA and JAWS use.

## Versions

`denote` 0.1.0 is written and tested for Typst 0.15.1. HTML export is experimental in Typst and may change in any release.

## Known limitations

- Minimal bracketing only; see "Brackets".
- `alt-text` misses equations inside `context` blocks.
- Typst drops `math.equation(alt:)` in HTML export; there, `intent` carries the semantics.
- Links are made in PDF export only.
- Speech is the English text each symbol's author writes; there is no translation.
- Typst's PNG renderer can differ from the hand-written notation by one level of anti-aliasing (1/255) even when the PDF page content is identical.

## Upstream

`denote` needs no unreleased Typst feature. These open issues would improve it:

- [typst/typst#147](https://github.com/typst/typst/issues/147): user-defined elements, so a symbol could be an element that show rules select by type.
- [typst/typst#8262](https://github.com/typst/typst/issues/8262): an API for MathML intent, which would also reach PDF/UA-2 tagging.
- [typst/typst#7165](https://github.com/typst/typst/issues/7165): replacing show rules, which would make the `alt-text` rewrite unnecessary.

## Testing

```sh
python3 -I tests/run.py            # all tests
python3 -I tests/run.py --update   # rewrite expected outputs; review the diff
```

The runner needs Typst 0.15.1 and Python 3. Speech tests run when `MATHCAT` and `MATHCAT_RULES` point to MathCAT's `mathml2text` and its `Rules` folder. `tests/README.md` describes each kind of test and the browser calibration of the spacing checker.

## Licence

MIT. `tests/tools/mathml-operators.json` is derived from [typst-assets](https://github.com/typst/typst-assets) (Apache-2.0), which derives it from the MathML Core operator dictionary.

Semantic markup costs one declaration per symbol. In return, the same source gives a printed page, an accessible PDF and a MathML page that a screen reader can explain.
