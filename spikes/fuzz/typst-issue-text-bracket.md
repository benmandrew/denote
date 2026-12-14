# Draft issue for typst/typst

Not filed. Template: `.github/ISSUE_TEMPLATE/1-bug.yml`. Reproducer: `bracket-width.typ`.

**Title:** Math: `]` and `sym.bracket.r` lay out differently after text in a script

---

**Description**

```typ
$ x_(lr([a, #"t"])) $
$ x_(lr(#sym.bracket.l a, #"t" #sym.bracket.r)) $
```

`sym.bracket.r` is the same character as `]`, but the two equations differ in width: 24.171 pt and 21.615 pt. They match in display style (21.171 pt both), without the comma, and with the letter `t` in place of the text `#"t"`.

**Operating system**

macOS

**Typst version**

- [x] I am using the latest version of Typst (0.15.1)
