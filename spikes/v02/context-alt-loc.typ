// Show-set rules keyed on equation location, added inside the wrapper, would
// give each equation a rule that compares one location. Typst 0.15.1 refuses
// them: "this selector cannot be used with show" (typst-library
// src/foundations/selector.rs:525, though `Selector::matches` handles a
// location at line 148).
// Check: typst eval 'query(math.equation).map(it => it.alt)' --root ../.. --in context-alt-loc.typ
#import "/tests/symbols.typ": *
#import "/src/util.typ": speak
#let wrap(c) = [#context {
  let start = here()
  let end = query(selector(<ctx-end>).after(start)).first().location()
  let out = c
  for eq in query(selector(math.equation).after(start).before(end)) {
    out = { show eq.location(): set math.equation(alt: speak(eq.body)); out }
  }
  out
}#metadata(none)<ctx-end>]
#wrap(context [Inside $ginv(a)$ and $ gop(a, ginv(b)) = gid $ and $ginv(a)$])
