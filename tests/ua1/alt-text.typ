// The document-level rewrite gives every equation alt text.
#import "/tests/symbols.typ": *
#set document(title: [alt-text rewrite])
#show: alt-text
#set text(lang: "en")
= Heading $gop(a, b)$
Inline $ginv(a)$, and display:
$ gop(a, ginv(b)) = gid $ <eq>
#set math.equation(numbering: "(1)")
- List $nadd(a, b)$
#figure($fcomp(f, g)$, caption: [Caption $vx$.])
#context [In context $gop(a, ginv(b))$ and #context $nadd(a, #here().page())$.]
#table(columns: 2, $fcomp(f, g)$, [cell])
#grid(columns: 2, $ginv(a)$, [cell])
