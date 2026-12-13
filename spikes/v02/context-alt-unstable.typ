// Two variants of `context-alt.typ` that do not converge in Typst 0.15.1.
// `--input mode=filter`: rules only for equations whose queried alt is none.
// Once a rule applies, the queried equation has alt text, so the rule goes
// away on the next layout pass. `--input mode=loc`: a show-set rule per
// equation location. Both warn "document did not converge" and leave the
// alt text none.
// Check: typst eval 'query(math.equation).map(it => it.alt)' --input mode=filter --root ../.. --in context-alt-unstable.typ
#import "/lib.typ": alt-of
#import "/tests/symbols.typ": *
#let mode = sys.inputs.at("mode", default: "filter")
#show: doc => context {
  let out = doc
  for eq in query(math.equation) {
    if mode == "filter" {
      if eq.alt != none { continue }
      let b = eq.body
      out = { show math.equation.where(body: b): set math.equation(alt: alt-of(b)); out }
    } else {
      let l = eq.location()
      out = { show l: set math.equation(alt: alt-of(eq.body)); out }
    }
  }
  out
}
#context [$ginv(a)$ and $gop(a, b)$]
