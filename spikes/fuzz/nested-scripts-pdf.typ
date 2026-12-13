// When the base of a script is an occurrence that has its own scripts, Typst
// merges the scripts only if the occurrence is itself an `attach`. By hand,
// `a^(-1)_a` sets one attachment. Until 2026-12-13 denote set (a^(-1))_a,
// because the occurrence's metadata stopped the merge; now the metadata goes
// in a script, and the pages match. With --features html the occurrence is a
// `context` element, which still stops the merge.
// Compile with --input v=ref|denote and compare the PDF pages.
#import "/tests/symbols.typ": *
#set page(width: auto, height: auto, margin: 2pt)
#let sub = symdef(namespace("t"), "sub", args: 2, tight: true,
  notation: (a, b) => $#(a)_(#(b))$, speech: (a, b) => a + " sub " + b)
#if sys.inputs.at("v", default: "ref") == "ref" [$ a^(-1)_a $] else [$ sub(ginv(a), a) $]
