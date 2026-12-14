# Handoff: `denote`, semantic maths markup for Typst (sTeX-style)

## Status (2026-12-14)

- **Phase 1: done.** Results are in `findings.md`. No stop condition holds, so Phase 2 went ahead.
- **Phase 2, v0.1 scope: done.** The package (`lib.typ`, `src/`), tests (`tests/`, 18 groups passing at the time; 30 on 2026-12-14), the worked example (`examples/group-theory.typ`, which passes PDF/UA-1) the README and the reference manual (`docs/manual.md`) are committed. `typst.toml` follows Universe conventions; nothing is published.
- **Calibration: done** in Chrome 158 and Firefox 153; both agree with the spacing checker (`tests/README.md`).
- **Upstream issues filed by Ben** (2026-12-13): [typst/typst#9167](https://github.com/typst/typst/issues/9167), [daisy/MathCAT#1255](https://github.com/daisy/MathCAT/issues/1255) and [#1257](https://github.com/daisy/MathCAT/issues/1257). The other recommendations at the end of `findings.md` wait on Ben.
- **Research rechecked** (2026-12-14): Codeberg was searched through its web search and has no similar project; `denote` is still free on Typst Universe (1,832 packages); five claims marked *unverified* are settled, including how sTeX brackets (`findings.md`, "v0.2"). Check the name again before publishing.
- **v0.2 features: done** (2026-12-13), with the package version kept at 0.1.0 at Ben's request. Symbols take `prec` and `assoc` (`docs/manual.md`, "Brackets"), and `alt-text` reaches equations inside `context` blocks, tables and grids (`findings.md`, "v0.2").
- **Alt-text optimisation: done** (2026-12-13). Tables and grids are rebuilt cell by cell and need no rules: 2,000 equations in a table take 922 ms, down from 7,161 ms. In `context` blocks, equations share one rule per alt text, and the most common alt text gets a plain set rule: 2,000 distinct bodies with one alt text take 763 ms, down from 8,756 ms. Distinct alt texts in one block still cost the square of their number (2,000 take 4,279 ms), because show rules refuse location selectors in 0.15.1, so one rule per equation is not possible (`findings.md`, "v0.2"). PDF/UA-1 passes and the layout tests are unchanged.
- **Property-based tests: done** (2026-12-13). `tests/fuzz.py` checks random symbols and terms against a Python model; `run.py` runs 20 examples as its 25th group. Fixes from what it found (`findings.md`, "Found by the property-based tests"): symbol arguments in alt text; occurrences with scripts merge with an outer script in PDF; a large-operator component with `class: "large"` keeps its limits; and a scripted argument at a script base gets brackets where merged scripts would print two terms alike (2026-12-14). The remaining open bugs there all need a Typst change.
- **Precedence check: done** (2026-12-14). As Ben decided, the compile stops by default when a precedence table prints two terms alike, and `check-prec: false` on a symbol turns it off (`docs/manual.md`, "Brackets"; `findings.md`, "Precedence tables that print two terms alike"). Two such tables need the notation to detect and are not checked.
- **Decided (Ben, 2026-12-14):** keep the script bracket rule's exception for `x_i^2`, and keep "higher binds tighter" for `prec`.
- **Filed** (2026-12-14): [typst/typst#9168](https://github.com/typst/typst/issues/9168), a label on a script base moves the subscript. The `]` width case turned out to be a comma separating the arguments of `lr`, not a Typst bug (`findings.md`).
- **Precedence defaults** (`findings.md`, "v0.2"): higher numbers bind tighter, `assoc` is `"left"` or `"right"`, and a symbol without `prec` keeps v0.1 bracketing. sTeX uses the opposite direction, with one number per argument slot (`findings.md`, "Precedence"); Ben kept the current direction on 2026-12-14.

## Goal

Build a Typst package, named `denote` (it separates a symbol's notation from its denotation), that gives mathematical symbols a *semantic identity* separate from their *notation*, in the spirit of sTeX for LaTeX.

The package has two layers. The *core* uses only stable Typst features and must work in a plain `typst compile` to PDF. The *HTML extension* uses Typst's experimental HTML export and is active only when the document is compiled to HTML.

**Core (stable Typst only).**

1. *Identity*: every occurrence of a symbol carries its identifier and argument structure as `metadata` that `query` can read.
2. *Highlighting*: optional styling by identity, such as colouring every occurrence of a symbol, or telling apart two symbols that render identically (group composition and function composition, both written `∘`).
3. *Linking*: optional links from each occurrence to the symbol's declaration in the document.
4. *Alt text*: equation alt text generated from the symbol declarations, so that a document using `denote` can pass PDF/Universal Accessibility (PDF/UA-1) export without hand-written alt text.

**HTML extension.** Mathematical Markup Language (MathML) output carrying MathML 4 `intent`/`arg` attributes, plus `data-*` symbol identifiers usable for hover, linking and highlighting by identity.

With all styling off, the output of both layers must look identical to writing the notation by hand. For PDF this means pixel-identical. For HTML it means identical spacing as rendered by a browser (see "Testing HTML spacing").

## Decisions already made (Ben, 2026-12-13)

- **Experimental features count as released.** A feature that ships in a stable Typst release behind `--features` (such as HTML export) does not trigger the "unreleased feature" stop condition. The core still must not depend on one.
- **Minimal bracketing is in v0.1.** An argument that is itself a compound occurrence gets parentheses. Without this, `ginv(gop(a, b))` and `gop(a, ginv(b))` both render as `a ∘ b⁻¹` (`spikes/layout/nesting-without-brackets.typ`). Full precedence handling is v0.2.
- **HTML spacing must match exactly**, and the test for it should not need a browser in the normal test loop. The design is in "Testing HTML spacing".
- **No symbol list or declarations index.** symbolist, nomos and amlos already do this. `denote` exposes its metadata so that a list package or a later adapter can use it.
- **No dependency on mannot for highlighting.** `text(fill:)` already leaves the layout unchanged.

## Decisions after Phase 2 (Ben, 2026-12-13)

- **Licence and author.** MIT, with the author name "Ben M. Andrew".
- **Bracketing stays minimal in v0.1.** No further bracketing work until precedence handling in v0.2; extra brackets such as `(a + b) ≤ c` are accepted until then.
- **Defaults kept for open questions 3–5 in `findings.md`.** Ben left these to the implementer, so the current behaviour stands; `findings.md` gives the reasons.

## Background (read first)

### sTeX: the reference design

- sTeX (Kohlhase & Müller, KWARC, FAU Erlangen-Nürnberg) is a LaTeX package collection for semantic markup. Repo: https://github.com/slatex/sTeX ; CTAN: https://ctan.org/pkg/stex ; manual and package docs are linked from the README.
- Concepts to borrow:
  - *Symbol declaration* (`\symdecl`, `\symdef`): a symbol has a global identifier (module + name), an arity, and one or more notations.
  - *Notation components* (`\comp`): mark which glyphs in a notation are the symbol itself, as opposed to its arguments. These are the glyphs to highlight and link.
  - *Modules*: namespacing and imports of symbols.
  - *Variables* vs constants (`\vardef`).
  - *Precedences/bracketing* for automatic parenthesisation.
  - *SMGloM*: a shared library of pre-declared symbols.
- sTeX's pipeline: pdflatex gives a normal-looking PDF. RusTeX converts to semantically annotated HTML (OMDoc-based annotations), and FLAMS manages and serves the results (https://kwarc.info/systems/sTeX/). There is also a VSCode extension (`kwarc.flams`).
- Related LaTeX work: SemanTeX (Sebastian Ørsted, https://ctan.org/pkg/semantex), keyval-based semantic maths. The LaTeX `knowledge` package links concept uses to their introduction; the Typst package synapse is based on it.

### MathML 4 `intent`: the target for HTML output

- MathML 4 lets `intent` and `arg` attributes go on any element. The value is a functional expression such as `intent="absolute-value($x)"`, where `$x` refers to a descendant carrying `arg="x"`.
- Spec: https://www.w3.org/TR/mathml4/ (chapter "Annotating MathML: intent"). Explainer: https://w3c.github.io/mathml-docs/intent-explainer . Paper: Carlisle, Libbrecht, Schubotz, Soiffer, "Author Intent: Eliminating Ambiguity in MathML", arXiv:2407.06720.
- The W3C Math WG keeps a core list of intent concept names. Use those names where a matching concept exists.

## Verified facts (Typst 0.15.1, tested 2026-12-13)

Every fact below comes from a test document in `spikes/`. Run `spikes/run.sh` to reproduce them. `spikes/README.md` lists what each file shows.

### Layout in PDF

- `metadata`, `link`, `text(fill:)`, `math.class`, labels, and a multi-letter function call in maths all give the same PNG hash as the hand-written notation. `box` changes the layout.
- In maths, a single-letter identifier such as `f(a, b)` is typeset as text and does not call the function `f`. Notation functions need names of two or more letters.
- Nesting notations without brackets gives ambiguous output (see "Decisions already made").

### Stable semantic output

- `typst eval 'query(<denote-occ>).map(it => it.value)' --in doc.typ` prints the metadata of every occurrence as JSON. `typst query` still works in 0.15.1 but prints a deprecation warning.
- `math.equation(alt: …)` exists. PDF/UA-1 export (`--pdf-standard ua-1`) fails on any equation without alt text.
- Alt text can be generated from occurrence metadata: `gop(a, ginv(b))` gives "a composed with the inverse of b".
- A show rule on `math.equation` that rebuilds the equation with `alt:` computes the right text but still fails PDF/UA-1, because the original equation without alt text stays in the document. An explicit wrapper (`#deq($…$)`) passes. Quarto hit the same limit: https://github.com/quarto-dev/quarto-cli/issues/13870 .
- The Typst accessibility guide (https://typst.app/docs/guides/accessibility/) says that alt text is currently required for accessible maths in all export formats, and that "in the future, Typst will automatically make math accessible in HTML and PDF 2.0 by leveraging MathML technology".

### HTML export

- HTML export emits native MathML. It needs `--features html` and warns that it is under active development.
- `html.elem` works inside maths and passes any attribute through: `intent`, `arg` and `data-*` all appear on the generated element.
- In PDF export, `html.elem` is dropped together with its content (warning: "MathML element was ignored during paged export").
- `context { if target() == "html" { html.elem(…) } else { body } }` is pixel-identical in PDF and compiles without `--features html`, because the `html` branch never runs. `target()` itself needs no feature flag.
- `html.elem("mo", $compose$)` gives `<mo><mo>∘</mo></mo>`, which is invalid MathML. Wrappers must be `mrow`.
- Wrapping a component on its own isolates it from its neighbours. An unwrapped `∘` gets `lspace="0.222em"`; a wrapped one gets `lspace="0em"`. A wrapped `+` gets an explicit `form="prefix"`, which changes its browser spacing. `math.class("binary", …)` around the wrapper restores the gap as `<mspace>` elements.
- Typst leaves the spacing of many operators (`+`, `−`, `!`, brackets) to the browser's operator dictionary and form inference.
- Variables are still emitted as Unicode Mathematical Alphanumeric Symbols (`<mi>𝑎</mi>`). Forum thread: https://forum.typst.app/t/can-i-avoid-special-unicode-characters-such-as-instead-of-the-regular-c-x-x-in-mathml-when-exporting-to-html/9735 .
- Experimental features in 0.15.1: `html`, `bundle`, `a11y-extras` (from `typst compile --help`). What `a11y-extras` does is not yet known.

### Existing packages (Typst Universe index of 2026-12-13, 1,832 packages)

| Package | What it covers | Decision |
|---|---|---|
| synapse 0.1.2 (MIT) | Links every reference to a prose concept back to its introduction, with synonyms; based on LaTeX `knowledge`. | Borrow ideas (introduce vs reference, synonyms). |
| nomos 0.1.0 (MIT), amlos 0.2.1 (MPL-2.0), symbolist 0.1.0 (MIT) | Symbol lists and nomenclature; nomos and amlos link symbols to the list. | Ignore; `denote` exposes metadata instead of building a list. |
| glossarium 0.5.10, glossy 0.9.2 (MIT) | Glossaries of prose terms. | Ignore. |
| mannot 0.4.0 (MIT) | Marks and annotates parts of equations; presentation only. | Ignore. |
| prismath 0.2.0 (MIT) | Colours brackets. | Ignore. |
| physica 0.9.8, axiom 0.1.0, intl-math 0.1.1 (MIT) | Notation macros without identity. intl-math translates operator names per language. | Ignore; intl-math is a model if alt text needs translation. |
| symbolx 1.1.0 (MIT-0) | Symbol variants through Private Use Area codepoints and a show rule. | Ignore; plain wrappers are already layout-neutral. |
| docbeacon 0.1.0 (MIT) | Accessibility checks for headings, figures, links and tables; not equations. | Ignore. |
| typsy 0.2.5 (Apache-2.0) | Classes, pattern matching, type checks. | Borrow ideas only. |
| mathyml (Codeberg, not on Universe) | Typst equations to MathML Core; predates native export. | Fallback only if native export cannot carry `intent`. |

No Universe package generates equation alt text, and none gives maths notations an identity. Two web searches found no sTeX-like Typst project. GitHub and Codeberg have not been searched systematically. As of the index above, `denote` is not taken; check again before any publication.

## Phase 1: investigation (do this first)

For every question, record the answer, the evidence (URL, file path and line, issue/PR number, or a test document added to `spikes/`), and the Typst version it applies to. Pin and record the exact Typst and Tinymist versions. Tinymist is not installed on Ben's machine as of 2026-12-13.

### 1. Existing work

- Search GitHub and Codeberg for semantic maths, MathML `intent` and equation alt-text projects for Typst.
- Test whether synapse and nomos references work inside `$…$`.

### 2. Typst core: element and metadata model

- *User-defined element types* (custom elements, custom types): find their status in 0.15.1 and on `main`, with the tracking issue or PR. This decides whether a symbol can be a real element that show rules target.
- Pick the highlighting mechanism: per-symbol labels, or `state` read in `context`. Both are layout-neutral; compare their compile-time cost on a document with 1,000 occurrences.
- Find how a component's maths class can be found. No Typst function returning a symbol's default class has been found. If there is none, the notation author must give the class.

### 3. HTML/MathML export (mostly answered above)

- Find the MathML 4 rule for resolving `$name` references in nested `intent` attributes, and design argument names for nested occurrences such as `gop(a, ginv(b))`.
- Find the syntax allowed in an intent concept name (for example, whether `/` is allowed), and define the mapping: core concept name if one exists, otherwise a valid open-concept name derived from the identity, with the full identity in `data-*`.
- Read where `typst-html` computes operator spacing, to see whether a wrapper can keep its neighbours' spacing without `math.class`.
- Search Typst issues, PRs and the forum for "intent", "MathML accessibility", "math alt text" and "semantic math".
- If the core cannot carry the attributes, state the minimal upstream change and whether one is already proposed. Do not open upstream issues or PRs: list them for Ben.

### 4. Accessibility and PDF output

- Find the tracking issue for the planned automatic MathML accessibility (HTML and PDF 2.0), and whether packages will be able to supply `intent` to it. If they will, `denote` alt text becomes the fallback for PDF/UA-1 and older Typst versions.
- Find what the `a11y-extras` feature does.
- Look for a way to set equation alt text without an explicit wrapper. A document-level show rule that rebuilds equations is one candidate; check that it passes PDF/UA-1.

### 5. Editor support (timebox: 1 hour)

- Record what Tinymist provides for user-defined functions called in maths: hover with doc comments, go-to-definition, completion. Influencing Tinymist from a package is out of scope.

### 6. KWARC / sTeX interop (timebox: 1 hour, optional)

- Check whether KWARC has Typst-related work and what HTML annotation format FLAMS consumes. Record feasibility only.

### 7. Consumers of `intent`

- Find which assistive technology or renderers use `intent` today (for example MathCAT, NVDA, MathJax/SRE), and pick one to test the HTML extension against. Without a real consumer, HTML tests only check strings the package wrote itself.

### Phase 1 deliverable and decision gate

Write `findings.md` containing:

- The existing-work table above, extended with the GitHub/Codeberg search.
- Answers to sections 2–7, with evidence.
- A recommended architecture, and a list of what to build and what to reuse.
- Any upstream Typst changes that would be needed.

**Stop and report to Ben before Phase 2** if any of these hold:

- An existing package already covers most of the goal.
- The core features cannot be built without an experimental feature.
- The design depends on a Typst feature that is in no stable release.

A failure of the HTML extension alone (for example, `intent` cannot be carried) is not a stop condition: record it and continue with the core.

## Phase 2: implementation (adjust to the Phase 1 findings)

### Sketch of the intended API (illustrative, not binding)

```typ
#import "@local/denote:0.1.0": *

#let group = module("algebra/group")
#let gop = group.symbol("op", args: 2, intent: "compose",
  notation: (a, b) => $#a #comp($circle.small$, class: "binary") #b$,
  speech: (a, b) => a + " composed with " + b)
#let ginv = group.symbol("inv", args: 1,
  notation: a => $#a^#comp($-1$)$,
  speech: a => "the inverse of " + a)

#deq($ gop(a, ginv(b)) $)
```

- `comp(...)` marks notation components (the glyphs that get highlighted and linked).
- Each occurrence carries its identity (module + name) and argument structure as `metadata`.
- `deq` builds the equation with generated alt text. Replace it if Phase 1 finds a way without a wrapper.
- Opt-in styling, such as `#show: denote.highlight(by: "symbol")` or a per-symbol colour map.
- Variables are declared separately from constants. The spec must say what a variable emits in PDF, in alt text and in HTML.
- Linking must define what happens when a symbol is used but not declared in the document (for example, one imported from a module file): `link` to a missing or duplicated label is a compile error.

### Outputs

- **PDF (core).** Optional highlighting of components; optional link from each occurrence to its declaration; generated equation alt text.
- **HTML (extension).** Each occurrence is an `mrow` carrying `intent="name($a,$b)"`, with `arg` on the argument subtrees and `data-denote*` identifiers on every element `denote` adds. All HTML code runs only under `target() == "html"`. An optional CSS/JS snippet for highlighting by identity on hover ships as a separate opt-in file.

### Scope

In scope for v0.1: symbol declaration with identity, arity, notation and speech text; components; modules as namespaces; variables; minimal bracketing; PDF highlighting, linking and alt text; the HTML `intent` extension (or the documented fallback).

Out of scope: type checking, full sTeX module semantics (inheritance, structures), a port of SMGloM, full precedence handling (v0.2), a symbol list, editor plugins.

### Testing HTML spacing

The checker compiles the hand-written and the `denote` version of each equation to HTML and compares a normalised form. No browser runs in the normal test loop. A prototype is in `spikes/html/check_spacing.py` (about 100 lines, Python standard library only).

1. *Unwrap*: remove every element with a `data-denote*` attribute, keeping its children; drop `intent`, `arg` and `data-*`; flatten plain `mrow` elements.
2. *Effective form*: before unwrapping, record each `mo`'s form in the tree the browser sees: the explicit `form` attribute, or else the MathML Core inference rule based on position in the row.
3. *Spacing sequence*: list each row as glyphs and gaps, adding `<mspace>` widths and explicit `lspace`/`rspace` together. Look up implicit spacing in the MathML Core operator dictionary by character and form. The prototype does not have the dictionary yet; a copy must be added to the repository.
4. *Compare* the two sequences.

The checker must still cover three cases:

- Stretchy brackets: check that no wrapper splits a row containing a stretchy `mo` from the content it stretches to.
- Script bases: `<msup><mrow arg="x"><mi>b</mi></mrow>…` may change superscript placement through italic correction. Settle this during calibration.
- CSS selectors: Typst's stylesheet and the browser's MathML stylesheet contain child selectors such as `munder > :nth-child(2)`. Use a pure-Python selector engine (for example soupsieve) to check that wrappers match no rule and every original element matches the same rules as before.

*Calibration*: a generated HTML page shows each reference/`denote` pair and reports the x-position of every glyph with `getBoundingClientRect`. Ben opens it by hand in Firefox and Chrome when the Typst version changes. A disagreement with the checker means the model is missing a rule.

### Engineering requirements

- Pin the Typst version (0.15.1 at the time of writing), and say in the README which versions are supported.
- Choose a test runner. Tytanic is the community tool; check that it supports 0.15.
- Tests:
  - PNG hashes: styling-off output is pixel-identical to the hand-written notation; snapshots of highlighted output.
  - `typst eval` queries that assert identities, argument structure and generated alt text.
  - Compile the example under `--pdf-standard ua-1`.
  - HTML: snapshot tests of the exact `intent`/`arg` attributes, and the spacing checker.
- Examples folder: a short worked document (for example group theory basics) that uses every feature.
- README: what the package does, how it relates to sTeX and MathML intent, known limitations, and any upstream dependency.
- Package layout and `typst.toml` follow Typst Universe conventions, so publishing later is easy. Do not publish.

## Working rules

- Ground every claim about Typst internals or other packages in a source (code, docs, issue) or a test you ran. Ben wants authoritative sources, and wants claims you could not verify marked as such.
- Prefer small, incremental changes and commits.
- Do not open upstream issues or PRs, publish packages, or contact maintainers. List those as recommendations instead.

## Report back with

1. `findings.md` (Phase 1).
2. If Phase 2 ran: the package, tests, example, and a short summary of what works, what does not, and what is blocked upstream.
3. A list of open questions for Ben.
