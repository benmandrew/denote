// Where an occurrence whose notation is one `attach` can keep its metadata.
// Compile with --input v=NAME and compare the PDF pages with the reference
// named in run.sh. Typst merges nested scripts only when the base is itself
// an `attach` (crates/typst-library/src/math/ir/resolve.rs:514).
#set page(width: auto, height: auto, margin: 2pt)
#let P = $P$.body
#let inv = $-1$.body
#let e = $e$.body
// A styled wrapper, as `denote` gives a field whose components it resolves.
#let st(x) = { show <never>: it => it; x }
#let m = [#metadata(none)<m>]
#let cases = (
  // P^(-1)_a: the inner attach as the base of an outer subscript.
  ref: $ P^(-1)_a $,
  outside: $ #[#m#math.attach(P, t: inv)]_a $, // differs: the base is a sequence
  in-base: $ #math.attach([#m#P], t: inv)_a $, // differs: italic correction of P lost
  in-script: $ #math.attach(P, t: [#m#inv])_a $, // same
  styled: $ #math.attach(st(P), t: [#m#st(inv)])_a $, // same
  labelled: $ #[#math.attach(st(P), t: [#m#st(inv)])<occ>]_a $, // same
  styled-attach: $ #st(math.attach(P, t: inv))_a $, // differs: the base is styled
  // P_e alone.
  sub-ref: $ P_e $,
  sub-in-base: $ #math.attach([#m#P], b: e) $, // differs
  sub-in-script: $ #math.attach(st(P), b: [#m#st(e)]) $, // same
  // Primes stay primes only when the field is not wrapped.
  prime-ref: $ P' $,
  prime: $ #[#math.attach(st(P), tr: math.primes(1))<occ>] $, // same
)
#cases.at(sys.inputs.at("v", default: "ref"))
