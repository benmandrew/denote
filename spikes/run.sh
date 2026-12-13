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
echo "== fuzz: component as script base (expected: label, metadata and comp differ; comp-x and comp-sup same)"
for v in ref label metadata comp ref-x comp-x ref-sup comp-sup; do
  typst compile --root .. --input v=$v fuzz/script-base.typ "$out/script-base-$v.pdf"
done
python3 -I fuzz/compare.py "$out"
echo "== fuzz: nested scripts in HTML (expected: msubsup, msubsup, then msup around msub)"
typst compile --root .. --features html --format html fuzz/nested-scripts.typ "$out/ns.html" 2>/dev/null
grep -o '<math[^>]*><[a-z]*\( [^>]*\)\?><[a-z]*\( [^>]*\)\?>' "$out/ns.html"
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
