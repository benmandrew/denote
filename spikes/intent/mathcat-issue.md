# Draft issue for daisy/MathCAT

Not filed. Template: `.github/ISSUE_TEMPLATE/10-bug_report.md`.

**Title:** Crash in canonicalize when the last intent argument is an mrow with its own intent

---

**Describe the bug**

If the last argument of an intent read by the generic rule ("f of …") is an `mrow` with an intent that has no arguments, MathCAT fails with an internal error. `f`, `negative`, `inverse` and `pair` fail. `plus` and `composed-with` work.

**To Reproduce**

```sh
mathml2text -r Rules --mathml '<math xmlns="http://www.w3.org/1998/Math/MathML"><mrow intent="f($a)"><mrow arg="a" intent="g"><mi>x</mi></mrow></mrow></math>'
```

This exits with status 101 and prints nothing. If `mathml2text` prints the error instead of calling `panic!`, the error is:

```
'as_element: internal error -- found non-element child (text? 'Some(Text { text: "" })')' at src/canonicalize.rs:5525:0
```

`IntentErrorRecovery: IgnoreIntent` gives the same error.

**Expected behavior**

"f of g". MathCAT says this when the intent is on the `mi`: `<mrow intent="f($a)"><mi arg="a" intent="g">x</mi></mrow>`.

| MathML (inside `<math>`) | Result |
|---|---|
| `<mrow intent="f($a)"><mrow arg="a"><mrow intent="g"><mi>x</mi></mrow></mrow></mrow>` | error |
| `<mrow intent="f($a,$b)"><mrow arg="a" intent="g"><mi>x</mi></mrow><mo>+</mo><mrow arg="b"><mi>y</mi></mrow></mrow>` | "f of g comma, y" |
| `<mrow intent="f($b,$a)"><mrow arg="a" intent="g"><mi>x</mi></mrow><mo>+</mo><mrow arg="b"><mi>y</mi></mrow></mrow>` | error |
| `<mrow intent="f($a)"><mrow arg="a" intent="g($b)"><mi arg="b">x</mi></mrow></mrow>` | "f of g of x" |

**Desktop**

- OS: macOS 26.7.3, `mathml2text` from the command line
- Version: MathCAT 0.7.8 with the v0.7.7 rules; also `main` at a9a81c0

**Additional context**

`mathml2text` exits with status 101 and no message on every error, because the panic hook from `init_panic_handler` prints nothing outside tests.
