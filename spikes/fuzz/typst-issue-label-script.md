# Draft issue for typst/typst

Filed as [typst/typst#9168](https://github.com/typst/typst/issues/9168) on 2026-12-14. Reproducer: `label-kerning.typ`.

**Title:** Math: a label on a script base moves the subscript

---

**Description**

```typ
#let P = $P$.body
$ P_e $
$ #[#P<l>]_e $
```

The label moves the subscript of the second `P` to the right: the equation is 13.391 pt wide instead of 10.751 pt. The subscript loses the kerning that tucks it under `P`. A base without kerning, such as `x`, is not affected, and neither is a superscript.

**Operating system**

macOS

**Typst version**

- [x] I am using the latest version of Typst (0.15.1)
