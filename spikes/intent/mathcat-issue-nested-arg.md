# Draft issue for daisy/MathCAT

Not filed. Template: `.github/ISSUE_TEMPLATE/10-bug_report.md`.

**Title:** Intent argument not found when its only child also has `arg`

---

**Describe the bug**

If an intent argument's only child is another element with an `arg` attribute, MathCAT cannot find the argument. Canonicalization merges the two rows and keeps only the inner `arg`.

**To Reproduce**

```sh
mathml2text -r Rules --mathml '<math xmlns="http://www.w3.org/1998/Math/MathML"><mrow intent="f($a)"><mo>−</mo><mrow arg="a"><mrow arg="c"><mi>x</mi></mrow></mrow></mrow></math>'
```

This exits with status 101 and prints nothing. If `mathml2text` prints the error instead of calling `panic!`, the error is:

```
Pattern match/replacement failure!
caused by: intent arg '$a' not found
```

The MathML in the message shows `<mi arg='c'>x</mi>` directly under `<f intent='f($a)'>`: the `arg="a"` row is gone.

**Expected behavior**

"f of x". MathCAT says this when the inner row has no `arg`, or when both are named `a`.

| MathML (inside `<math>`) | Result |
|---|---|
| `<mrow intent="f($a)"><mo>−</mo><mrow arg="a"><mrow arg="a"><mi>x</mi></mrow></mrow></mrow>` | "f of x" |
| `<mrow intent="f($a)"><mo>−</mo><mrow arg="a"><mrow><mrow arg="c"><mi>x</mi></mrow></mrow></mrow></mrow>` | error |
| `<mrow intent="f($a)"><mo>−</mo><mrow arg="a"><mrow arg="c" intent="g($d)"><mi arg="d">x</mi><mo>!</mo></mrow></mrow></mrow>` | error |
| `<mrow intent="plus($a,$b)"><mrow arg="a"><mi>x</mi></mrow><mo>+</mo><mrow arg="b"><mrow arg="c"><mi>y</mi></mrow></mrow></mrow>` | error |

With `IntentErrorRecovery: IgnoreIntent` the first example is read as "negative x", without the intent.

**Desktop**

- OS: macOS 26.7.3, `mathml2text` from the command line
- Version: MathCAT 0.7.8 with the v0.7.7 rules; also `main` at a9a81c0

**Additional context**

Found by generating MathML from Typst, where an argument wrapper can hold only another argument wrapper. Not the same as #1255, which fails earlier, in `as_element`.
