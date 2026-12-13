# Draft issue for daisy/MathCAT

Not filed. Template: `.github/ISSUE_TEMPLATE/10-bug_report.md` ("Bug report").

**Title:** Crash in canonicalize ("as_element: internal error") when the last intent argument is an mrow with an intent of its own

---

**Describe the bug**

MathCAT fails with an internal error when the last argument of an `intent` is an `mrow` that carries its own intent with no arguments, such as a constant. It happens only when the outer intent is read by the generic rule ("f of …"): `f`, `negative`, `inverse` and `pair` fail, `plus` and `composed-with` do not.

**To Reproduce**

1. Run:
   ```sh
   mathml2text -r Rules --mathml '<math xmlns="http://www.w3.org/1998/Math/MathML"><mrow intent="f($a)"><mrow arg="a" intent="g"><mi>x</mi></mrow></mrow></math>'
   ```
2. mathml2text exits with status 101 and prints nothing.
3. With the `panic!` calls in `src/bin/mathml2text.rs` changed to print the error, the error is:
   ```
   MathCAT crash! Please report the following information: 'as_element: internal error -- found non-element child (text? 'Some(Text { text: "" })')' at src/canonicalize.rs:5525:0
   ```
   The same error occurs with `IntentErrorRecovery` set to `IgnoreIntent`, the library default.

**Expected behavior**

"f of g", which is what MathCAT says when the inner intent is on an `mi` instead: `<mrow intent="f($a)"><mi arg="a" intent="g">x</mi></mrow>`.

More cases, each inside `<math xmlns="http://www.w3.org/1998/Math/MathML">`:

| MathML | Result |
|---|---|
| `<mrow intent="f($a)"><mrow arg="a" intent="g"><mi>x</mi></mrow></mrow>` | error |
| `<mrow intent="f($a)"><mrow arg="a"><mrow intent="g"><mi>x</mi></mrow></mrow></mrow>` | error |
| `<mrow intent="f($a,$b)"><mrow arg="a"><mi>x</mi></mrow><mo>+</mo><mrow arg="b" intent="g"><mi>y</mi></mrow></mrow>` | error |
| `<mrow intent="f($a,$b)"><mrow arg="a" intent="g"><mi>x</mi></mrow><mo>+</mo><mrow arg="b"><mi>y</mi></mrow></mrow>` | "f of g comma, y" |
| `<mrow intent="f($b,$a)"><mrow arg="a" intent="g"><mi>x</mi></mrow><mo>+</mo><mrow arg="b"><mi>y</mi></mrow></mrow>` | error |
| `<mrow intent="f($a)"><mrow arg="a" intent="g($b)"><mi arg="b">x</mi></mrow></mrow>` | "f of g of x" |
| `<mrow intent="plus($a,$b)"><mrow arg="a"><mi>a</mi></mrow><mo>+</mo><mrow arg="b"><mrow intent="g"><mi>e</mi></mrow></mrow></mrow>` | "a plus g" |

**Screenshots**

Not applicable.

**Desktop (please complete the following information):**

- OS: macOS 26.7.3
- Browser: none, `mathml2text` from the command line
- Version: MathCAT 0.7.8 (crates.io) with the v0.7.7 rules; also `main` at a9a81c0 (0.7.15-alpha.1)

**Smartphone (please complete the following information):**

Not applicable.

**Additional context**

Found by property-based testing of a Typst package that writes MathML `intent`. In a screen reader the whole expression fails, so a constant such as the identity element `e` cannot be the last argument of a function.

Separately, `mathml2text` exits with status 101 and no message on any error: `main` calls `panic!`, and the panic hook installed by `init_panic_handler` prints nothing outside tests.
