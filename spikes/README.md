# Spikes

Small test documents behind the "Verified facts" in `../PLAN.md`, written against Typst 0.15.1. Run `./run.sh` to reproduce them.

## `layout/`: does a construct change PDF layout?

Each file renders `a ∘ b⁻¹` in a different way. `run.sh` prints the MD5 of each PNG; a hash equal to `hand-written.typ` means the layout is unchanged.

| File | Construct | Result |
|---|---|---|
| `hand-written.typ` | `$ a compose b^(-1) $` | Reference |
| `comp-identity.typ` | Identity function around components | Same |
| `metadata.typ` | `metadata` before the component | Same |
| `text-fill.typ` | `text(fill:)` around the component | Same |
| `box.typ` | `box` around the component | Different |
| `math-class.typ` | `math.class("binary", …)` | Same |
| `link.typ` | `link(<label>)` around the component | Same |
| `label.typ` | Label on the component | Same |
| `multi-letter-call.typ` | Notation function `gop(a, b^(-1))` | Same |
| `single-letter-call.typ` | Notation function `f(a, b^(-1))` | Different: `f` is typeset as text |
| `html-elem-in-paged.typ` | `html.elem` in PDF export | Different: content dropped |
| `target-guard.typ` | `html.elem` guarded by `target()` | Same, and compiles without `--features html` |
| `nesting-without-brackets.typ` | `ginv(gop(a, b))` next to `gop(a, ginv(b))` | Both render as `a ∘ b⁻¹` |

`png-drift.typ` repeats `$ #metadata(none) a compose b^(-1) $` 9 times, and `png-drift-ref.typ` repeats the same equation without `metadata`. `png-drift.py` compiles both to PDF and to PNG at 300 ppi. The PDF page content streams are byte-identical, and 263 PNG pixels differ by 1/255. A single equation at the default resolution, as in the table above, happens to give equal hashes. For this reason the package tests compare PDF content and allow 1/255 in PNG.

## `html/`: MathML output

Compile with `typst compile --features html --format html`.

- `elem-in-math.typ`: `html.elem` inside maths passes `intent` through; `html.elem("mo", …)` nests `<mo>` in `<mo>`.
- `component-spacing.typ`: a wrapped component loses its operator spacing; `math.class` restores it as `<mspace>`.
- `operator-forms.typ`: which operators Typst gives explicit spacing, and which it leaves to the browser.
- `prefix-form-text.typ`: plain Typst, a Typst bug. `$ (-"t") $` gives `<mrow><mo>(</mo><mrow><mo>−</mo><mtext>t</mtext></mrow><mo>)</mo></mrow>` with no `form` on the minus. MathML Core counts `<mtext>` as space-like, so the inner `<mrow>` is an embellished operator between the brackets, and so infix. Firefox 153 draws `( −t )`, with 8.89 px on each side at 40 px; the PDF and Chrome 158 draw `(−t)`. `handle_fenced` (`crates/typst-html/src/mathml.rs:1047`) skips the embellished-operator handling of `handle_realized` (line 559). Draft issue: `typst-issue-prefix-form.md`; no duplicate found on 2026-12-13.
- `check_spacing.py`, `spacing-ref.typ`, `spacing-denote.typ`: prototype of the browser-free spacing checker. Expected result: equation 0 (`∘` with `math.class`) is equivalent; equations 1 and 2 (`+`) differ, because the prototype has no operator dictionary yet and a wrapped `+` gets `form="prefix"`. The package checker, `tests/tools/check_spacing.py`, has the dictionary: on the same pair it reports only equation 2 (a wrapped `+` with no class), and Firefox 153 and Chrome 158 agree (`tests/README.md`, calibration).

## `stable/`: semantic output without experimental features

- `query-metadata.typ`: occurrence metadata read back with `typst eval`.
- `alt-show-rule.typ`: alt text set by a show rule; the text is right but PDF/UA-1 fails.
- `alt-wrapper.typ`: alt text set by an explicit equation wrapper; PDF/UA-1 passes and the layout is unchanged.

## `intent/`: how MathCAT reads `intent`

`bracket-placement.typ` writes `(a ∘ b)⁻¹` twice, with `intent="inverse($x)"` on the outer row and `intent="composed-with($a,$b)"` on the inner one. In equation 0 the brackets are inside the `arg="x"` wrapper; in equation 1 they are outside it. `speak.py` reads each equation with MathCAT 0.7.8 (rules v0.7.7):

- 0: "inverse of open paren a composed with b, close paren"
- 1: "inverse of a composed with b"

An intent reference reads only the subtree that carries `arg`, so brackets outside it are not spoken. `denote` puts the brackets of a bracketed argument inside the `arg` wrapper.

`constant-argument.typ` and `constant-argument.mathml` show a MathCAT failure. When the last argument of an intent is an `mrow` with an intent of its own and no arguments, such as a constant, MathCAT 0.7.8 (rules v0.7.7) and `main` at a9a81c0 fail with "as_element: internal error" at `src/canonicalize.rs:5525`; `mathml2text` exits with status 101 and prints nothing. It happens only for intents read by MathCAT's generic rule: `negative` and `pair` fail, `composed-with` and `plus` do not. `speak.py` on `constant-argument.typ` gives:

- 0 `neg(gid)`: fails
- 1 `neg(a)`: "negative of a"
- 2 `pair(gid, a)`: "pair of identity comma, a"
- 3 `pair(a, gid)`: fails
- 4 `gop(a, gid)`: "a composed with identity"
- 5 `ginv(gid)`: "identity inverse"

`constant-argument.mathml` holds the same failure without Typst: equations 0 to 4 fail, 5 to 8 are read. `mathcat-issue.md` is a draft bug report for MathCAT; it is not filed.

`nested-arg.typ` and `nested-arg.mathml` show a second failure with the same exit status. When an argument's only content is another element with `arg`, MathCAT 0.7.8 (rules v0.7.7) fails, whether or not the inner element has an intent. `denote` gives this shape when an argument is an occurrence without an intent whose notation adds nothing to MathML, such as `overline(#a)`: Typst 0.15.1 drops overline from MathML. Under a generic intent such as `f`, an argument in any position fails; under `composed-with` and `plus` only the last one does. `speak.py` on `nested-arg.typ` gives:

- 0 `gop(a, bar(b))`: fails
- 1 `gop(bar(a), b)`: "a composed with b"
- 2 `nadd(a, bar(b))`: fails
- 3 `ginv(bar(a))`: "a inverse"

`nested-arg.mathml`: equations 0 to 4 and 7 fail, 5 and 6 are read. Equation 6 is read because the inner `arg` has the same name as the outer one. A build of `main` at a9a81c0 that prints its errors gives "intent arg '$a' not found": canonicalisation merges the two rows and keeps only the inner `arg`. This is a different bug from the first, which fails in `as_element`. With `IntentErrorRecovery: IgnoreIntent` MathCAT reads the expression without the intent. `mathcat-issue-nested-arg.md` is a draft bug report; it is not filed.

## `phase1/`: Phase 1 investigation

See `../findings.md` for the results.

- `synapse-in-math.typ`, `synapse-ref.typ`: a synapse reference inside maths links, but shows the notion name as styled text.
- `nomos-in-math.typ`, `nomos-ref.typ`: a nomos reference inside maths is wrapped in `box` and changes the layout.
- `highlight-bench.typ`: per-symbol labels against `state` for highlighting; run with `--input mode=none|label|state --input hl=0|1`.
- `scoped-comp.typ`: a show rule scoped to each occurrence gives every component its symbol's label, for both nesting orders. Run with `--input mode=ref|denote --input hl=0|1`.
- `alt-rewrite.typ`: a document-level rewrite that adds alt text to every equation outside `context`; passes `--pdf-standard ua-1`.

## `phase2/`: implementation

- `dict-call.typ`: a function held in a dictionary cannot be called as `group.op(a, b)`, in maths or in code ("cannot directly call dictionary keys as functions"). `dict-call-parens.typ`: `#(group.op)($a$, $b$)` compiles. A namespace therefore cannot hand out constructors as fields, and `denote` uses `symdef(ns, name, …)`.
- `bench.typ`: compile time of 1,000 equations, `a ∘ b⁻¹ = e` by hand (`--input variant=ref`) or `gop(a, ginv(b)) = gid` through `denote`. Results are in `findings.md`.
- `bench-varied.typ`: as `bench.typ`, but each equation has its own variable, so memoisation cannot reuse results between equations.
- `bundle-html.typ`: bundle export refuses an HTML document without `--features html`. With `typst eval '"html" in dictionary(std)'` (false without the feature, true with it), this shows that `target()` can only be `"html"` when `html` is defined. `denote` skips `context` in that case.

## `v02/`: v0.2

- `context-alt.typ`: equations inside `context` blocks get alt text that passes PDF/UA-1. Each block is wrapped; `query` finds the equations between the wrapper and an end marker, and a show-set rule keyed on each equation body sets the alt text. The document converges.
- `context-alt-unstable.typ`: a variant that does not converge. Rules only for equations whose queried alt is none disappear on the next pass, because the queried equation then has alt text.
- `context-alt-loc.typ`: show-set rules keyed on an equation's location fail with "this selector cannot be used with show".
- `context-alt-bench.typ`: compile time of the alt-text rewrite on N equations in one `context` block or table; run with `--input case=none|label-rules|context|same-alt|table --input n=1000`. Results are in `findings.md`.

## `tinymist/`: editor support

`client.py` is a minimal Language Server Protocol client that sends hover, definition, completion and signature-help requests for the documents in `work/`. Run with `TINYMIST=<path to tinymist> python3 -I tinymist/client.py`.

## `fuzz/`: found by the property-based tests

Run with Typst 0.15.1; `compare.py` and `same.py` read the PDF pages written by `run.sh`.

- `script-base.typ`: a label or `metadata` on the base of a subscript moves the subscript when the base glyph has an italic correction. `P_e` with a labelled `P` is 17.391 pt wide instead of 14.751 pt; `metadata` beside `P` gives 16.280 pt, and `comp($P$)` gives the same as the label. `x_e` and `P^e` are unchanged. Typst shifts a subscript left by the base's italic correction (`crates/typst-layout/src/math/scripts.rs:222-227`), and a base that is not a single glyph is a frame whose italic correction is zero (`math/fragment/mod.rs:244`). So a component that is the base of a subscript, such as `#comp($P$)_(#a)`, is not layout-neutral.
- `nested-scripts.typ`: in HTML, `x_1^(-1)` and a plain function `plain(x_1)` with `plain(a) = $#a^(-1)$` both give `<msubsup>`, because Typst merges the scripts. `ginv(x_1)` gives `<msup>` around `<mrow arg="a"><msub>…`, because the `arg` wrapper stops the merge, and the spacing checker reports the pair as different. PDF output is the same for all three.
- `nested-scripts-pdf.typ`: when the script base is an occurrence that has its own scripts, PDF is affected too. By hand `a^(-1)_a` sets one attachment. Typst merges scripts only when the base is itself an `attach` (`crates/typst-library/src/math/ir/resolve.rs:514`), so a sequence holding the occurrence's `metadata` set `(a^(-1))_a`. Since 2026-12-13 an occurrence whose notation is one `attach` stays an `attach`, with its metadata at the start of a script, and the pages match. With `--features html` the occurrence is a `context` element and the pages still differ.
- `script-metadata.typ`: where an occurrence whose notation is one `attach` can keep its metadata, with `P^(-1)_a` as the reference. Metadata at the start of a script, styled wrappers around single fields and a label on the `attach` all keep the page the same. Metadata before the `attach`, metadata in its base (which loses the italic correction of `P`), and a styled wrapper around the whole `attach` all change it. A `primes` field in a labelled `attach` stays primes.
- `large-argument.typ`: in HTML, `-sin(a)` gives `sin` `lspace="0.1667em"`, the gap Typst puts between a normal atom and a large operator. In `nneg(sin(a))` the `<mrow arg>` wrapper hides the minus from `sin`, which gets `lspace="0em"`. Chrome 158 and Firefox 153 move the glyphs by 2.66 px. PDF is the same. The same happens after an infix component in script style: `x_(a compose sin(a))` gives `sin` the gap and `x_(gop(a, sin(a)))` does not. In display style Typst writes no gap after `∘`, so `gop(a, sin(a))` matches (Typst 0.15.1; not checked in a browser). After a comma in a notation, Typst writes no `lspace` on the sum in `x_(gcd (a, sum_(i)^(n) x))`, so the browser's dictionary gives it 1/6 em, while in the wrapper the sum gets `lspace="0em"`; display style matches.
- `text-in-script.typ`: in script style, a space next to text is a 0.2222 em gap: `x_(a compose #"t")` and `x_(a compose#"t")` differ. `x_(gop(a, #"t"))` has the gap in PDF but not in HTML, where the space is next to the `<mrow arg>` wrapper, not the text.
- `cramped-wrapper.typ`: plain Typst. Typst ignores `overline` in MathML export, but marks its content `style="math-shift: compact"`, which lowers superscripts. When the content is a single `html.elem` the style is lost. A `denote` argument is such a wrapper, so `x^2` under `overline(#a)` sits higher than by hand.
- `label-kerning.typ` and `typst-issue-label-script.md`: plain Typst. A label on `P` in `P_e` makes the equation 13.391 pt wide instead of 10.751 pt; `x_e` is unchanged. Filed as typst/typst#9168.
- `bracket-width.typ`: plain Typst, the cause of `text-bracket.typ`. In `x_(lr(#sym.bracket.l a, #"t" #sym.bracket.r))` the comma separates the arguments of `lr`, which joins them with a bare comma (`crates/typst-library/src/math/lr.rs`, line 33), so the space after it is lost: 21.615 pt, as `[a,#"t"]` without the space. Escaping the comma gives 24.171 pt, as `[a, #"t"]`. Not a Typst bug.
- `script-merge.typ`: plain Typst. An outer script moves into an empty slot of a base `attach` (`crates/typst-library/src/math/ir/resolve.rs:447`), through an equation too, so `#($a_b$)^(-1)` and `#($a^(-1)$)_b` both print as `a_b^(-1)`. A filled slot stays outside: `#($a^(-1)$)^(-1)` is nested. An outer script also passes a nested level to an empty slot below it: `#($a_b^(-1)$)_c` and `#($ #($a_b$)_c $)^(-1)` print alike. Since 2026-12-14 `denote` brackets an occurrence with scripts at a script base, except subscripts under added superscripts (`x_i^2`).
- `limits.typ`: a large operator with limits as a script base. Typst gives a labelled element introspection tags (`crates/typst-library/src/math/ir/resolve.rs:175`), which make a labelled base a group with no class. A labelled `sum`, or a label on its class element, sets `<msubsup>` in HTML and loses the thin space before the summand in PDF; so does `#comp($sum$)_(#a)^(#b) #c`. With the label inside the class element, `math.class("large", [#sum<q>])`, the class sets the limits again (`Limits::for_class`, `math/attach.rs:180`) and both outputs match. Since 2026-12-13 `denote` puts the label there for a classed component that is a script base, so `#comp($sum$, class: "large")` matches.
- `large-before-fence.typ`: in HTML, Typst gives `∑` `rspace="0em"` and no gap before a bracketed summand. In `denote` the argument wrapper hides the bracket, and Typst writes a 1/6 em `<mspace>` instead; Chrome 158 moves the glyphs by up to 2.656 px. PDF is the same.
- `text-bracket.typ`: plain Typst. In script style, `lr([ a, #"t" ])` lays out wider than `lr(#sym.bracket.l a, #"t" #sym.bracket.r)`; under two fractions the widths are 25.663 pt and 23.107 pt, and in display style both are 25.171 pt. It needs text directly before a literal `]`: the letter `t`, text in the first position, and `|`, `⌋` or `)` instead of `]` all match. A component `#comp($]$)` lays out like `sym.bracket.r`, so an interval notation with a text argument is not layout-neutral in script style. The cause is the comma, not the bracket (`bracket-width.typ`).
- `incoherent-prec.typ`: five precedence tables that print two different terms on the same PDF page. Since 2026-12-14 `denote` stops the first three unless a symbol has `check-prec: false`, as the spike's symbols do. Two symbols at one level with `assoc: "left"` and `"right"`: `ll(rr(a, b), c)` and `rr(a, ll(b, c))` are both `a + b + c`. A unary and a binary symbol at one level: `ng(ll(a, b))` and `ll(ng(a), b)` are both `-a + b`, because `assoc` on a one-argument symbol names its only position. A tight symbol with a lower precedence than its argument: `iv(pl(a, b))` and `pl(a, iv(b))` are both `a + b^(-1)`. The last two compile with the check on, because telling them apart needs the notation. Prefix `pre` and postfix `post` at one level with `assoc`: `pre(post(a))` and `post(pre(a))` are both `-a!`. Two `+` symbols at levels 60 and 70: `lo(hi(a, b), c)` and `lo(a, hi(b, c))` are both `a + b + c`.
