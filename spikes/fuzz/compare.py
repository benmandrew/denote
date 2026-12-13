"""Compare the PDF page of each script-base.typ case with the hand-written one.

Usage: python3 -I compare.py DIR   (DIR holds script-base-NAME.pdf)
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tests" / "tools"))
from compare import pdf_pages  # noqa: E402  # pyright: ignore[reportMissingImports]

d = Path(sys.argv[1])
for ref, cases in [("ref", ["label", "metadata", "comp"]), ("ref-x", ["comp-x"]), ("ref-sup", ["comp-sup"])]:
    want = pdf_pages(d / f"script-base-{ref}.pdf")
    for c in cases:
        got = pdf_pages(d / f"script-base-{c}.pdf")
        print(f"{c}: {'same' if got == want else 'differs'} ({want[0][0].decode()} vs {got[0][0].decode()})")
