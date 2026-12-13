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

// A `context` block is opaque to the rewrite. Wrap it so that its equations
// get alt text from show-set rules. `query` finds the equations between the
// wrapper and an end marker once the block is laid out. A show-set rule
// passes PDF/UA-1, and a show rule that rebuilds the equation does not
// (`spikes/phase1/alt-rewrite.typ`). The rules depend only on equation
// bodies, so the layout converges (`spikes/v02/context-alt.typ`).
//
// Every element in the block checks every rule, and show rules cannot select
// by location in Typst 0.15.1 (`spikes/v02/context-alt-loc.typ`), so the cost
// grows with the number of rules times the size of the block. Equations with
// the same alt text share one rule, so the rule count is the number of
// distinct alt texts.
#let _wrap-context(c) = [#context {
  let start = here()
  let ends = query(selector(<denote-alt-end>).after(start))
  if ends.len() == 0 { return c }
  let eqs = query(selector(math.equation).after(start).before(ends.first().location()))
  if eqs.len() == 0 { return c }
  // Group the bodies by alt text. A dictionary keyed by string is cheap;
  // `array.dedup` compares every pair of bodies.
  let groups = (:)
  for eq in eqs {
    let a = speak(eq.body)
    if a not in groups { groups.insert(a, ()) }
    groups.at(a).push(eq.body)
  }
  // The largest group needs no matching: a plain set rule gives its alt text
  // to every equation in the block, and the show-set rules of the other
  // groups override it. Explicit alt text overrides both.
  let groups = groups.pairs().sorted(key: ((a, bodies)) => -bodies.len())
  let out = { set math.equation(alt: groups.first().first()); c }
  for (a, bodies) in groups.slice(1) {
    let sels = bodies.dedup().map(b => math.equation.where(body: b))
    let sel = if sels.len() == 1 { sels.first() } else { selector.or(..sels) }
    out = { show sel: set math.equation(alt: a); out }
  }
  out
}#metadata(none)<denote-alt-end>]

// Elements rebuilt from their `children`. Table and grid cells have a `body`,
// so the rewrite reaches their equations without show rules.
#let _with-children = (list, enum, terms, table, grid, table.header, table.footer, grid.header, grid.footer)

/// Rewrite evaluated content so that every equation without alt text gets
/// generated alt text, including equations inside `context` blocks, tables
/// and grids.
#let rewrite(c) = {
  if type(c) != content { return c }
  let f = c.func()
  if f == math.equation {
    return if c.at("alt", default: none) == none { _with-alt(c) } else { c }
  }
  let name = repr(f)
  if name == "context" { return _wrap-context(c) }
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
  if c.has("children") and f in _with-children {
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
/// show rules. Equations that a show rule creates, such as one in a template's
/// heading rule, are missed; wrap those in `deq`.
#let alt-text(doc) = rewrite(doc)
