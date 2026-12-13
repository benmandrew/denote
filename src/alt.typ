// Equation alt text generated from occurrence speech.
#import "util.typ": speak

/// The alt text `denote` generates for an equation body.
#let alt-of(body) = speak(body)

// Rebuild an equation with generated alt text, keeping its fields and label.
#let _with-alt(eq) = {
  let fs = eq.fields()
  let body = fs.remove("body")
  let lbl = fs.remove("label", default: none)
  let new = math.equation(..fs, alt: speak(body), body)
  if lbl == none { new } else { [#new#lbl] }
}

/// An equation with generated alt text. Pass a `$…$` equation; its block
/// setting, numbering and label are kept. Alt text the equation already has
/// is kept as it is.
#let deq(eq) = {
  if type(eq) == content and eq.func() == math.equation {
    if eq.at("alt", default: none) != none { eq } else { _with-alt(eq) }
  } else {
    math.equation(block: false, alt: speak(eq), eq)
  }
}

/// Rewrite evaluated content so that every equation without alt text gets
/// generated alt text. Equations inside `context` blocks cannot be reached.
#let rewrite(c) = {
  if type(c) != content { return c }
  let f = c.func()
  if f == math.equation {
    return if c.at("alt", default: none) == none { _with-alt(c) } else { c }
  }
  let name = repr(f)
  if name == "sequence" { return c.children.map(rewrite).join() }
  if name == "styled" { return f(rewrite(c.child), c.styles) }
  if c.has("body") and type(c.body) == content {
    // Rewrite every content field: `body` is positional, the rest are named.
    let fs = c.fields()
    let body = fs.remove("body")
    let lbl = fs.remove("label", default: none)
    for (k, v) in fs {
      if type(v) == content { fs.insert(k, rewrite(v)) }
    }
    let new = f(..fs, rewrite(body))
    return if lbl == none { new } else { [#new#lbl] }
  }
  if c.has("children") and name in ("list", "enum", "terms") {
    let fs = c.fields()
    let ch = fs.remove("children")
    let lbl = fs.remove("label", default: none)
    let new = f(..fs, ..ch.map(rewrite))
    return if lbl == none { new } else { [#new#lbl] }
  }
  c
}

/// Document show rule: `#show: alt-text`. Gives every equation generated alt
/// text, so that the document can pass PDF/UA-1. Put it after your template's
/// show rules. Equations inside `context` are missed; wrap those in `deq`.
#let alt-text(doc) = rewrite(doc)
