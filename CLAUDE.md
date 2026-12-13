# denote

A Typst package that gives mathematical symbols a semantic identity separate from their notation, in the spirit of sTeX. The plan, background and decisions are in @PLAN.md. Phase 1 results go in `findings.md`.

## Constraints

- **Typst version.** Pinned to 0.15.1. Every claim about Typst behaviour names the version it was tested on.
- **Core.** Uses only stable Typst features and compiles with a plain `typst compile` to PDF. Experimental features that ship in a stable release behind `--features` count as released, but the core must not depend on one.
- **HTML extension.** `html.elem` code runs only when `"html" in dictionary(std)`, and HTML output reaches the document only through `context { if target() == "html" { … } }`, so the core compiles without `--features html`. Without the feature, `target()` cannot be `"html"` (`spikes/phase2/bundle-html.typ`), so occurrences skip `context`.
- **Layout neutrality.** With all styling off, PDF output is pixel-identical to the hand-written notation, and HTML output has identical browser spacing. Do not use `box` around components: it changes the layout.
- **Notation function names.** Two or more letters. A single-letter call such as `f(a)` in maths is typeset as text.
- **MathML wrappers.** Use `mrow`. `html.elem("mo", …)` nests `<mo>` in `<mo>`.
- **Scope.** No symbol list, no dependency on mannot. Precedence is one number per symbol (`prec`, `assoc`); hand-written notation has none.

## Evidence

- Ground every claim about Typst internals or other packages in a source (code, docs, issue) or a test document. Mark unverified claims as unverified.
- Each verified fact has a test document in `spikes/`, listed in `spikes/README.md`. Run `spikes/run.sh` to reproduce them.
- Compare PDF layout against a hand-written reference by the PDF page content streams. PNG output can differ by 1/255 when a maths row holds a zero-size item (`spikes/layout/png-drift.typ`), so a PNG hash is not enough.
- Read semantic output with `typst eval 'query(<label>)…' --in doc.typ`. `typst query` is deprecated in 0.15.1.

## Working rules

- Small, incremental commits.
- Do not open upstream issues or PRs, publish packages, or contact maintainers. List these as recommendations for Ben.
- Package layout and `typst.toml` follow Typst Universe conventions.
- Prose (README, findings, docs) uses British spelling and Plain English.

## Tests

- Run `python3 -I tests/run.py` from the repository root; `--update` rewrites expected outputs, and a word after the options filters by path. @tests/README.md describes each kind of test.
- Run tests in `nix develop` (`flake.nix`): it pins Typst, Python with Hypothesis, and MathCAT. Without Hypothesis or MathCAT their tests fail unless `--skip-missing` is passed.
- `tests/fuzz.py` is the property-based test; `run.py` runs a fixed 20 examples, and `tests/fuzz.py --examples N --jobs 2` searches further.
- Repeat the browser calibration in `tests/README.md` whenever the Typst version changes.
