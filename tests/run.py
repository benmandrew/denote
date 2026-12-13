"""Test runner for denote.

Usage (from the repository root, in `nix develop`):
    python3 -I tests/run.py [--update] [--skip-missing] [filter]

Needs Typst 0.15.1 on PATH, Hypothesis for the property tests, and MATHCAT
(path to MathCAT's mathml2text) and MATHCAT_RULES (its Rules directory) for
the speech tests. `nix develop` provides all of them. Without them those
tests fail; --skip-missing skips them instead.
--update rewrites expected outputs (MathML, query results, PNGs, speech)
instead of comparing; review the diff before committing.
"""
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TESTS = ROOT / "tests"
sys.path.insert(0, str(TESTS / "tools"))
sys.path.insert(0, str(TESTS))
from compare import pdf_content_streams, png_difference  # noqa: E402  # pyright: ignore[reportMissingImports]

TYPST_VERSION = "0.15.1"
UPDATE = "--update" in sys.argv
SKIP_MISSING = "--skip-missing" in sys.argv
FUZZ_EXAMPLES = 20
FILTER = next((a for a in sys.argv[1:] if not a.startswith("--")), "")
TMP = Path(tempfile.mkdtemp(prefix="denote-tests-"))
results = {"pass": 0, "fail": 0, "skip": 0}


def missing(name, detail):
    """A tool the test needs is not installed: fail, or skip with --skip-missing."""
    report(name, None if SKIP_MISSING else False, detail + " (run in `nix develop`, or pass --skip-missing)")


def report(name, ok, detail=""):
    key = "pass" if ok is True else "skip" if ok is None else "fail"
    results[key] += 1
    if ok is not True:
        print(f"{key.upper():4}  {name}" + (f"\n      {detail}" if detail else ""))


def typst(*args, check=True):
    r = subprocess.run(["typst", *args, "--root", str(ROOT)], capture_output=True, text=True, cwd=ROOT)
    if check and r.returncode != 0:
        raise RuntimeError(r.stderr.strip())
    return r


def compile_to(src, out, *flags):
    typst("compile", *flags, str(src), str(out))
    return out


def html(src, out, *flags):
    return compile_to(src, out, "--features", "html", "--format", "html", *flags)


def maths(path):
    return re.findall(r"<math\b.*?</math>", Path(path).read_text(encoding="utf-8"), re.S)


def files(folder, pattern="*.typ"):
    return sorted(p for p in (TESTS / folder).glob(pattern) if FILTER in str(p.relative_to(ROOT)))


def expect_file(name, path, actual):
    if UPDATE or not path.exists():
        path.write_text(actual, encoding="utf-8")
        report(name, True)
        return
    expected = path.read_text(encoding="utf-8")
    report(name, expected == actual, f"differs from {path.relative_to(ROOT)}; rerun with --update to see the change")


# Paged export takes a different path in denote when the html feature is on,
# so layout and snapshot tests run both with and without it.
PAGED_FLAGS = [(), ("--features", "html")]


def flag_note(flags):
    return " (--features html)" if flags else ""


def layout(src, flags=()):
    """Hand-written and denote variants give identical PDF page content."""
    name = f"layout   {src.relative_to(ROOT)}{flag_note(flags)}"
    try:
        a = compile_to(src, TMP / "ref.pdf", "--input", "variant=ref", *flags)
        b = compile_to(src, TMP / "den.pdf", "--input", "variant=denote", *flags)
        same = pdf_content_streams(a) == pdf_content_streams(b)
        detail = ""
        if same:
            # Typst's PNG rasteriser can differ by one level of anti-aliasing
            # even when the PDF drawing is identical: report, do not fail.
            pa = compile_to(src, TMP / "ref.png", "--input", "variant=ref", "--ppi", "300", *flags)
            pb = compile_to(src, TMP / "den.png", "--input", "variant=denote", "--ppi", "300", *flags)
            d = png_difference(pa, pb)
            if d is None or d > 1:
                same, detail = False, f"PDF identical but PNG differs by {d}"
        report(name, same, detail or "PDF page content differs")
    except RuntimeError as e:
        report(name, False, str(e))


def html_case(src):
    """HTML spacing equivalence, and a snapshot of denote's MathML."""
    name = f"html     {src.relative_to(ROOT)}"
    try:
        a = html(src, TMP / "ref.html", "--input", "variant=ref")
        b = html(src, TMP / "den.html", "--input", "variant=denote")
    except RuntimeError as e:
        report(name, False, str(e))
        return
    r = subprocess.run([sys.executable, "-I", str(TESTS / "tools" / "check_spacing.py"), str(a), str(b)],
                       capture_output=True, text=True)
    report(name, r.returncode == 0, r.stdout.strip())
    expect_file(f"mathml   {src.relative_to(ROOT)}", src.with_suffix(".mathml"), "\n".join(maths(b)) + "\n")


def negative(src):
    """Known-bad wrappers: the spacing checker must report them."""
    name = f"negative {src.relative_to(ROOT)}"
    a = html(src, TMP / "ref.html", "--input", "variant=ref")
    b = html(src, TMP / "den.html", "--input", "variant=denote")
    r = subprocess.run([sys.executable, "-I", str(TESTS / "tools" / "check_spacing.py"), str(a), str(b)],
                       capture_output=True, text=True)
    report(name, r.returncode == 1, "checker did not report the difference")


def query(src):
    """`// query: EXPR` on the first line, result compared with NAME.json."""
    name = f"query    {src.relative_to(ROOT)}"
    m = re.match(r"// query: (.*)", src.read_text(encoding="utf-8"))
    if not m:
        report(name, False, "first line must be `// query: EXPR`")
        return
    r = typst("eval", m.group(1), "--in", str(src), check=False)
    if r.returncode != 0:
        report(name, False, r.stderr.strip())
        return
    actual = json.dumps(json.loads(r.stdout), indent=2, ensure_ascii=False) + "\n"
    expect_file(name, src.with_suffix(".json"), actual)


def error(src):
    """`// error: TEXT` on the first line: compiling must fail with TEXT."""
    name = f"error    {src.relative_to(ROOT)}"
    m = re.match(r"// error: (.*)", src.read_text(encoding="utf-8"))
    r = typst("compile", str(src), str(TMP / "e.pdf"), check=False)
    report(name, bool(m) and r.returncode != 0 and m.group(1) in r.stderr, r.stderr.strip()[:300])


def snapshot(src, flags=()):
    """Styled output compared pixel by pixel with NAME.png."""
    name = f"snapshot {src.relative_to(ROOT)}{flag_note(flags)}"
    out = compile_to(src, TMP / "snap.png", "--ppi", "200", *flags)
    ref = src.with_suffix(".png")
    if (UPDATE and not flags) or not ref.exists():
        ref.write_bytes(out.read_bytes())
        report(name, True)
        return
    d = png_difference(ref, out)
    report(name, d == 0, f"differs from {ref.relative_to(ROOT)} (largest channel difference {d})")


def ua1(src):
    name = f"pdf/ua-1 {src.relative_to(ROOT)}"
    r = typst("compile", "--pdf-standard", "ua-1", str(src), str(TMP / "ua.pdf"), check=False)
    report(name, r.returncode == 0, r.stderr.strip()[:300])


def speech(src):
    name = f"speech   {src.relative_to(ROOT)}"
    tool, rules = os.environ.get("MATHCAT"), os.environ.get("MATHCAT_RULES")
    if not tool or not rules:
        missing(name, "MATHCAT and MATHCAT_RULES are not set")
        return
    out = html(src, TMP / "speech.html")
    lines = []
    for m in maths(out):
        m = m.replace("<math", '<math xmlns="http://www.w3.org/1998/Math/MathML"', 1)
        r = subprocess.run([tool, "-r", rules, "--mathml", m], capture_output=True, text=True)
        lines.append((r.stdout.strip().splitlines() or [""])[-1])
    expect_file(name, src.with_suffix(".txt"), "\n".join(lines) + "\n")


def fuzz():
    """Property-based tests (tests/fuzz.py), with a fixed sequence of examples."""
    name = f"fuzz     tests/fuzz.py ({FUZZ_EXAMPLES} examples)"
    try:
        import fuzz as f  # pyright: ignore[reportMissingImports]
    except ImportError:
        missing(name, "Hypothesis is not installed")
        return
    if not (os.environ.get("MATHCAT") and os.environ.get("MATHCAT_RULES")):
        if not SKIP_MISSING:
            missing(name, "MATHCAT and MATHCAT_RULES are not set")
            return
        name += ", without MathCAT"
    try:
        f.run(FUZZ_EXAMPLES, derandomize=True, database=False)
        report(name, True)
    except Exception as e:  # Hypothesis raises the (shrunk) failure, or a group of them
        report(name, False, f"{type(e).__name__}: {str(e)[:2000]}\n      document: {(f.WORK / 'failure.typ').relative_to(ROOT)}")


def main():
    v = subprocess.run(["typst", "--version"], capture_output=True, text=True).stdout
    if TYPST_VERSION not in v:
        print(f"warning: tests are written for Typst {TYPST_VERSION}, found {v.strip()}")
    for f in files("cases"):
        for flags in PAGED_FLAGS:
            layout(f, flags)
        html_case(f)
    for f in files("paged"):
        layout(f)
    for f in files("negative"):
        negative(f)
    for f in files("query"):
        query(f)
    for f in files("errors"):
        error(f)
    for f in files("snapshots"):
        for flags in PAGED_FLAGS:
            snapshot(f, flags)
    for f in files("ua1") + [p for p in sorted((ROOT / "examples").glob("*.typ")) if FILTER in str(p.relative_to(ROOT))]:
        ua1(f)
    for f in files("speech"):
        speech(f)
    if FILTER in "tests/fuzz.py":
        fuzz()
    print(f"{results['pass']} passed, {results['fail']} failed, {results['skip']} skipped")
    sys.exit(1 if results["fail"] else 0)


if __name__ == "__main__":
    main()
