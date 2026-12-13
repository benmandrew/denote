// A variant of `context-alt.typ` that does not converge in Typst 0.15.1:
// rules only for equations whose queried alt is none. Once a rule applies,
// the queried equation has alt text, so the rule goes away on the next layout
// pass. Typst warns "document did not converge" and leaves the alt text none.
// Rules keyed on a location are refused outright (`context-alt-loc.typ`).
// Check: typst eval 'query(math.equation).map(it => it.alt)' --root ../.. --in context-alt-unstable.typ
#import "/lib.typ": alt-of
#import "/tests/symbols.typ": *
#show: doc => context {
  let out = doc
  for eq in query(math.equation) {
    if eq.alt != none { continue }
    let b = eq.body
    out = { show math.equation.where(body: b): set math.equation(alt: alt-of(b)); out }
  }
  out
}
#context [$ginv(a)$ and $gop(a, b)$]
