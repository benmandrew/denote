#set document(title: [t])
#set page(width: auto, height: auto, margin: 2pt)
// Each occurrence carries a speech function in metadata; arguments are kept as content.
#let occ(speak, args, body) = [#metadata((denote: true, speak: speak, args: args))#body]
#let speak(c) = {
  if type(c) == str { return c }
  if c.func() == metadata and type(c.value) == dictionary and c.value.at("denote", default: false) {
    return (c.value.speak)(..c.value.args.map(speak))
  }
  if c.has("children") {
    // An occurrence is a sequence whose first child is its metadata.
    let ch = c.children
    if ch.len() > 0 and ch.first().func() == metadata { return speak(ch.first()) }
    return ch.map(speak).filter(s => s != "").join(" ")
  }
  if c.has("text") { return c.text }
  if c.has("body") { return speak(c.body) }
  ""
}
#let gop(x, y) = occ((a, b) => a + " composed with " + b, (x, y), $#x compose #y$)
#let ginv(x) = occ(a => "the inverse of " + a, (x,), $#x^(-1)$)
// Alt text without a per-equation wrapper: rewrite the evaluated document
// before any equation is shown. `context` blocks are opaque and are skipped.
#let with-alt(eq) = {
  let fs = eq.fields()
  let body = fs.remove("body")
  let lbl = fs.remove("label", default: none)
  let new = math.equation(..fs, alt: speak(body), body)
  if lbl == none { new } else { [#new#lbl] }
}
#let rewrite(c) = {
  if type(c) != content { return c }
  let f = c.func()
  if f == math.equation { return if c.at("alt", default: none) == none { with-alt(c) } else { c } }
  let name = repr(f)
  if name == "sequence" { return c.children.map(rewrite).join() }
  if name == "styled" { return f(rewrite(c.child), c.styles) }
  if c.has("body") and type(c.body) == content {
    // Rewrite every content field; `body` is positional, the rest are named.
    let fs = c.fields()
    let body = fs.remove("body")
    let lbl = fs.remove("label", default: none)
    for (k, v) in fs { if type(v) == content { fs.insert(k, rewrite(v)) } }
    let new = f(..fs, rewrite(body))
    return if lbl == none { new } else { [#new#lbl] }
  }
  if c.has("children") and name in ("list", "enum", "terms") {
    let fs = c.fields()
    let ch = fs.remove("children")
    return f(..fs, ..ch.map(rewrite))
  }
  c
}
#show: rewrite
#set math.equation(numbering: "(1)")
Text $gop(a, b)$ and
$ gop(a, ginv(b)) $ <eq:main>
See @eq:main. *bold $ginv(a)$*
#set text(size: 12pt)
After a set rule: $gop(b, a)$
- item $ginv(b)$
+ enum $ginv(a)$
= Heading $gop(a, a)$
#figure($ginv(ginv(a))$, caption: [cap $a$])
#context [Inside context: no maths]
