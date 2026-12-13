// Compile time of 1,000 equations, by hand or through denote.
// typst compile --root ../.. --input variant=ref|denote bench.typ out.pdf
#import "/tests/symbols.typ": gop, ginv, gid
#let v = sys.inputs.at("variant", default: "denote")
#for _ in range(1000) {
  if v == "ref" [$ a compose b^(-1) = e $] else [$ gop(a, ginv(b)) = gid $]
}
