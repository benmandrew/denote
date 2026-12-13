"""Calibrate the spacing checker against a real browser.

Usage: python3 -I calibrate.py ref.html denote.html out.html [--chrome PATH]

Writes out.html, a page that shows each hand-written equation above its denote
version and compares the position of the text of every token (mi, mo, mn,
mtext, ms), measured with a Range's getBoundingClientRect. Open it in Firefox and Chrome by hand; the verdict is at
the top. With --chrome, also runs headless Chrome and prints the verdict here.
A disagreement with check_spacing.py means the checker is missing a rule.

Firefox cannot print the DOM headlessly, but the page colours its background
green (all same) or red (any different), so a headless screenshot shows the verdict:
    firefox --headless --no-remote --profile <empty dir> --screenshot shot.png file://<out.html>
"""
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

TOLERANCE_PX = 0.01

SCRIPT = """
const tol = %s;
const res = [];
const pairs = document.querySelectorAll('.pair');
pairs.forEach((p, i) => {
  const [a, b] = p.querySelectorAll('math');
  // Measure the text of each token, not the element: Firefox includes an
  // operator's lspace and rspace in the <mo> box. Positions are relative to
  // the first glyph, because a block <math> may centre its content.
  const box = e => {
    const r = document.createRange();
    r.selectNodeContents(e);
    return r.getBoundingClientRect();
  };
  const pos = m => {
    const gs = [...m.querySelectorAll('mi,mo,mn,mtext,ms')];
    if (!gs.length) return [];
    const o = box(gs[0]);
    return gs.map(e => {
      const r = box(e);
      return [e.textContent, r.left - o.left, r.top - o.top, r.width, r.height];
    });
  };
  const pa = pos(a), pb = pos(b);
  let worst = 0, bad = pa.length !== pb.length;
  if (!bad) pa.forEach((g, j) => {
    for (let k = 1; k < 5; k++) worst = Math.max(worst, Math.abs(g[k] - pb[j][k]));
  });
  bad = bad || worst > tol;
  res.push({eq: i, ok: !bad, worst: worst, glyphs: pa.length});
  p.dataset.ok = !bad;
  p.querySelector('p').textContent += (bad ? ' DIFFERENT' : ' same') +
    ', largest shift ' + worst.toFixed(3) + ' px, ' + pa.length + '/' + pb.length + ' glyphs';
});
const ok = res.every(r => r.ok);
document.getElementById('verdict').textContent = (ok ? 'SAME' : 'DIFFERENT') + ' in ' + navigator.userAgent;
document.getElementById('result').textContent = JSON.stringify(res);
// Verdict as colour, for browsers that can only take a screenshot.
document.documentElement.style.background = ok ? 'rgb(0, 200, 0)' : 'rgb(200, 0, 0)';
"""


def maths(path):
    return re.findall(r"<math\b.*?</math>", Path(path).read_text(encoding="utf-8"), re.S)


def styles(path):
    return "".join(re.findall(r"<style\b.*?</style>", Path(path).read_text(encoding="utf-8"), re.S))


def build(ref, den, out):
    a, b = maths(ref), maths(den)
    if len(a) != len(b):
        sys.exit(f"different number of equations: {len(a)} and {len(b)}")
    body = "\n".join(f'<div class="pair"><p>eq {i}</p>{x}<br>{y}</div>' for i, (x, y) in enumerate(zip(a, b)))
    out.write_text(f"""<!DOCTYPE html>
<html><head><meta charset="utf-8"><title>denote calibration</title>{styles(ref)}
<style>.pair{{margin:1em 0}} .pair[data-ok=false]{{background:#fdd}}</style></head>
<body><h1 id="verdict">running</h1><pre id="result"></pre>
{body}
<script>{SCRIPT % TOLERANCE_PX}</script></body></html>
""", encoding="utf-8")


def run_chrome(chrome, page):
    with tempfile.TemporaryDirectory() as profile:
        dom = subprocess.run(
            [chrome, "--headless=new", "--disable-gpu", "--no-first-run",
             f"--user-data-dir={profile}", "--virtual-time-budget=5000",
             "--dump-dom", page.resolve().as_uri()],
            capture_output=True, text=True, timeout=120).stdout
    verdict = re.search(r'<h1 id="verdict">(.*?)</h1>', dom)
    result = re.search(r'<pre id="result">(.*?)</pre>', dom, re.S)
    if not verdict or not result:
        sys.exit("could not read the result from Chrome")
    print(verdict.group(1))
    for r in json.loads(result.group(1)):
        if not r["ok"]:
            print(f"eq {r['eq']}: glyphs move by up to {r['worst']:.3f}px")
    return verdict.group(1).startswith("SAME")


def main():
    args = sys.argv[1:]
    chrome = None
    if "--chrome" in args:
        i = args.index("--chrome")
        chrome = args[i + 1]
        del args[i:i + 2]
    ref, den, out = args
    out = Path(out)
    build(ref, den, out)
    print(f"wrote {out}")
    if chrome:
        sys.exit(0 if run_chrome(chrome, out) else 1)


if __name__ == "__main__":
    main()
