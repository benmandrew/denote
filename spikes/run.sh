#!/bin/sh
# Re-run the Phase 0 spikes. Needs Typst 0.15.1 and python3.
set -u
cd "$(dirname "$0")"
out=$(mktemp -d)
echo "== layout: MD5 of PNG output (same hash as hand-written = layout unchanged)"
for f in layout/*.typ; do
  case "$f" in layout/png-drift*) continue;; esac
  flags=""; [ "$f" = layout/html-elem-in-paged.typ ] && flags="--features html"
  if typst compile $flags "$f" "$out/x.png" 2>/dev/null; then
    printf '%s  %s\n' "$(md5 -q "$out/x.png" 2>/dev/null || md5sum "$out/x.png" | cut -d' ' -f1)" "$f"
  else printf 'compile error  %s\n' "$f"; fi
done
echo "== layout: PNG drift (expected: PDF identical, some pixels differ by 1/255)"
python3 -I layout/png-drift.py "$out"
echo "== html: spacing checker (expected: eq 0 passes, eq 1 and eq 2 differ)"
for f in spacing-ref spacing-denote; do typst compile --features html --format html "html/$f.typ" "$out/$f.html" 2>/dev/null; done
python3 -I html/check_spacing.py "$out/spacing-ref.html" "$out/spacing-denote.html"
echo "== stable: metadata query and PDF/UA-1 alt text"
typst eval 'query(<denote-occ>).map(it => it.value)' --in stable/query-metadata.typ
typst compile --pdf-standard ua-1 stable/alt-show-rule.typ "$out/a.pdf" 2>&1 | head -1
typst compile --pdf-standard ua-1 stable/alt-wrapper.typ "$out/b.pdf" && echo "alt-wrapper: PDF/UA-1 ok"
echo "== intent: bracket placement read by MathCAT (expected: only eq 0 says open paren)"
if [ -n "${MATHCAT:-}" ] && [ -n "${MATHCAT_RULES:-}" ]; then
  typst compile --features html --format html intent/bracket-placement.typ "$out/bp.html" 2>/dev/null
  python3 -I intent/speak.py "$out/bp.html"
else echo "skipped: set MATHCAT and MATHCAT_RULES (see tests/README.md)"; fi
echo "== intent: constant as last argument (expected: 0 and 3 fail; then 0-4 fail, 5-8 are read)"
if [ -n "${MATHCAT:-}" ] && [ -n "${MATHCAT_RULES:-}" ]; then
  typst compile --root .. --features html --format html intent/constant-argument.typ "$out/ca.html" 2>/dev/null
  python3 -I intent/speak.py "$out/ca.html"
  python3 -I intent/speak.py intent/constant-argument.mathml
else echo "skipped: set MATHCAT and MATHCAT_RULES (see tests/README.md)"; fi
echo "== intent: argument holding only another arg (expected: 0 and 2 fail, 1 and 3 are read; then 0-4 and 7 fail, 5 and 6 are read)"
if [ -n "${MATHCAT:-}" ] && [ -n "${MATHCAT_RULES:-}" ]; then
  typst compile --root .. --features html --format html intent/nested-arg.typ "$out/na.html" 2>/dev/null
  python3 -I intent/speak.py "$out/na.html"
  python3 -I intent/speak.py intent/nested-arg.mathml
else echo "skipped: set MATHCAT and MATHCAT_RULES (see tests/README.md)"; fi
echo "== fuzz: component as script base (expected: label, metadata and comp differ; comp-x and comp-sup same)"
for v in ref label metadata comp ref-x comp-x ref-sup comp-sup; do
  typst compile --root .. --input v=$v fuzz/script-base.typ "$out/script-base-$v.pdf"
done
python3 -I fuzz/compare.py "$out"
echo "== fuzz: nested scripts in HTML (expected: msubsup, msubsup, then msup around msub)"
typst compile --root .. --features html --format html fuzz/nested-scripts.typ "$out/ns.html" 2>/dev/null
grep -o '<math[^>]*><[a-z]*\( [^>]*\)\?><[a-z]*\( [^>]*\)\?>' "$out/ns.html"
echo "== fuzz: nested scripts in PDF (expected: same, then differs with --features html)"
for v in ref denote; do typst compile --root .. --input v=$v fuzz/nested-scripts-pdf.typ "$out/nsp-$v.pdf"; done
typst compile --root .. --features html --input v=denote fuzz/nested-scripts-pdf.typ "$out/nsp-denote-html.pdf"
python3 -I fuzz/same.py "$out/nsp-ref.pdf" "$out/nsp-denote.pdf"
python3 -I fuzz/same.py "$out/nsp-ref.pdf" "$out/nsp-denote-html.pdf"
echo "== fuzz: metadata of an attach occurrence (expected: outside, in-base, styled-attach and sub-in-base differ; the rest same)"
for v in ref outside in-base in-script styled labelled styled-attach sub-ref sub-in-base sub-in-script prime-ref prime; do
  typst compile --root .. --input v=$v fuzz/script-metadata.typ "$out/sm-$v.pdf"
done
for v in outside in-base in-script styled labelled styled-attach; do python3 -I fuzz/same.py "$out/sm-ref.pdf" "$out/sm-$v.pdf"; done
for v in sub-in-base sub-in-script; do python3 -I fuzz/same.py "$out/sm-sub-ref.pdf" "$out/sm-$v.pdf"; done
python3 -I fuzz/same.py "$out/sm-prime-ref.pdf" "$out/sm-prime.pdf"
echo "== fuzz: label on a script base, typst/typst#9168 (expected: plain 10.751, labelled 13.391; x the same)"
typst eval 'query(<out>).first().value' --in fuzz/label-kerning.typ --root ..
echo "== fuzz: comma in lr, the cause of text before ] (expected: literal and escaped comma 24.171; no space and symbol 21.615; display equal)"
typst eval 'query(<out>).first().value' --in fuzz/bracket-width.typ --root ..
echo "== fuzz: outer script into an empty slot (expected: sup-of-sub same, sub-of-sup same, sup-of-sup differs; sub-of-merged and sup-of-nested same)"
for v in merged sup-of-sub sub-of-sup sup-of-sup; do
  typst compile --root .. --input v=$v fuzz/script-merge.typ "$out/sm-$v.pdf"
done
for v in sup-of-sub sub-of-sup sup-of-sup; do python3 -I fuzz/same.py "$out/sm-merged.pdf" "$out/sm-$v.pdf"; done
for v in sub-of-merged sup-of-nested; do typst compile --root .. --input v=$v fuzz/script-merge.typ "$out/sm-$v.pdf"; done
python3 -I fuzz/same.py "$out/sm-sub-of-merged.pdf" "$out/sm-sup-of-nested.pdf"
echo "== fuzz: large operator as a component (expected: label, label-outside and comp differ, with msubsup in display; label-inside and comp-large same, with munderover)"
for v in ref label label-outside label-inside comp comp-large; do
  typst compile --root .. --input v=$v fuzz/limits.typ "$out/lim-$v.pdf"
  typst compile --root .. --features html --format html --input v=$v fuzz/limits.typ "$out/lim-$v.html" 2>/dev/null
done
for v in label label-outside label-inside comp comp-large; do
  echo "$(python3 -I fuzz/same.py "$out/lim-ref.pdf" "$out/lim-$v.pdf"), display: $(grep -o '<m\(underover\|subsup\)' "$out/lim-$v.html" | head -1)"
done
echo "== fuzz: large operator before a bracket in HTML (expected: same in PDF; ref has no mspace, denote has 0.1666em before the argument)"
for v in ref denote; do
  typst compile --root .. --input v=$v fuzz/large-before-fence.typ "$out/lf-$v.pdf"
  typst compile --root .. --features html --format html --input v=$v fuzz/large-before-fence.typ "$out/lf-$v.html" 2>/dev/null
done
python3 -I fuzz/same.py "$out/lf-ref.pdf" "$out/lf-denote.pdf"
for v in ref denote; do echo "$v: $(grep -o '<mspace width="0.1666[0-9]*em"/><m[a-z]* arg="c"' "$out/lf-$v.html" | head -1)"; done
echo "== fuzz: large operator as argument in HTML (expected: sin lspace 0.1667em, 0em, 0.1667em, 0em, 0em, 0em)"
typst compile --root .. --features html --format html fuzz/large-argument.typ "$out/la.html" 2>/dev/null
grep -o '<mo[^>]*>sin</mo>' "$out/la.html"
echo "== fuzz: large operator after a comma (expected: lspace 0em in both display forms; no lspace by hand in script style, 0em in denote)"
grep -o '<mo[^>]*>∑</mo>' "$out/la.html"
echo "== fuzz: cramped style lost on a single wrapper (expected: 3, 0, then 3 math-shift styles)"
typst compile --root .. --features html --format html fuzz/cramped-wrapper.typ "$out/cw.html" 2>/dev/null
grep -o '<math.*</math>' "$out/cw.html" | sed 's|</math>|</math>\n|g' | grep '<math' | while read -r m; do printf '%s\n' "$m" | grep -o 'math-shift' | wc -l | tr -d ' '; done
echo "== html: prefix operator before text in brackets (expected: inner <mo>−</mo> with no form, before mtext)"
typst compile --features html --format html html/prefix-form-text.typ "$out/pf.html" 2>/dev/null
grep -o '<mrow><mo>−</mo><mtext>t</mtext></mrow>' "$out/pf.html"
echo "== fuzz: text in a script (expected: spaced vs tight differs, spaced vs denote same; HTML mspace only in the first)"
for v in spaced tight denote; do
  typst compile --root .. --input v=$v fuzz/text-in-script.typ "$out/tis-$v.pdf"
  typst compile --root .. --features html --format html --input v=$v fuzz/text-in-script.typ "$out/tis-$v.html" 2>/dev/null
  echo "$v: $(grep -c '<mspace' "$out/tis-$v.html") mspace"
done
python3 -I fuzz/same.py "$out/tis-spaced.pdf" "$out/tis-tight.pdf"
python3 -I fuzz/same.py "$out/tis-spaced.pdf" "$out/tis-denote.pdf"
echo "== fuzz: text before ] in script style (expected: script differs; display, letter and bar same)"
for k in script display letter bar; do
  for n in literal symbol; do typst compile --input v=$k-$n fuzz/text-bracket.typ "$out/tb-$k-$n.pdf"; done
  python3 -I fuzz/same.py "$out/tb-$k-literal.pdf" "$out/tb-$k-symbol.pdf"
done
echo "== fuzz: precedence tables that print two terms alike (expected: same five times)"
for k in assoc unary tight fix glyph; do
  for n in 1 2; do typst compile --root .. --input v=$k-$n fuzz/incoherent-prec.typ "$out/ip-$k-$n.pdf"; done
  python3 -I fuzz/same.py "$out/ip-$k-1.pdf" "$out/ip-$k-2.pdf"
done
echo "== phase2: dictionary call (expected: error, then ok)"
typst compile phase2/dict-call.typ "$out/d.pdf" 2>&1 | head -1
typst compile phase2/dict-call-parens.typ "$out/e.pdf" && echo "dict-call-parens: ok"
echo "== v02: alt text inside context (expected: PDF/UA-1 ok, a non-converging variant with null alt, then an error for location selectors)"
typst compile --root .. --pdf-standard ua-1 v02/context-alt.typ "$out/ca.pdf" && echo "context-alt: PDF/UA-1 ok"
typst eval 'query(math.equation).map(it => it.alt)' --root .. --in v02/context-alt-unstable.typ 2>&1 | head -1
typst eval 'query(math.equation).map(it => it.alt)' --root .. --in v02/context-alt-loc.typ 2>&1 | head -1
echo "== phase2: html feature detection (expected: false, true, then an error that html export needs the html feature)"
typst eval '"html" in dictionary(std)'
typst eval --features html '"html" in dictionary(std)'
typst compile --features bundle --format bundle phase2/bundle-html.typ "$out/bundle" 2>&1 | head -1
