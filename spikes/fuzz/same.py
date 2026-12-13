"""Print whether two PDFs have the same pages.

Usage: python3 -I same.py A.pdf B.pdf
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tests" / "tools"))
from compare import pdf_pages  # noqa: E402  # pyright: ignore[reportMissingImports]

a, b = (pdf_pages(p) for p in sys.argv[1:3])
print(f"{Path(sys.argv[1]).stem} vs {Path(sys.argv[2]).stem}: {'same' if a == b else 'differs'}")
