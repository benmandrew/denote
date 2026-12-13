# Draft issue for typst/typst

Not filed. Template: `.github/ISSUE_TEMPLATE/1-bug.yml`. Reproducer: `prefix-form-text.typ`.

**Title:** MathML: prefix operator before text in brackets is infix in the browser, `(-"t")` renders as `( −t )`

---

**Description**

```typ
$ (-"t") $
```

with `typst compile --features html --format html` gives

```html
<mrow><mo>(</mo><mrow><mo>−</mo><mtext>t</mtext></mrow><mo>)</mo></mrow>
```

The minus has no `form`. MathML Core makes it infix:

- [§ 3.2.5.1](https://w3c.github.io/mathml-core/#definition-of-space-like-elements): an `mtext` is space-like.
- [§ 3.2.4.1](https://w3c.github.io/mathml-core/#embellished-operators): a grouping element "whose in-flow children consist (in any order) of one embellished operator and zero or more space-like elements" is an embellished operator. So the inner `mrow` is one.
- [§ 3.2.4.2](https://w3c.github.io/mathml-core/#dictionary-based-attributes): the inner `mrow` is neither first nor last in the outer row, so "the embellished operator has form infix". `−` infix has `lspace` and `rspace` 0.2222em, and [§ 3.3.1.2](https://w3c.github.io/mathml-core/#layout-of-mrow) adds them around the inner `mrow`.

Firefox 153 does this: it draws `( −t )`, with 8.89 px on each side of `−t` at 40 px. The PDF draws `(−t)`. With `<mo form="prefix">` Firefox draws `(−t)`. `$ (-t) $` is correct, because `<mi>` is not space-like. Chrome 158 draws `(−t)` in all cases, but it ignores the form of an embellished `mrow` even with `<mspace>`, which is against the spec.

`[-"t"]`, `abs(-"t")`, `(+"t")` and `(- #h(1em))` behave the same.

Cause: `handle_fenced` handles the body with `ctx.handle_into_node(&item.body)` (`crates/typst-html/src/mathml.rs`, line 1047), so the body never goes through the `EmbellishmentContext` code in `handle_realized` (line 559). `make_mo` then compares the minus's form with its position in the inner row (prefix), not with the position of the embellished operator in the outer row (infix), and leaves out `form`.

Suggested fix: when a fenced body is an embellished operator, set the embellishment context with its position between the fences, so that `make_mo` writes `form="prefix"`.

**Operating system**

macOS

**Typst version**

- [x] I am using the latest version of Typst (0.15.1; the code is the same on `main` at 1af45c6794)
