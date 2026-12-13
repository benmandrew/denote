"""Compare png-drift.typ with png-drift-ref.typ: PDF content and PNG pixels.

Usage: python3 -I png-drift.py OUTDIR
"""
import os
import subprocess
import sys

here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(here, "..", "..", "tests", "tools"))
from compare import pdf_content_streams, png_pixels  # pyright: ignore[reportMissingImports]

out = sys.argv[1]
for name in ("png-drift-ref", "png-drift"):
    for ext in ("pdf", "png"):
        subprocess.run(["typst", "compile", "--ppi", "300", os.path.join(here, name + ".typ"),
                        os.path.join(out, name + "." + ext)], check=True)
same_pdf = pdf_content_streams(os.path.join(out, "png-drift-ref.pdf")) == \
    pdf_content_streams(os.path.join(out, "png-drift.pdf"))
wa, ha, ra = png_pixels(os.path.join(out, "png-drift-ref.png"))
wb, hb, rb = png_pixels(os.path.join(out, "png-drift.png"))
assert (wa, ha) == (wb, hb), "PNG sizes differ"
px = worst = 0
bpp = len(ra[0]) // wa
for x, y in zip(ra, rb):
    for i in range(0, len(x), bpp):
        d = max(abs(p - q) for p, q in zip(x[i:i + bpp], y[i:i + bpp]))
        if d:
            px += 1
            worst = max(worst, d)
print(f"png-drift: PDF content identical: {same_pdf}; PNG pixels differing: {px}, largest difference {worst}/255")
