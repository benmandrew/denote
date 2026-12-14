# Tests

Run `python3 -I tests/run.py` from the repository root, in `nix develop`: the flake gives the pinned Typst, Python with Hypothesis, and MathCAT (see `flake.nix`). Without Hypothesis or MathCAT the tests that need them fail; `--skip-missing` skips them instead. A word after the options filters tests by path, for example `python3 -I tests/run.py query`. `--update` rewrites the expected outputs; review the diff before committing it.

Tytanic is not used: it cannot run HTML tests or pass `--features` ([tytanic#200](https://github.com/typst-community/tytanic/issues/200), [#267](https://github.com/typst-community/tytanic/issues/267)).

## Kinds of test

| Folder | Check |
|---|---|
| `cases/` | Each file shows hand-written equations with `--input variant=ref` and the `denote` versions otherwise, through `pair` from `pair.typ`. The PDF page content streams must be byte-identical, and Typst's PNG output may differ by at most 1/255 per channel. In HTML, the spacing checker must find every pair equivalent, and the `denote` MathML must match `NAME.mathml`. |
| `paged/` | As `cases/`, but only in PDF without `--features html`: pairs that differ with the feature on or in HTML for reasons recorded in `findings.md`. |
| `negative/` | Known-bad wrappers. The spacing checker must report them, so it cannot pass by accident. |
| `query/` | The first line is `// query: EXPR`; the result of `typst eval EXPR` must match `NAME.json`. |
| `errors/` | The first line is `// error: TEXT`; compiling must fail with `TEXT` in the message. |
| `snapshots/` | Styled output at 200 ppi must match `NAME.png` pixel for pixel. |
| `ua1/` | Must compile with `--pdf-standard ua-1`. `examples/*.typ` are checked the same way. |
| `speech/` | MathCAT's reading of each equation in the HTML export must match `NAME.txt`. Needs `MATHCAT` and `MATHCAT_RULES`. |
| `fuzz.py` | Property-based tests with Hypothesis: random symbols and terms, checked against a Python model. See "Property-based tests" below. |

`symbols.typ` declares the symbols the tests share.

## Property-based tests

`tests/fuzz.py` declares random symbols (notation shapes, kinds, intents, speech, `prec` and `assoc`), builds random terms over them with their tree rotations, and checks each term against a Python model of the notation, the bracketing rule and the speech. Most examples draw precedence tables without the patterns that are ambiguous by design (`spikes/fuzz/incoherent-prec.typ`), so with them the ambiguity check must still pass. The others draw any table, and check that `denote` stops the compile exactly when a Python model of its precedence check says it should, and that with the check off every pair of terms that print alike holds a nesting the model flags. Its docstring lists the seven checks: layout against the hand-written form, metadata, alt text, HTML spacing and `intent` structure, MathCAT, ambiguity, and the precedence check.

`run.py` runs 20 examples in a fixed order, so the normal loop is repeatable. For a longer search with fresh examples:

```sh
nix develop -c python3 -I tests/fuzz.py --examples 2000 --jobs 2
```

Hypothesis shrinks a failure to a small example and saves it in `tests/.tmp/hypothesis`, so the next run tries it first. `--jobs J` runs J processes, each with its own seed and a share of the examples. One process runs about 10 examples a second and two about 14; more do not help on an 8-core machine, because the Typst and MathCAT runs of each example already run in parallel. Each process works in its own folder, `tests/.tmp/fuzz/pPID`, so runs and the test suite can go at once. The failing document is `failure.typ` in that folder, and its path is printed; compile it with `--input variant=ref`, `denote`, `alt` or `deq`.

## Why PDF content and not PNG hashes

Typst's PNG renderer can shift anti-aliasing by one level when a maths row holds an extra zero-size item, such as `metadata`. The PDF page content stays byte-identical. `spikes/layout/png-drift.typ` shows this with `$ #metadata(none) a compose b^(-1) $`, repeated 9 times at 300 ppi: 263 pixels differ by 1/255 from the hand-written equation, and the PDF content stream is unchanged. The layout tests therefore compare PDF content and allow that one level in PNG.

## Spacing checker

`tools/check_spacing.py` compares the hand-written and `denote` HTML without a browser. Its docstring lists the rules it applies: operator form inference and the MathML Core operator dictionary (`tools/mathml-operators.json`), stretchy brackets, and the child-position rules of the user-agent and Typst stylesheets. Regenerate the dictionary with `tools/gen_operators.py` from a checkout of [typst-assets](https://github.com/typst/typst-assets) at the tag that matches the Typst version.

## Calibration

`tools/calibrate.py ref.html denote.html out.html` writes a page that measures the text of every token in each pair with a DOM Range. Element boxes do not work here, because Firefox includes an operator's `lspace` and `rspace` in the `<mo>` box. Repeat it whenever the Typst version changes:

```sh
for v in ref denote; do
  typst compile --root . --features html --format html --input variant=$v tests/cases/notation.typ /tmp/n-$v.html
done
python3 -I tests/tools/calibrate.py /tmp/n-ref.html /tmp/n-denote.html /tmp/calibrate.html \
  --chrome "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
```

`--chrome` runs headless Chrome with a throwaway profile and prints the verdict. Open the page in Firefox by hand; the verdict is at the top, and the background is green when every pair matches and red otherwise. For a check without a window, take a headless screenshot with an empty profile directory: `firefox --headless --no-remote --profile <dir> --screenshot shot.png file:///tmp/calibrate.html`. A disagreement with the checker means the checker is missing a rule.

Results on 2026-12-13, Typst 0.15.1:

- HeadlessChrome 158, `cases/notation.typ` and `cases/styling.typ`: all 19 equation pairs have the same glyph positions (tolerance 0.01 px). This includes arguments wrapped as script bases (`<msup><mrow arg="a"><mi>b</mi></mrow>…`), so the wrapper does not change superscript placement in Chrome.
- Firefox 153 (headless, screenshot of the verdict page): the same 19 pairs have the same glyph positions.
- 2026-12-13, after the property-based tests found a false report on `-"t"`: Chrome 158 and Firefox 153 give `<mo>−</mo><mtext>t</mtext>` prefix spacing, although MathML Core counts `<mtext>` as space-like. The checker's form inference now ignores only `<mspace>`. Both browsers find all 20 pairs of `cases/notation.typ` the same, the new `-"t"` pair included.
- 2026-12-13, after adding `nsum` and the checker rule for embellished operators: Chrome 158 and Firefox 153 find all pairs of `cases/notation.typ` the same, the two `nsum` pairs included. Chrome finds `sum_(i)^(n) (x + 1)` against `nsum(i, n, nadd(x, 1))` different by up to 2.656 px, and so does the checker (`spikes/fuzz/large-before-fence.typ`).
- Negative control, `spikes/html/spacing-ref.typ` against `spikes/html/spacing-denote.typ`: both browsers report equation 2 (a wrapped `+` with no class) as different, with glyphs moving by 7.094 px in Chrome and 7.100 px in Firefox. The checker reports the same equation, and finds the classed `+` in equation 1 equivalent, as both browsers do.

## MathCAT

`flake.nix` builds MathCAT's command-line tool (crate 0.7.8) and fetches the v0.7.7 rules, and its dev shell sets `MATHCAT` and `MATHCAT_RULES`:

```sh
nix develop -c python3 -I tests/run.py speech
```

To build it without Nix, outside the repository:

```sh
cargo install mathcat --version 0.7.8 --root <dir>
git clone --depth 1 --branch v0.7.7 https://github.com/daisy/MathCAT.git <rules-dir>
MATHCAT=<dir>/bin/mathml2text MATHCAT_RULES=<rules-dir>/Rules python3 -I tests/run.py speech
```

Do not build it with `--features include-zip`: that build cannot find its rules.
