// Where should the brackets of a bracketed argument go: inside or outside the
// `arg` wrapper? Both equations are `(a ∘ b)⁻¹` with
// intent="inverse($x)" on the outer row and intent="composed-with($a,$b)" on
// the inner one. Compile with --features html and read each <math> with
// MathCAT (spikes/intent/speak.py).
#let row(attrs, body) = html.elem("mrow", attrs: attrs, body)
#let inner = row((intent: "composed-with($a,$b)"),
  $#row((arg: "a"), $a$) compose #row((arg: "b"), $b$)$)

// 0: brackets inside the arg wrapper.
$ #row((intent: "inverse($x)"), $#row((arg: "x"), $(#inner)$)^(-1)$) $

// 1: brackets outside the arg wrapper.
$ #row((intent: "inverse($x)"), $(#row((arg: "x"), inner))^(-1)$) $
