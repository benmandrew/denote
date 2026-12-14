# Phase 1 findings

Investigation for `denote`, carried out on 2026-12-13. Each answer gives its evidence and the version it applies to. Claims marked *unverified* could not be checked.

## Versions

| Tool | Version | Evidence |
|---|---|---|
| Typst | 0.15.1 (tag `v0.15.1`, commit `9dfd3a0`) | `typst --version` |
| Tinymist | 0.15.14, bundling Typst 0.15.1 | `tinymist --version`; release of 2026-12-04 |
| Tytanic | 0.4.1 supports Typst 0.15.1 (not installed) | release notes of v0.4.0 and v0.4.1 |
| MathCAT | 0.7.8 binary with the v0.7.7 rules (built in a scratch folder, not installed) | `mathml2text --version` |
| typst-assets | 0.15.1, which holds the MathML Core operator dictionary | `Cargo.toml:36` of Typst `v0.15.1` |

## Decision gate

None of the three stop conditions holds, so Phase 2 went ahead.

- No existing package or project covers most of the goal (section 1).
- The core needs only stable features: `metadata`, labels, show rules, `link`, `context`, `math.equation(alt:)` and `query`.
- No part of the design depends on an unreleased Typst feature. The HTML extension uses `--features html`, which ships in 0.15.1.

## 1. Existing work

The Universe table in `PLAN.md` still stands. GitHub found the projects below; none gives maths notations an identity or emits MathML `intent`. A code search for `intent` together with `math.equation` in Typst files returned no results.

| Project | Licence | Last push | What it does | Overlap |
|---|---|---|---|---|
| [Wybxc/mathyml](https://github.com/Wybxc/mathyml) | MIT | 2026-03-31 | GitHub mirror of mathyml: Typst maths to MathML via `html.elem("math")`. Vendored in [typsite](https://github.com/Glomzzz/typsite). | None; prior art for hand-built MathML |
| [xushengfeng/xmmath](https://github.com/xushengfeng/xmmath) | Apache-2.0 | 2026-10-06 | Typst maths syntax to MathML | None |
| [wcshds/typst-math-to-mathml-converter](https://github.com/wcshds/typst-math-to-mathml-converter) | MIT | 2025-01-03 | Converter | None |
| [munechika-koyo/sphinx-typst-math](https://github.com/munechika-koyo/sphinx-typst-math) | MIT | 2026-12-01 | Typst maths as MathML in Sphinx | None |
| Typlet, kern, signum, mmtypst, typstdoc | MIT or none | 2026 | Renderers and converters | None |
| [mcanouil/quarto-typst-extras](https://github.com/mcanouil/quarto-typst-extras) | MIT | 2026-12-13 | Adds maths alt text to Quarto's Typst output; with `math-alt-fallback: tex` a formula without alt text gets its TeX source (README, checked 2026-12-14) | Alt text only, Quarto-specific |

Limits of the search: GitHub rate-limited the code search part-way. Codeberg returned HTTP 429 to both the web search and its API (`/api/v1/repos/search`) during Phase 1. On 2026-12-14 the API still returned 429 (its `ratelimit` header showed 1,994 of 2,000 requests left), but the web search (`codeberg.org/explore/repos`) answered. It found mathyml for "mathyml", as a control. "typst mathml", "typst intent", "typst semantic", "typst accessibility", "typst alt text", "stex typst", "math intent" and "semantic math" found nothing relevant. The 492 repositories that match "typst" include four maths projects: tomath (notation macros), mathbox (coloured boxes), typst-math-api (renders maths to PDF) and math-notes (notes). None gives notation an identity or writes intent or alt text. Searches for "typst stex" and "typst OMDoc" returned nothing.

**synapse and nomos inside maths** (`spikes/phase1/synapse-in-math.typ`, `nomos-in-math.typ`):

- synapse 0.1.2: `$ G = syn("group") $` compiles and links, but it shows the notion's name as bold, coloured text. A notion cannot carry a maths notation.
- nomos 0.1.0: `#ncl($m$)` wraps the reference in `box` (`nomos.typ:88`), so `$ F = #ncl($m$) a $` renders as `m a` with a visible gap. Its PNG hash differs from `$ F = m a $`.

## 2. Element and metadata model

**User-defined elements** are not in 0.15.1 and have no merged PR on `main`. The tracking issue is [typst/typst#147](https://github.com/typst/typst/issues/147) (open). A maintainer (`isuffix`) wrote there that it needs rewrites of large parts of the compiler, and gave "two or three versions" as a guess. [#6547](https://github.com/typst/typst/pull/6547) rewrote the foundations of native elements only. A symbol therefore cannot be a real element in v0.1. On 2026-12-14 no open PR implemented #147: the only open PR that references it is [#8769](https://github.com/typst/typst/pull/8769), which adds `raw.highlight`.

**Highlighting mechanism: labels.** Both candidates give output identical to each other and leave the layout unchanged with highlighting off. Labels cost nothing measurable; `state` read in `context` costs 0.035 s more per 2,000 occurrences.

| Mechanism | Highlighting off | Highlighting on |
|---|---|---|
| None (baseline) | 0.104 s | — |
| Per-symbol label, `show label(…): set text(fill:)` | 0.101 s | 0.102 s |
| `state` read in `context` | 0.110 s | 0.137 s |

Median of 7 runs of `typst compile --input mode=… --input hl=… spikes/phase1/highlight-bench.typ`, 1,000 equations of `gop(a, ginv(b))`.

A label must not go on a nested `$…$`. Inside maths a nested equation is flattened and its label is lost, so show rules on it never fire. Labelling the nested equation's `body` works.

**Attaching identity to components.** A notation function calls `comp(…)` without knowing its symbol. Each occurrence therefore wraps its notation in a show rule that rewrites the generic `<denote-comp>` marker into a per-symbol label (`spikes/phase1/scoped-comp.typ`). The innermost rule wins, so both `gop(a, ginv(b))` and `ginv(gop(a, b))` resolve every component to the right symbol. Layout is unchanged, and the cost is 0.111 s against the 0.104 s baseline on the same 1,000 equations. Relabelling an already-labelled element prints "content labelled multiple times", so `comp` labels a two-child sequence (marker metadata and body) that the rule unpacks.

**Default maths class.** No scripting function exposes it. The lookup is `default_math_class` at `crates/typst-utils/src/lib.rs:385`, used only internally (`attach.rs:161`, `matrix.rs:299`, the lexer at `typst-syntax/src/lexer.rs:734`). The only class setter is `math.class` (`ClassElem`, `math/mod.rs:72`). The notation author must give the class where `denote` needs it. In the 0.15.1 source, `symbol` has no scripting method besides its constructor, no `str` method returns a class, and the only element with a `MathClass` field is `math.class`, so no other path exists.

## 3. HTML and MathML export

**Argument references.** MathML 4 (§5.1, [W3C Working Draft of 2026-12-10](https://www.w3.org/TR/2026/WD-mathml4-20261210/)): "An argument reference such as $name refers to a descendant element that has an attribute arg="name". Unlike id attributes, arg attributes do not have to be unique within a document. When searching for a matching element the search should only consider descendants in the MathML namespace, while stopping early at any elements that have a set intent or arg attribute, without descending into them."

The search stops at any element with `intent` or `arg`, so names can repeat across nesting levels. `denote` uses positional names `a`, `b`, `c`, … at every level. A nested occurrence sits inside its parent's `arg` wrapper. MathCAT 0.7.8 speaks the following structure as "a composed with b inverse", and speaks it the same when `arg` and `intent` share one element:

```html
<mrow intent="composed-with($a,$b)">
  <mrow arg="a"><mi>a</mi></mrow><mo>∘</mo>
  <mrow arg="b"><mrow intent="inverse:postfix($a)">
    <msup><mrow arg="a"><mi>b</mi></mrow><mrow><mo>−</mo><mn>1</mn></mrow></msup>
  </mrow></mrow>
</mrow>
```

An element with `intent` but no `arg` blocks the search, so MathCAT printed nothing for that shape. The cause was not traced.

**Concept names** are NCNames (§5.1 grammar: `concept-or-literal := NCName`, `property := S ':' NCName`). Letters, digits, `.`, `-` and `_` are allowed; `/`, `?` and `:` are not, and `:` starts a property. A leading `_` makes a literal. §5.2: "any string that is an NCName is allowed". MathCAT gave empty output for `a?b` and `algebra/group`.

The mapping `denote` uses:

1. The symbol's `intent:` if given. Core names come first ([core list](https://w3c.github.io/mathml-docs/intent-core-concepts/)), then open names ([open list](https://w3c.github.io/mathml-docs/intent-open-concepts/)).
2. Otherwise the identity lowercased, with every character other than a letter, digit, `.`, `-` or `_` replaced by `-` and a leading non-letter prefixed with `x-`. `algebra/group?op` becomes `algebra-group-op`; MathCAT speaks "algebra group op of a comma, b".
3. The full identity always goes in `data-denote-symbol`, so a lossy mapping loses no information.

Relevant concepts: core `composed-with` (∘, infix, no speech template), open `composition` (alias `compose`), core `inverse` (arity 1; "inverse of $a1", postfix form "$a1 inverse"), open `multiplicative-inverse` and `additive-inverse`, core `power`. No core concept exists for a group operation.

**Where Typst decides operator spacing** (paths under `crates/`, tag `v0.15.1`):

- Spacing is computed in the maths IR before HTML conversion: `spacing()` at `typst-library/src/math/ir/process.rs:278-315` compares neighbouring classes. Relation gets 5/18 em, binary 2/9 em, punctuation and large operators 1/6 em (`math/mod.rs:36-38`).
- `make_mo` (`typst-html/src/mathml.rs:1086-1196`) emits `form` only if it differs from the position-derived form (line 1131), and `lspace`/`rspace` only if they differ from the operator dictionary (lines 1137-1142). Other items get `<mspace>` (lines 538-551, 636-646).
- An `html.elem` MathML element becomes a `MathKind::Mathml` item with default properties, so its class is normal (`item.rs:468-475`), and its body is resolved as a separate list (`resolve.rs:~243`). A wrapped `∘` alone has no neighbours, gets 0 em, and Typst writes `lspace="0em"`. A wrapped `+` is first in its list and becomes prefix.

**Keeping spacing without `math.class`:** wrapping a whole row (`#w($f compose g$)`) or only the operands keeps the operator's `lspace`. Only wrapping the operator alone loses it. `denote` therefore wraps whole occurrences and arguments, and wraps an operator component only together with `math.class`.

**Searches** of Typst issues, PRs and the forum:

| Item | State | Summary |
|---|---|---|
| [#8262](https://github.com/typst/typst/issues/8262) | open | "Support annotating MathML with intent", for HTML and PDF/UA-2; "we will need to somehow expose the ability for users to specify intent". No API yet. |
| [#8263](https://github.com/typst/typst/issues/8263) | open | Accessible maths authoring. A maintainer (`reknih`): "Our tooling should take care to avoid degrading AT output by annotating partial subtrees", and "it would be best to allow the paper authors to define new semantics". |
| [#8983](https://github.com/typst/typst/issues/8983) | open | Grouping element in maths |
| [#8104](https://github.com/typst/typst/issues/8104) | open | Typed MathML API |
| [#7165](https://github.com/typst/typst/issues/7165) | open | "Replacing show rules": a show rule that replaces the element instead of wrapping it |
| [#7401](https://github.com/typst/typst/issues/7401) | open | Access to the source string of maths |
| [#8803](https://github.com/typst/typst/issues/8803) | open | A figure holding an equation is tagged as an image |
| Forum 10315, 9735, 7063 | — | Semantic markup, Unicode in MathML, accessibility in 0.14; found by title only, not read |

**Upstream changes.** None is needed for v0.1: `html.elem` already carries `intent`, `arg` and `data-*`. #8262 would let `intent` reach PDF/UA-2 tagging too.

## 4. Accessibility and PDF output

**Automatic MathML accessibility** has no dedicated tracking issue. #8262 is the nearest, and it states package-supplied intent as a goal without a design. Until it lands, `denote`'s generated alt text is the only route to PDF/UA-1.

**`a11y-extras`** gates only experimental PDF table accessibility: `pdf.table_summary`, `pdf.header_cell` and `pdf.data_cell` (`typst-library/src/pdf/mod.rs:18-22`). It has no effect on maths or HTML.

**`alt` in HTML:** the equation rule (`typst-html/src/rules.rs:822-841`) writes only `display` on `<math>`. `math.equation(alt:)` is dropped in HTML export.

**Alt text without a per-equation wrapper** (`spikes/phase1/alt-rewrite.typ`):

| Approach | PDF/UA-1 |
|---|---|
| `show math.equation: it => math.equation(alt: …, it.body)` | fails |
| Same, limited to `.where(alt: none)` | fails |
| Same, wrapped in `pdf.artifact` | fails |
| `show math.equation: it => { set math.equation(alt: …); it }` | fails |
| `show math.equation: set math.equation(alt: "static")` | passes, but cannot read the body |
| `#show: rewrite`, rewriting the evaluated document before equations are shown | passes |

The rewrite walks the content tree. It rebuilds sequences, `styled` nodes (`f(child, styles)` works positionally), and every element with a `body`, rewriting every content field so figure captions are covered. It keeps labels and numbering, and its PNG output is identical to the document without it. Equations inside `context` blocks stay unreachable to the rewrite, because `context` content is opaque; v0.2 reaches them another way (see "v0.2" below). Quarto hit the show-rule limit in [quarto-cli#13870](https://github.com/quarto-dev/quarto-cli/issues/13870). A replacing show rule (#7165) would remove the need for the rewrite.

## 5. Editor support (Tinymist 0.15.14)

Rerun with `TINYMIST=<path> python3 -I spikes/tinymist/client.py`. `gop` has `///` doc comments with parameter docs.

| Feature | Call in maths | Call in markup | Imported with `*` | `group.op(…)` in maths |
|---|---|---|---|---|
| Hover (signature, doc comment, parameter docs) | yes | yes | yes | no |
| Go to definition | yes | yes | yes, into `lib.typ` | no |
| Completion after `$ go` | yes | not tested | yes | no |
| Signature help | yes | yes | yes | no |

Inline maths in a doc comment is mangled in hover (`$a compose b$` shows as `rendersa∘b`). Signature help fires only at some cursor columns. Namespaced calls in maths get no editor support, so the API binds each symbol to a plain name.

## 6. KWARC and FLAMS

No Typst work was found under the KWARC or slatex GitHub organisations, or in the FLAMS and ftml sources. The kwarc.info site was not searched.

FLAMS reads `data-ftml-*` attributes ([ftml `parser/src/keys.rs`](https://github.com/flexiformal/ftml/blob/main/parser/src/keys.rs), 129 keys, GPL-3.0). A symbol application looks like this (simplified from `ftml/tests/leptos/public/all.en.html`):

```html
<mrow data-ftml-term="OMA" data-ftml-head="http://mathhub.info?a=…&m=testmorph&s=addition" data-ftml-notationid="">
  <mrow data-ftml-arg="11" data-ftml-argmode="a"><mi>a</mi></mrow>
  <mrow data-ftml-comp=""><mo>+</mo></mrow>
  <mrow data-ftml-arg="12" data-ftml-argmode="a"><mi>b</mi></mrow>
</mrow>
```

`denote` builds the same shape (occurrence `mrow`, argument `mrow`s, component `mrow`s), so emitting the term-level keys (`term`, `head`, `arg`, `comp`) is feasible. A page that FLAMS can load also needs module and symbol declarations and an archive layout; what that needs from a Typst page is *unverified*. Recorded as feasible for the term level only; not built.

## 7. Consumers of `intent`

- **MathCAT** supports intent in the release used by NVDA and JAWS ([arXiv:2407.06720](https://arxiv.org/html/2407.06720)). The NVDA add-on is [MathCAT](https://addons.nvda-project.org/addons/MathCAT.en.html). The MathCAT README says JAWS uses MathCAT, but gives no version, and no Freedom Scientific release note checked on 2026-12-14 names one, so the JAWS version is *unverified*.
- **MathJax / Speech Rule Engine:** no `intent` support. On 2026-12-14 the sources of [MathJax-src](https://github.com/mathjax/MathJax-src) 4.1.2 and [speech-rule-engine](https://github.com/Speech-Rule-Engine/speech-rule-engine) 5.0.0-rc.5 do not read an `intent` attribute anywhere; SRE builds its own semantic tree from the MathML. **Browsers and VoiceOver:** no evidence of intent support found (*unverified*).

`denote` tests against MathCAT's `mathml2text` CLI, which runs headless:

```sh
cargo install mathcat --version 0.7.8 --root <dir>     # not with --features include-zip
git clone --depth 1 --branch v0.7.7 https://github.com/daisy/MathCAT.git
<dir>/bin/mathml2text -r MathCAT/Rules --mathml '<math xmlns="http://www.w3.org/1998/Math/MathML">…</math>'
```

Input needs the MathML namespace. The rules and binary versions differ by one patch release; tests should pin both.

## Recommended architecture

**Reuse:** Typst's native MathML export, `html.elem` for attributes, `math.equation(alt:)` for PDF/UA-1, and `query`/`typst eval` for metadata. Nothing from other packages.

**Build:**

1. *Symbols* are functions returned by `symdef(ns, name, args:, notation:, speech:, intent:, …)` (renamed in Phase 2, see below); a 0-ary symbol is content. Calling a symbol with `denote-meta: true` returns its declaration, so `highlight`, `links` and `declare` accept the symbol itself.
2. *Modules* are namespaces: `namespace("algebra/group")` returns a value that `symdef` and `vardef` take as their first argument and use to prefix the identity.
3. *Occurrences* are `[#metadata(info)<denote-occ>#body]`. `info` holds the identity, kind, arity, argument structure and the finished speech string, so it is JSON-serialisable and alt text needs no lookup.
4. *Components* are resolved by a show rule scoped to each occurrence, into per-symbol labels `denote:<id>`. Highlighting and linking are show rules on those labels. A symbol without arguments is labelled once, at declaration.
5. *Alt text* comes from `deq(…)` per equation or from a document-level `#show: alt-text` rewrite; v0.2 extends the rewrite to equations inside `context`, tables and grids.
6. *HTML* is built at evaluation time only when the `html` feature is on, and reaches the document only under `target() == "html"`. Without the feature an occurrence has no `context` element. An occurrence is `<mrow intent data-denote-symbol>`, each argument is `<mrow arg data-denote-arg>`, and each component is `<mrow data-denote-comp>`, wrapped in `math.class` when the author gives a class.
7. *Tests* use a Python standard-library runner. Tytanic cannot run HTML tests or pass `--features` ([tytanic#200](https://github.com/typst-community/tytanic/issues/200), [#267](https://github.com/typst-community/tytanic/issues/267)), and one runner for both targets is simpler.

## Phase 2 discoveries

These came up while building the package, on Typst 0.15.1 unless stated otherwise.

**API names.** `symbol` and `module` are Typst built-in types, so a package function with either name would shadow them in any document that imports `*`. A namespace also cannot hand out constructors as dictionary fields: `group.op(a, b)` fails with "cannot directly call dictionary keys as functions", in maths and in code (`spikes/phase2/dict-call.typ`). The API is therefore `namespace(path)`, `symdef(ns, name, …)` and `vardef(name, ns: …)`.

**Brackets go inside the `arg` wrapper.** MathCAT 0.7.8 reads only the subtree that carries `arg`. With the brackets of `(a ∘ b)⁻¹` outside the wrapper it says "inverse of a composed with b", and with them inside it says "inverse of open paren a composed with b, close paren" (`spikes/intent/bracket-placement.typ`). `denote` puts them inside.

**PNG output is not a reliable layout test.** A zero-size item such as `metadata` in a maths row can shift anti-aliasing in Typst's PNG renderer. On 9 copies of `a ∘ b⁻¹` at 300 ppi, 263 pixels differ by 1/255 while the PDF page content streams are byte-identical (`spikes/layout/png-drift.typ`). The package tests compare PDF content streams and allow 1/255 in PNG.

**Browser calibration.** The spacing checker agrees with Chrome 158 and Firefox 153 on all 19 equation pairs in `tests/cases/` and on the negative control, where a wrapped `+` with no class moves glyphs by 7.094 px in Chrome and 7.100 px in Firefox. Firefox includes an operator's `lspace` and `rspace` in the `<mo>` element box, so the calibration page measures the text of each token with a DOM Range. Script bases wrapped in `<mrow arg>` keep the same superscript position in both browsers. The method and results are in `tests/README.md`.

**Compile time.** The benchmarks are `spikes/phase2/bench.typ`, 1,000 copies of `gop(a, ginv(b)) = gid`, and `bench-varied.typ`, 1,000 equations that each have their own variable, so that memoisation cannot reuse results. Each figure is the median of 30 runs of `hyperfine -N -w 3 -r 30 "typst compile --root ../.. --input variant=ref|denote bench.typ out.pdf"`, with `--features html --format html` for HTML, on Typst 0.15.1. "Before" is commit `fe3f14e`; "after" is the evaluation-time rework in the commits that follow it.

| Benchmark | Output | By hand (ms) | Before (ms) | After (ms) | After, `--ignore-system-fonts` (ms) |
| --- | --- | --- | --- | --- | --- |
| repeated | PDF | 93.3 | 124.4 | 108.4 | 48.9 (by hand 33.5) |
| repeated | HTML | 31.8 | 110.0 | 93.8 | 94.9 (by hand 31.7) |
| varied | PDF | 97.3 | 193.1 | 138.8 | 79.4 (by hand 37.8) |
| varied | HTML | 37.9 | 185.4 | 127.9 | 127.2 (by hand 37.9) |

PDF export scans system fonts for about 60 ms, and `--ignore-system-fonts` removes that. Without it, the PDF overhead of `denote` on the varied benchmark falls from 93.9 ms to 41.6 ms. The rework computes everything about a symbol once, at declaration, builds each occurrence's notation at evaluation time, and leaves out the `context` element when the `html` feature is off, since `target()` cannot then be `"html"` (`spikes/phase2/bundle-html.typ`). The `--timings` trace of the remaining cost shows script evaluation in `_make`, and in HTML the extra MathML elements the output needs: nine per equation, against five by hand. A PDF build with `--features html` takes the `context` path, with a mean of 99.5 ms on the varied benchmark without system fonts.

**Speech text.** MathCAT reads an open concept name from `intent: auto` as words, so `nle` in `tests/symbols.typ`, declared in namespace `arith`, is read as "arith le of …" (`tests/speech/group.txt`, line 5). A notation author who wants good speech should give a core concept name, such as `composed-with`, or a function.

## v0.2

These were tested on Typst 0.15.1.

**Alt text inside `context` blocks** (`spikes/v02/context-alt.typ`). `query` finds equations inside a `context` block once the block is laid out, even though the rewrite cannot see into it. The rewrite wraps each `context` block in a `context` of its own, followed by an end-marker `metadata`. The wrapper queries the equations between itself and the marker. It sets their alt text with show-set rules such as `show math.equation.where(body: b): set math.equation(alt: …)`, grouped as "Cost of the rules" describes. Show-set rules pass PDF/UA-1 (section 4), and explicit alt text still wins over them. The rules depend only on equation bodies, so the layout converges. A variant that adds rules only for equations whose queried alt is `none` does not converge, because those rules disappear on the next layout pass (`spikes/v02/context-alt-unstable.typ`). With the end marker added, PDF page content stays byte-identical to the hand-written document (`tests/cases/styling.typ`). Equations that a show rule creates are still out of reach.

**Tables and grids** expose their cells as `children`, and each cell has a `body`. The rewrite therefore rebuilds them in the same way as lists and reaches their equations directly. Only `context` blocks are wrapped.

**Cost of the rules.** Every element in a wrapped block checks every show rule in its style chain (`typst-realize/src/lib.rs:469` at tag v0.15.1). A `where(body: …)` selector compares content field by field, with no hash shortcut (`typst-library/src/foundations/content/raw.rs:355`). Rules keyed on location would avoid the comparisons, but show rules refuse location selectors (`typst-library/src/foundations/selector.rs:525`, `spikes/v02/context-alt-loc.typ`). Each equation therefore cannot get only its own rule in 0.15.1. Instead, the wrapper groups the equations by alt text, and each group shares one rule through `selector.or`. The largest group gets a plain `set math.equation(alt: …)`, which needs no matching. The show-set rules of the other groups override it, and explicit alt text overrides both (`tests/query/alt-opaque.typ`). Grouping uses a dictionary keyed by alt text, because `array.dedup` compares every pair of values (`typst-library/src/foundations/array.rs:1083`).

The benchmark is `spikes/v02/context-alt-bench.typ`, run as `hyperfine -N -w 1 -r 5 "typst compile --root ../.. --input case=CASE --input n=N context-alt-bench.typ out.pdf"`. Each figure is the median wall time in milliseconds. "Before" is commit `b3c9d9e`, which had one rule per distinct body and wrapped tables.

| Case | N | Before (ms) | After (ms) |
| --- | --- | --- | --- |
| No rewrite (`none`) | 1,000 / 2,000 | 147 / 223 | 160 / 223 |
| Distinct alt texts in one `context` block (`context`) | 1,000 / 2,000 | 1,277 / 4,500 | 1,305 / 4,279 |
| Distinct bodies, one alt text, one `context` block (`same-alt`) | 1,000 / 2,000 | 2,334 / 8,756 | 417 / 763 |
| Distinct equations in a table (`table`) | 1,000 / 2,000 | 1,790 / 7,161 | 496 / 922 |

Distinct alt texts in one block still cost the square of their number, because one rule per alt text is the minimum without location selectors. With 1,000 rules on labels that match nothing (`label-rules`), the block takes 383 ms against 147 ms without them. About a fifth of the extra cost in the `context` case is therefore the length of the style chain, and the rest is comparing bodies. Blocks are independent, so ten blocks of 100 equations cost a tenth of one block of 1,000.

**Precedence.** A symbol may declare `prec`, a number where higher binds tighter, and `assoc`, `"left"` or `"right"`. A compound argument gets no brackets when both symbols have a precedence and the argument's is higher, or equal on the side `assoc` names. In every other case it gets brackets as in v0.1, including whenever either symbol has no precedence, so v0.1 declarations render as before. `tight` stays, as a precedence above every number. The rule only reads the `prec` stored in the argument's occurrence metadata, so it adds no lookup. Layout pairs in `tests/cases/notation.typ` cover left associativity, mixed levels, prefix negation and a symbol without a precedence inside one with a precedence. sTeX's rule runs the other way. A notation declares `prec=OP;A1xA2…`, an operator precedence and one limit per argument (`doc/stex-devel.tex`, "notation"). A nested notation gets brackets when its operator precedence is greater than the limit of the slot it fills (`\_stex_maybe_brackets:nn` in `tex/stex.sty`, line 5359, commit 42a7db3 of 2026-12-10), so a lower number binds tighter, and equal numbers need no brackets. A constant has operator precedence −∞ and never gets brackets; a function without `prec` has 0 everywhere. sTeX's `assoc=` key describes sequence arguments, not a bracketing side, and it has no `tight`. `denote` puts one number on each symbol where sTeX puts one on each argument slot, and it uses the opposite direction, so a document ported from sTeX would have to invert its numbers.

**Found by the property-based tests** (`tests/fuzz.py`, Typst 0.15.1):

- *Symbol arguments in alt text.* `nadd(alpha, b)` gave the alt text `symbol("α") plus b`, and `arrow.r` printed every variant of the arrow: in maths a symbol argument is a `symbol` value, not content, and `speak` fell back to `repr`. Fixed; `tests/query/alt.typ` covers it.
- *A component as the base of a subscript* is not layout-neutral when the glyph has an italic correction: `#comp($P$)_(#a)` moves the subscript 2.64 pt to the right (`spikes/fuzz/script-base.typ`). A label alone does it, so any per-symbol label on a script base has the same effect. Open.
- *A large operator as a component* lost its limits in HTML: `#comp($sum$)_(#a)^(#b)` gave `<msubsup>` instead of `<munderover>`, and the PDF lost the 1/6 em before the summand (`spikes/fuzz/limits.typ`). A labelled element in maths gets introspection tags (`crates/typst-library/src/math/ir/resolve.rs:175`), so a labelled script base is a group, with no class and no limits. A label inside the class element keeps both, because `math.class` sets the limits from the class (`Limits::for_class`, `math/attach.rs:180`). **Fixed for `class: "large"`** (2026-12-13): a classed component that is a script base is now `math.class(class, [body<label>])`, in PDF and in HTML. The label stays outside the class element everywhere else: inside it, the bracketed base of `ginv(gop(a, b))` set its superscript 1.48 pt higher. Without a class the component still loses its limits. `nsum` in `tests/cases/notation.typ` covers display and inline style.
- *Scripts that merge make terms print alike.* After the fix above, `nidx(ginv(a), b)` and `ginv(nidx(a, b))` both printed as `a_b^(-1)`, and `nidx(ginv(nidx(a, a)), a)` like `ginv(nidx(nidx(a, a), a))`. Typst moves an outer script into an empty slot of a base `attach`, also past a nested level whose slot is filled (`spikes/fuzz/script-merge.typ`); before the fix, the occurrence's metadata stopped this and the scripts were nested. **Fixed** (2026-12-14): `symdef` probes the notation once for an `attach` with an argument as its base, and an occurrence with scripts in that position gets brackets, even when tight. The exception follows the usual reading of `x_i^2`: a base with only subscripts under added superscripts keeps the merge, so `ginv(nidx(a, b))` stays `a_b^(-1)` and `nidx(ginv(a), b)` is `(a^(-1))_b`. The decision reads the new `scripts` entry of the argument's metadata, so it is the same with `--features html`, and the alt text brackets the same way. `ginv(ginv(a))` is now `(a^(-1))^(-1)` where it was nested scripts.
- *A large operator before a bracket* in HTML: hand-written `sum_(i)^(n) (x + 1)` gives `∑` `rspace="0em"` and no gap, while in `denote` the argument wrapper hides the bracket and Typst writes a 1/6 em `<mspace>`. Chrome 158 moves the glyphs by up to 2.656 px; PDF is the same (`spikes/fuzz/large-before-fence.typ`). It is one more case of wrappers hiding neighbours, below. Open; the property-based tests skip it.
- *Scripts on an argument that already has scripts* are not merged in HTML: `ginv(x_1)` gives `<msup>` around `<msub>` where hand-written `x_1^(-1)` gives `<msubsup>` (`spikes/fuzz/nested-scripts.typ`). The `arg` wrapper causes it, and the intent needs that wrapper. PDF is not affected. Not checked in a browser. Open.
- *Scripts on an occurrence that has scripts* were not merged in PDF either: `sub(ginv(a), a)` set `(a^(-1))_a` where `a^(-1)_a` sets one attachment, because the occurrence's `metadata` stopped the merge (`spikes/fuzz/nested-scripts-pdf.typ`). Typst merges scripts only when the base is itself an `attach` (`crates/typst-library/src/math/ir/resolve.rs:514`). **Fixed without `--features html`** (2026-12-13): an occurrence whose notation is one `attach` is now an `attach`, labelled `<denote-occ-scripted>`, with its metadata at the start of a script and the components of each field resolved one by one. Metadata in the base would hide the italic correction of a glyph such as `P` (`spikes/fuzz/script-metadata.typ`). `tests/paged/scripts.typ` checks the pairs. With `--features html` the occurrence is a `context` element, which no outer `attach` can see through, so the scripts stay nested; and a notation whose only script is `primes` keeps the old form. As a side effect, such an occurrence comes after the occurrences in its base in `query` order.
- *Wrappers hide neighbours from Typst's HTML spacing.* `nneg(sin(a))` loses the 1/6 em that Typst writes as the `lspace` of `sin` after a minus, a shift of 2.66 px in Chrome 158 and Firefox 153, and `x_(gop(a, sin(a)))` loses it after `∘` in script style, as does a sum after a comma in a notation, such as `gcd (a, sum_(i)^(n) x)` in a subscript (`spikes/fuzz/large-argument.typ`). A text argument loses the 0.2222 em gap of a neighbouring space wherever no operator spacing absorbs it, such as in script style or after a prefix operator: `nneg(#"t")`, with its notation `#comp($-$) #a`, differs from `- #"t"` (`spikes/fuzz/text-in-script.typ`), and content under `overline` loses `math-shift: compact` when it is a single wrapper (`spikes/fuzz/cramped-wrapper.typ`). PDF is the same in all three. Open; a Typst option to resolve an `html.elem` body in its parent's list would fix them.
- *Text before `]` in script style.* Hand-written `x_(lr([ a, #"t" ]))` is wider than the same with `sym.bracket.r`, which is what `#comp($]$)` holds, so an interval with a text argument moves glyphs in script style; display style is unaffected (`spikes/fuzz/text-bracket.typ`). **Not a Typst bug** (traced 2026-12-14): the brackets play no part. With a literal `[`, the comma is inside a delimited group and the space after it stays. In `lr(#sym.bracket.l a, #"t" #sym.bracket.r)` the comma separates the arguments of `lr`, which joins them with a bare comma (`crates/typst-library/src/math/lr.rs`, line 33), so the space is lost, and in script style a space next to text is a gap. Escaping the comma (`\,`) gives the hand-written width, 24.171 pt (`spikes/fuzz/bracket-width.typ`). A notation such as `lr(#comp($[$) #a, #b #comp($]$))` should therefore write `#a\, #b`; the property-based tests now do, and no longer skip the case.
- *Typst bug, `(-"t")` in HTML.* Typst writes no `form` on the minus, and MathML Core makes the bracketed row infix, which Firefox 153 draws as `( −t )` (`spikes/html/prefix-form-text.typ`). It affects hand-written maths too. `denote`'s wrapper changes the row, so the spacing checker reports `nneg(#"t")` in brackets. See the recommendations below.
- *The spacing checker* now places the `lspace` and `rspace` of an embellished operator, such as `<munderover>` with an `<mo>` base, outside the scripted element, as MathML Core §3.3.1.2 "Layout of `<mrow>`" says. Without the rule it reported the `nsum` pairs as different, which Chrome 158 and Firefox 153 find the same.
- *The spacing checker* now passes inherited `style` properties from a removed wrapper to its children, and ignores `math-shift` where no superscript is below it (MathML Core, "The math-shift property"). Both rules come from the spec; the 2026-12-13 browser calibration did not cover them.
- *MathCAT* fails on an intent read by its generic rule whose last argument is a constant (`spikes/intent/constant-argument.typ`); see the recommendations below. It also fails when an argument's only content is another element with `arg`, which `denote` gives for an argument such as `overline(#a)` without an intent, because Typst drops overline from MathML (`spikes/intent/nested-arg.typ`). It is a different bug: canonicalisation drops the outer `arg`, and the intent rules report "intent arg '$a' not found" (0.7.8 and `main` at a9a81c0).
- *Precedence tables that print two terms alike.* `denote` accepted three kinds of table that make different terms render on the same PDF page: two symbols at one level with different `assoc`, a unary and a binary symbol at one level, and a tight symbol with a lower `prec` than its argument (`spikes/fuzz/incoherent-prec.typ`). **Handled** (2026-12-14): Ben chose an error, on by default, with an opt-out on each symbol, because Typst 0.15.1 has no user warnings. Where an argument gets no brackets, `_make` compares the two symbols. Since the argument is compound, not tight and unbracketed, it is at the outer symbol's level or above, and the check fires when (1) the outer symbol is tight; or the two share a `prec`, the argument has `assoc`, and (2) exactly one of the two has one argument, or (3) both have more and their `assoc` differs. An argument with `assoc: none` at the same level is safe: turned round, the term gets brackets. The check reads `assoc` and `check-prec` from the argument's metadata, which now holds both. It runs before the HTML branch, so it decides the same with `--features html`. The error names both identities, the kind and two terms that print alike, and says to change `prec`, `assoc` or `tight` or pass `check-prec: false` to either symbol (`tests/errors/prec-*.typ`; the opt-out is `tests/query/check-prec.typ`). The name `check-prec` says what is checked; a bare `check` would not. Kind (2) reads no notation, so it also stops a prefix operator over a right-associative one at one level, whose terms differ: `ng(rr(a, b))` is `-a + b`, and `rr(ng(a), b)` is `(-a) + b`. Two tables still print terms alike with the check on, because telling them apart needs the notation: a prefix and a postfix symbol with one argument at one level, and two symbols with the same notation at different levels (`fix` and `glyph` in the spike). `tests/fuzz.py` now also draws any table, and checks that the compile fails on the first clash exactly when its Python model of the check finds one, and that with the check off every pair of terms that print alike holds a nesting the model flags. It still draws symbols with one notation at one level, and has no non-tight postfix notation, so it cannot reach the two tables that the check misses.

## Upstream recommendations for Ben

These are suggestions. Ben filed the three marked as filed on 2026-12-13; nothing else was filed.

- typst/typst#147 (user-defined elements): would let a symbol be a real element that show rules select by type.
- typst/typst#8262 (intent API): would carry `intent` into PDF/UA-2 tagging. `denote`'s identity and argument structure match what it asks for.
- typst/typst#7165 (replacing show rules): would remove the need for the alt-text rewrite and its per-block rules, and would reach equations that show rules create.
- New issue: allow location selectors in show-set rules. `Selector::matches` already matches a location (`selector.rs:148`), but show rules refuse one (`selector.rs:525`). Alt-text rules could then compare locations instead of equation bodies, though the style chain would still hold one rule per equation. Whether an equation keeps its location once a show-set rule changes its alt text is *unverified*.
- New issue: expose `default_math_class` to scripting, so `comp` can infer the class.
- New issue: emit `alttext` (or similar) on `<math>` from `math.equation(alt:)` in HTML export.
- Tytanic #200 and #267: HTML tests and `--features`.
- Tinymist: hover and definition for namespaced calls in maths (`group.op(…)`).
- New Typst issue: keep a glyph's italic correction when it is the base of a subscript but carries a label or sits next to `metadata` (`spikes/fuzz/script-base.typ`). Without this, no introspectable marker on a script base is layout-neutral. Draft text: `spikes/fuzz/typst-issue-label-script.md`. Searched on 2026-12-14: no duplicate. `resolve_into_item` (`resolve.rs`, line 116) counts the label's tags as items and makes a group, although tags are meant not to affect layout (`process.rs`, line 151). Filed as [typst/typst#9168](https://github.com/typst/typst/issues/9168) on 2026-12-14.
- New Typst issue: in HTML export, a prefix operator before text inside brackets, such as `(-"t")`, gets no `form`, so browsers that follow MathML Core give it infix spacing. Reproducer and draft text: `spikes/html/prefix-form-text.typ` and `spikes/html/typst-issue-prefix-form.md`. Searched on 2026-12-13: no duplicate. Filed by Ben as [typst/typst#9167](https://github.com/typst/typst/issues/9167).
- New MathCAT issue: MathCAT 0.7.8 and `main` (a9a81c0) fail with "as_element: internal error" when the last argument of an intent read by the generic rule is a constant, so `pair(a, gid)` gets no speech. Reproducer and draft text: `spikes/intent/constant-argument.*` and `spikes/intent/mathcat-issue.md`. Searched on 2026-12-13: no open or closed issue reports it. Filed by Ben as [daisy/MathCAT#1255](https://github.com/daisy/MathCAT/issues/1255).
- New MathCAT issue: an intent argument whose only child also has `arg` is not found, because canonicalisation keeps only the inner `arg`. Reproducer and draft text: `spikes/intent/nested-arg.*` and `spikes/intent/mathcat-issue-nested-arg.md`. Searched on 2026-12-13: no open or closed issue reports it. Filed by Ben as [daisy/MathCAT#1257](https://github.com/daisy/MathCAT/issues/1257).
- New Typst issue: in HTML export, an option to lay out the body of an `html.elem` in maths as part of its parent's row, for spacing and form inference. Each wrapper `denote` adds is laid out as a row of its own, which hides its neighbours from Typst's spacing: after a minus (`spikes/fuzz/large-argument.typ`), before a bracket (`spikes/fuzz/large-before-fence.typ`), next to text (`spikes/fuzz/text-in-script.typ`) and under `overline` (`spikes/fuzz/cramped-wrapper.typ`). The same option would let scripts on a wrapped argument merge (`spikes/fuzz/nested-scripts.typ`). Not searched for duplicates.

## Open questions and decisions

Ben answered questions 1 and 2 on 2026-12-13, and left 3–5 to the implementer, who kept the current behaviour for the reasons given.

1. *Licence and author.* **Decided:** MIT, author "Ben M. Andrew". Before publishing, check again that the name `denote` is free on Typst Universe.
2. *Minimal bracketing.* Any compound argument is bracketed, so `nle(nadd(a, b), c)` renders as `(a + b) ≤ c`. Hand-written notation around an occurrence is never bracketed, so `-nadd(a, b)` renders as `-a + b`. **Decided:** keep this until precedence handling in v0.2. **Done in v0.2:** with `prec` declared, `nle(nadd(a, b), c)` renders as `a + b ≤ c`. Hand-written notation still has no precedence, so `-nadd(a, b)` still renders as `-a + b`.
3. *Variables and intent.* `vardef` sets no `intent` by default, so a variable is a plain `<mrow data-denote-symbol>` in HTML. **Kept:** a screen reader already speaks a variable's name from its token, and an intent would add nothing to that. An author who wants one can pass `intent:`.
4. *Lone-symbol components in HTML.* A component that is a single operator with no `class` is not wrapped, because a wrapper removes its spacing (`spikes/html/component-spacing.typ`). Hover highlighting then marks the whole occurrence instead of the operator. **Kept:** requiring a class would make every operator notation longer to write, and the occurrence is still highlighted by identity.
5. *Speech for notations that delimit their own arguments.* A fraction or function application groups its arguments visually without brackets, so `denote` adds none, and the speech author must make the reading unambiguous (`ndiv` in `tests/symbols.typ` says "the fraction … end fraction"). **Kept:** only the notation's author knows how a notation groups its arguments.
6. *Codeberg* was searched on 2026-12-14 through its web search and has no similar project (section 1). The claims marked *unverified* above remain open.
