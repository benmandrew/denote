// When the base of a script is an occurrence that has its own scripts, the
// occurrence's metadata stops Typst merging the scripts in PDF too. By hand,
// `a^(-1)_a` sets one msubsup-like attachment; denote sets (a^(-1))_a.
// Compile with --input v=ref|denote and compare the PDF pages.
#import "/tests/symbols.typ": *
#set page(width: auto, height: auto, margin: 2pt)
#let sub = symdef(namespace("t"), "sub", args: 2, tight: true,
  notation: (a, b) => $#(a)_(#(b))$, speech: (a, b) => a + " sub " + b)
#if sys.inputs.at("v", default: "ref") == "ref" [$ a^(-1)_a $] else [$ sub(ginv(a), a) $]
