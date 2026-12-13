// Compile time of 1,000 different equations, by hand or through denote.
// Each equation has its own variable, so memoisation cannot reuse results.
// typst compile --root ../.. --input variant=ref|denote bench-varied.typ out.pdf
#import "/tests/symbols.typ": gop, ginv, gid
#let v = sys.inputs.at("variant", default: "denote")
#for i in range(1000) {
  let x = str(i)
  if v == "ref" [$ #x compose b^(-1) = e $] else [$ gop(#x, ginv(b)) = gid $]
}
