// Plain Typst. In HTML, Typst ignores overline but marks its content with
// style="math-shift: compact", which lowers superscripts. When the content
// is a single html.elem, the style is lost; with any other content it is
// kept, on the wrapper among the rest. A denote argument is such a wrapper, so x^2 under overline(#a) sits
// higher than by hand. Compile with --features html --format html.
#let w(body) = html.elem("mrow", attrs: (data-w: ""), body)
$ overline(a + x^2) $
$ overline(#w($a + x^2$)) $
$ overline(#w($a$) + x^2) $
