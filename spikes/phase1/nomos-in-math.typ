// Does a nomos reference work inside maths? Compare with nomos-ref.typ.
// nomos 0.1.0 wraps every reference in `box` (nomos.typ:88).
#import "@preview/nomos:0.1.0": *
#set page(width: auto, height: auto, margin: 2pt)
#add-ncl-silent($m$, "Mass")
$ F = #ncl($m$) a $
#print-nomenclature()
