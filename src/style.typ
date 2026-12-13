// Opt-in highlighting and linking by symbol identity.
#import "core.typ": identity

/// Document show rule that colours the components of each symbol:
/// `#show: highlight((gop, red), (ginv, blue))`.
/// Symbols may be given as symbols or as identity strings.
#let highlight(..pairs) = doc => {
  pairs.pos().fold(doc, (acc, pair) => {
    let (sym, fill) = pair
    show label("denote:" + identity(sym)): set text(fill: fill)
    acc
  })
}

/// Place the declaration of a symbol in the document: the target of links
/// from its occurrences. Only the first declaration of a symbol is linked to.
#let declare(sym, body) = {
  let id = identity(sym)
  [#metadata((denote-decl: id))#label("denote-decl:" + id)#body]
}

/// Document show rule that links each component of the given symbols to the
/// symbol's declaration: `#show: links(gop, ginv)`. An occurrence of a symbol
/// with no declaration in the document is left unlinked. Links are made in
/// PDF export only.
#let links(..syms) = doc => {
  syms.pos().fold(doc, (acc, sym) => {
    let id = identity(sym)
    show label("denote:" + id): it => context {
      if target() == "html" { return it }
      let decls = query(label("denote-decl:" + id))
      if decls.len() == 0 { it } else { link(decls.first().location(), it) }
    }
    acc
  })
}
