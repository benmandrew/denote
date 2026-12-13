// Equations inside `context` blocks get alt text. Typst 0.15.1.
// `context` content is opaque to a rewrite, but `query` finds the equations
// inside a block once it is laid out. Each block the rewrite meets is
// wrapped so that a show-set rule per equation body sets the alt text of the
// equations between the block's start and an end marker. A show-set rule
// passes PDF/UA-1; a show rule that rebuilds the equation does not
// (`spikes/phase1/alt-rewrite.typ`).
//
// Check: typst compile --root ../.. --pdf-standard ua-1 context-alt.typ out.pdf
// and:   typst eval 'query(math.equation).map(it => it.alt)' --root ../.. --in context-alt.typ
#import "/lib.typ": *
#import "/tests/symbols.typ": *
#let wrap-context(c) = [#context {
  let start = here()
  let end = query(selector(<ctx-end>).after(start)).first().location()
  let bodies = query(selector(math.equation).after(start).before(end)).map(eq => eq.body).dedup()
  let out = c
  for b in bodies { out = { show math.equation.where(body: b): set math.equation(alt: alt-of(b)); out } }
  out
}#metadata(none)<ctx-end>]
#let rewrite(c) = {
  if type(c) != content { return c }
  let name = repr(c.func())
  if name == "context" { return wrap-context(c) }
  if name == "sequence" { return c.children.map(rewrite).join() }
  if name == "styled" { return c.func()(rewrite(c.child), c.styles) }
  c
}
#show: rewrite
#set document(title: [context alt])
#set text(lang: "en")
Outside #deq($gop(a, b)$).
#context [Inside context $ginv(a)$ and $ gop(a, ginv(b)) = gid $ #context $vx$]
#context { let x = here().page(); $nadd(a, #x)$ }
Explicit #context math.equation(alt: "kept", $gop(a, b)$).
#context [$gop(a, b)$]
