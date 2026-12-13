// `pair(ref, den)` shows the hand-written `ref` with `--input variant=ref`,
// and the denote version `den` otherwise.
#let variant = sys.inputs.at("variant", default: "denote")
#let pair(ref, den) = if variant == "ref" { ref } else { den }
