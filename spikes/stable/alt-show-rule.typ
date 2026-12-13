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
#show math.equation: it => if it.alt != none { it } else {
  math.equation(block: it.block, alt: speak(it.body), it.body)
}
$ gop(a, ginv(b)) $
#context query(math.equation).map(e => e.alt)
