// A zero-size metadata item in a maths row. The PDF page content is
// byte-identical to png-drift-ref.typ, but the 300 ppi PNG differs by 1/255
// in some pixels (Typst 0.15.1). Compare with spikes/layout/png-drift.py.
#set page(width: auto, height: auto, margin: 2pt)
#for _ in range(9) [$ #metadata(none) a compose b^(-1) $]
