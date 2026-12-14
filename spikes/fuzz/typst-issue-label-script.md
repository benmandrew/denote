# Draft issue for typst/typst

Not filed. Template: `.github/ISSUE_TEMPLATE/1-bug.yml`. Reproducer: `label-kerning.typ`.

**Title:** Math: a label on a script base moves the subscript

---

**Description**

```typ
#let P = $P$.body
$ P_e $
$ #[#P<l>]_e $
```

The label moves the subscript of the second `P` to the right: the equation is 13.391 pt wide instead of 10.751 pt. The subscript loses the kerning that tucks it under `P`. A base without kerning, such as `x`, is not affected, and neither is a superscript.

A label should not change the layout. Packages that label parts of an equation, to query them or style them with show rules, cannot avoid this.

Cause, as far as I can tell: a labelled element is surrounded by introspection tags, which `crates/typst-library/src/math/ir/resolve.rs` (line 175) keeps as `MathItem::Tag`. The base then resolves to three items instead of one glyph, and is laid out as a group, which has no kerning. The group also loses the glyph's class: a labelled `sum` loses its limits in HTML export and the thin space after it in PDF.

**Operating system**

macOS

**Typst version**

- [x] I am using the latest version of Typst (0.15.1)
