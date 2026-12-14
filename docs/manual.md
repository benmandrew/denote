# denote manual

Reference for `denote` 0.1.0 on Typst 0.15.1. The [README](../README.md) has a quick start, and [`examples/group-theory.typ`](../examples/group-theory.typ) is a worked document that uses every feature.

## Declaring symbols

A *symbol* has an identity, an *arity* (its number of arguments), a notation and a speech function. `symdef` returns a function for a symbol with arguments, and content for a symbol without any.

| Function | Purpose |
|---|---|
| `namespace(path)` | A namespace; `namespace("algebra/group")` and the name `op` give the identity `algebra/group?op`. |
| `symdef(ns, name, args:, notation:, speech:, intent:, tight:, prec:, assoc:, check-prec:, bracket:, class:)` | Declare a constant symbol. `ns` may be `none`. |
| `vardef(name, ns:, …)` | Declare a variable. Same parameters; the intent defaults to `none`, so assistive technology reads the glyph. |
| `comp(body, class:)` | Inside a notation, mark the glyphs that are the symbol itself, as opposed to its arguments. These are highlighted and linked. |

The parameters of `symdef`:

- `notation`: `(a, b, …) => content`, or content when `args` is 0. All of a 0-ary notation is its component.
- `speech`: `(a, b, …) => str` over the arguments' speech, used for alt text. It defaults to the name.
- `intent`: a MathML intent concept name such as `"composed-with"`, with optional properties such as `"inverse:postfix"`. A function `($a, $b, …) => str` gives full control. `auto` derives a name from the identity, and `none` emits no intent.
- `tight`: the notation binds tighter than any operator (a script, a call or a delimited form), so it gets no brackets as an argument, except with scripts at the base of another script ([Brackets](#brackets)).
- `prec`: a number for how tightly the notation binds; higher binds tighter. See [Brackets](#brackets).
- `assoc`: `"left"` or `"right"`, for a notation such as `+` whose repeated use needs no brackets on one side. It needs `prec`.
- `check-prec`: `true` by default, so the compile stops when the precedences of this symbol and of an argument print two terms alike ([Brackets](#brackets)). `false` turns the check off for every pair that includes this symbol.
- `bracket`: whether compound arguments get brackets. An array gives one boolean per position; use `false` where the notation already delimits the argument, as a fraction does.
- `class`: the maths class of the whole occurrence, for a symbol whose notation is a lone operator.

Give `class:` to every operator component, such as `comp($+$, class: "binary")` or `comp($<=$, class: "relation")`. In HTML export a component is wrapped in an `<mrow>`, and a wrapped operator only keeps its spacing when its class is given. A single-glyph component without a class is left unwrapped for that reason, so it carries no `data-denote-comp`. Inside a function call such as `lr(…)`, a comma separates arguments and the space after it is lost, which shows next to text in script style; write `lr(#comp($[$) #a\, #b #comp($]$))` to keep it as written by hand. Give a large operator with limits `class: "large"`, as in `comp($sum$, class: "large")_(#i)^(#n)`: without it the component loses its limits in HTML and the thin space after it in PDF.

Notation functions are called in maths, so their names need at least two letters: Typst typesets a single-letter call such as `f(a)` as text. Bind each symbol to a plain name (`gop`), since Tinymist gives no hover or go-to-definition for namespaced calls such as `group.op(a, b)` in maths.

## Brackets

`denote` puts parentheses around an argument that is itself a compound occurrence when the notation would be ambiguous without them. So `ginv(gop(a, b))` renders as $(a ∘ b)^{-1}$ and not as $a ∘ b^{-1}$. Bracketed arguments are bracketed in alt text and in MathML too.

An argument gets no brackets if any of these holds:

- its symbol has no arguments, or is marked `tight` (but see scripts below);
- its position is marked `false` in `bracket`, because the notation already delimits it;
- both symbols have a `prec`, and the argument's is higher;
- both have the same `prec`, and the argument is in the first position of a symbol with `assoc: "left"` or the last position of one with `assoc: "right"`.

Otherwise it gets brackets, including whenever either symbol has no `prec`. A symbol without a `prec` therefore keeps every compound argument bracketed, which is safe but can add brackets that a reader does not need.

```typ
#let nadd = symdef(num, "add", args: 2, prec: 60, assoc: "left", …)
#let nmul = symdef(num, "mul", args: 2, prec: 70, assoc: "left", …)
#let nle = symdef(num, "le", args: 2, prec: 30, …)
```

With these, `nle(nadd(nadd(a, b), c), d)` renders as $a + b + c ≤ d$, `nadd(a, nadd(b, c))` as $a + (b + c)$, and `nmul(nadd(a, b), c)` as $(a + b) ⋅ c$. Precedences are plain numbers compared across all symbols, so symbols from different namespaces need agreeing scales. sTeX runs the other way, with lower numbers binding tighter, so numbers taken from sTeX declarations must be inverted. The tests use 30 for relations, 60 for addition, 70 for multiplication and 75 for prefix negation.

A notation that is one script, such as `#a^#comp($-1$)` or `#a _#b`, needs one more rule. Typst moves an outer script into an empty slot of its base, so `nidx(ginv(a), b)` and `ginv(nidx(a, b))` would both print as $a_b^{-1}$. An occurrence with scripts at the script base of another symbol's notation therefore gets brackets, tight or not, unless it has only subscripts and the outer notation adds only superscripts. So `ginv(nidx(a, b))` renders as $a_b^{-1}$, read as the inverse of $a_b$ like $x_i^2$, while `nidx(ginv(a), b)` renders as $(a^{-1})_b$ and `ginv(ginv(a))` as $(a^{-1})^{-1}$.

### Tables that print two terms alike

Some precedence tables make two different terms print alike. The compile then stops with an error that names both symbols, the kind of table, and two such terms. The check runs where an argument gets no brackets, and compares only the two symbols' `prec`, `assoc`, `tight` and arity, so it costs a few comparisons for each argument. It stops these tables:

- *tight*: a tight symbol whose argument is not tight and does not bind more loosely. With `iv` tight at `prec: 10` and `pl` at 60, `iv(pl(a, b))` and `pl(a, iv(b))` both print as $a + b^{-1}$. Give a tight symbol with an open position, such as a script base, a `prec` above every other symbol, or none.
- *assoc*: two symbols with more than one argument, at one level, with `"left"` and `"right"`. `ll(rr(a, b), c)` and `rr(a, ll(b, c))` both print as $a + b + c$. Give symbols at one level the same `assoc`.
- *unary*: a symbol with one argument and one with more, at one level, both with `assoc`. `assoc` on a one-argument symbol names its only position, so `ng(ll(a, b))` and `ll(ng(a), b)` both print as $-a + b$. Put prefix operators at their own level, as the tests do with negation at 75.

The check reads no notation, so it also stops some *unary* tables where the two terms differ, such as a prefix operator and a right-associative one at one level. It does not see two tables that print terms alike:

- one-argument symbols at one level with `assoc`, one prefix and one postfix: `pre(post(a))` and `post(pre(a))` both print as $-a!$;
- two symbols with the same notation at different levels: with `hi` above `lo`, `lo(hi(a, b), c)` and `lo(a, hi(b, c))` both print as $a + b + c$.

`check-prec: false` on either symbol of a pair turns the check off for that pair. `spikes/fuzz/incoherent-prec.typ` shows all five tables.

Only the arguments of `denote` symbols are bracketed. Hand-written notation around an occurrence is left as it is, so `$-nadd(a, b)$` renders as $-a + b$; write `$-(nadd(a, b))$` for the negation of a sum.

## Styling

| Function | Purpose |
|---|---|
| `#show: highlight((gop, red), (ginv, blue))` | Colour the components of each symbol. Symbols may also be given as identity strings. |
| `#show comp-label(gop): set text(fill: red)` | The label on every component of a symbol, for your own show rules. |
| `#declare(gop)[…]` | Place the symbol's declaration: the target of its links. Only the first declaration is linked to. |
| `#show: links(gop, ginv)` | Link each component to its symbol's declaration, in PDF only. An occurrence of a symbol that is not declared in the document stays unlinked. |

## Alt text

`#show: alt-text` gives every equation generated alt text. It rewrites the evaluated document before any equation is shown, keeping labels, numbering and set rules. Put it after your template's show rules. Alt text an equation already has is kept.

The rewrite rebuilds tables and grids cell by cell, so their equations get alt text directly. It cannot see inside `context` blocks. It wraps each one, and once the block is laid out, `query` finds the equations inside it, and show-set rules set their alt text. Equations with the same alt text share one rule, and the most common alt text needs no rule. This costs one more layout pass. Its cost grows with the square of the number of distinct alt texts in one block: 1,000 equations with distinct alt text in one `context` block take 1.31 s to compile, and 1,000 that share one alt text take 0.42 s. Splitting a large block into smaller ones cuts the cost, because blocks are independent. Equations that a show rule creates, such as one added by a template's heading rule, are still missed; wrap those in `deq($ … $)`, which builds one equation with generated alt text.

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

Each value holds the identity (`symbol`), `namespace`, `name`, `kind`, `arity`, argument structure (`args`) and `speech`. It also holds what the bracket rules read from an argument: `tight`, `prec`, `assoc` and `check-prec` as declared, and `scripts`, the script slots (`"t"`, `"b"`, …) that the occurrence fills at its top level. `query` returns them in document order. An occurrence whose notation is one script, such as `ginv(a)` with notation `#a^#comp($-1$)`, keeps its metadata at the start of the script, so that Typst can merge it with an outer script in PDF. It therefore comes after the occurrences in its base: `ginv(gop(a, b))` gives `gop` first. `declaration(sym)` and `identity(sym)` return the same information for a symbol in Typst code. `denote` builds no symbol list; a list package can read this metadata.

## Relation to sTeX and MathML intent

`denote` borrows sTeX's symbol declarations, notation components, namespaces (sTeX's modules) and variables. It does not implement sTeX's module inheritance, structures or the SMGloM library. Its HTML output has the same shape as the `data-ftml-*` annotations that [FLAMS](https://github.com/KWARC/FLAMS) reads, but uses its own attribute names.

The `intent` output follows the [MathML 4 intent](https://www.w3.org/TR/mathml4/) chapter and uses the W3C [core concept](https://w3c.github.io/mathml-docs/intent-core-concepts/) names where the author gives them. The tests check the output against the MathCAT screen-reader engine, which NVDA and JAWS use.

## Versions

`denote` 0.1.0 is written and tested for Typst 0.15.1. HTML export is experimental in Typst and may change in any release.

## Known limitations

- An occurrence with scripts, such as `ginv(a)`, merges with an outer script in PDF only without `--features html`: `ginv(a)_b` lays out as `a^(-1)_b` there, and as `(a^(-1))_b` without brackets with the feature on. In HTML the scripts stay nested elements.
- Precedence is one number per symbol. A notation that binds differently on its two sides, or a prefix operator inside the right operand (`nsub(a, nneg(b))` renders as $a - -b$), cannot be described more finely.
- In HTML, a large operator before a bracketed argument, such as `nsum(i, n, nadd(x, 1))`, gets a 1/6 em gap that `sum_(i)^(n) (x + 1)` does not have: the argument's wrapper hides the bracket from Typst.
- `alt-text` misses equations that a show rule creates; wrap those in `deq`.
- Typst drops `math.equation(alt:)` in HTML export; there, `intent` carries the semantics.
- Links are made in PDF export only.
- Speech is the English text each symbol's author writes; there is no translation.
- Typst's PNG renderer can differ from the hand-written notation by one level of anti-aliasing (1/255) even when the PDF page content is identical.

## Upstream

`denote` needs no unreleased Typst feature. These open issues would improve it:

- [typst/typst#147](https://github.com/typst/typst/issues/147): user-defined elements, so a symbol could be an element that show rules select by type.
- [typst/typst#8262](https://github.com/typst/typst/issues/8262): an API for MathML intent, which would also reach PDF/UA-2 tagging.
- [typst/typst#7165](https://github.com/typst/typst/issues/7165): replacing show rules, which would make the `alt-text` rewrite unnecessary.
- [typst/typst#9167](https://github.com/typst/typst/issues/9167): a prefix operator before text in brackets, such as `(-"t")`, gets infix spacing in browsers. It affects hand-written maths too.
- [daisy/MathCAT#1255](https://github.com/daisy/MathCAT/issues/1255) and [#1257](https://github.com/daisy/MathCAT/issues/1257): MathCAT gives no speech when the last argument of an intent is a constant, such as `pair(a, gid)`, or when an argument's only child also has `arg`, such as `overline(#a)` in a notation.

## Testing

```sh
python3 -I tests/run.py            # all tests
python3 -I tests/run.py --update   # rewrite expected outputs; review the diff
```

The runner needs Typst 0.15.1, Python 3 with Hypothesis, and MathCAT's `mathml2text` and `Rules` folder in `MATHCAT` and `MATHCAT_RULES`. `nix develop` provides all of them; `--skip-missing` skips the tests whose tools are missing. `tests/README.md` describes each kind of test and the browser calibration of the spacing checker.
