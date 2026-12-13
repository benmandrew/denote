// Helpers shared by the rest of the package.

/// The body of a nested `$…$`, or the content unchanged. Inside maths a
/// nested equation is flattened and loses its label, so labels go on the body.
#let unwrap(c) = if type(c) == content and c.func() == math.equation { c.body } else { c }

#let _space = [ ].func()

/// The occurrence information of `c`, or `none` if `c` is not an occurrence.
#let occ-info(c) = {
  if type(c) != content { return none }
  let c = if c.func() == math.equation { c.body } else { c }
  if c.has("children") {
    // An occurrence is a sequence whose first child, after spaces, is its metadata.
    for x in c.children {
      if x.func() != _space { c = x; break }
    }
  }
  if c.func() == metadata and c.at("label", default: none) == <denote-occ> { return c.value }
  // An occurrence whose notation is one `attach` carries its metadata at the
  // start of a script.
  if c.func() == math.attach and c.at("label", default: none) == <denote-occ-scripted> {
    for k in ("t", "b", "tr", "br", "tl", "bl") {
      let s = c.at(k, default: none)
      if s != none and s.has("children") {
        let m = s.children.first()
        if m.func() == metadata and m.at("label", default: none) == <denote-occ> { return m.value }
      }
    }
  }
  none
}

/// Plain-text reading of content that is not an occurrence.
#let _plain(c, speak) = {
  let f = c.func()
  if f == metadata { return "" }
  if f == math.equation { return speak(c.body) }
  if f == math.attach {
    let parts = (speak(c.base),)
    let b = c.at("b", default: none)
    let t = c.at("t", default: none)
    if b != none { parts.push("sub " + speak(b)) }
    if t != none { parts.push("to the " + speak(t)) }
    return parts.join(" ")
  }
  if f == math.frac { return speak(c.num) + " over " + speak(c.denom) }
  if c.has("children") {
    // An occurrence in a row is flattened into two children: its metadata,
    // which gives its speech, then its body, which is skipped.
    let parts = ()
    let skip = false
    for x in c.children {
      if skip { skip = false; continue }
      let s = speak(x)
      if s != "" { parts.push(s) }
      skip = x.func() == metadata and x.at("label", default: none) == <denote-occ>
    }
    let s = parts.join(" ", default: "")
    // No space before punctuation or a closing bracket, and none after an
    // opening bracket: "-(a plus b)," instead of "- ( a plus b ) ,".
    return s
      .replace(regex("\s+([,.;:!?)\]}])"), m => m.captures.first())
      .replace(regex("([(\[{])\s+"), m => m.captures.first())
  }
  if c.has("text") and type(c.text) == str { return c.text }
  if c.has("body") { return speak(c.body) }
  if c.has("child") { return speak(c.child) }
  ""
}

/// Spoken form of `c`: the stored speech of an occurrence, else plain text.
#let speak(c) = {
  if c == none { return "" }
  if type(c) == str { return c }
  // A symbol such as `alpha` or `arrow.r` passed as an argument in maths is a
  // `symbol` value, not content: its text is the glyph.
  if type(c) == symbol { return str(c) }
  if type(c) != content { return repr(c) }
  let info = occ-info(c)
  if info != none { return info.speech }
  _plain(c, speak)
}

/// Turn an identity into a valid MathML intent concept name (an NCName).
#let concept-name(id) = {
  let s = lower(id).replace(regex("[^a-z0-9._-]"), "-")
  if s.len() == 0 or s.match(regex("^[a-z]")) == none { "x-" + s } else { s }
}

/// Positional argument names: a, b, …, z, then a27, a28, ….
#let arg-name(i) = if i < 26 { "abcdefghijklmnopqrstuvwxyz".at(i) } else { "a" + str(i + 1) }
