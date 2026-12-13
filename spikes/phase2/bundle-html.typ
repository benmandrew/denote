// Bundle export cannot hold an HTML document without the html feature, so
// target() is never "html" unless `html` is defined.
// typst compile --features bundle --format bundle bundle-html.typ out
// Expected (0.15.1): error, html export is only available when the `html` feature is enabled.
#document("a.html")[#context target()]
