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

## `html/`: MathML output

Compile with `typst compile --features html --format html`.

- `elem-in-math.typ`: `html.elem` inside maths passes `intent` through; `html.elem("mo", …)` nests `<mo>` in `<mo>`.
- `component-spacing.typ`: a wrapped component loses its operator spacing; `math.class` restores it as `<mspace>`.
- `operator-forms.typ`: which operators Typst gives explicit spacing, and which it leaves to the browser.
- `check_spacing.py`, `spacing-ref.typ`, `spacing-denote.typ`: prototype of the browser-free spacing checker. Expected result: equation 0 (`∘` with `math.class`) is equivalent; equations 1 and 2 (`+`) differ, because the prototype has no operator dictionary yet and a wrapped `+` gets `form="prefix"`.

## `stable/`: semantic output without experimental features

- `query-metadata.typ`: occurrence metadata read back with `typst eval`.
- `alt-show-rule.typ`: alt text set by a show rule; the text is right but PDF/UA-1 fails.
- `alt-wrapper.typ`: alt text set by an explicit equation wrapper; PDF/UA-1 passes and the layout is unchanged.
