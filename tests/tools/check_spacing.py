"""Check that denote's MathML lays out like the hand-written MathML, without a browser.

Usage: python3 -I check_spacing.py ref.html denote.html

Both files come from `typst compile --features html --format html` and hold the
same equations in the same order: hand-written in ref.html, denote in denote.html.
Exit status 0 means every equation is equivalent.

For each pair of <math> elements the checker:

1. Computes the effective spacing of every <mo> in the tree the browser sees,
   wrappers included: explicit lspace/rspace, else the MathML Core operator
   dictionary entry for the operator's form. The form is the explicit `form`
   attribute, else MathML Core's inference from the position of the outermost
   embellished operator among the in-flow, non-space-like children of its row.
2. Removes every element with a data-denote* attribute (keeping its children,
   which take on its inherited `style` properties), drops intent/arg/data-*
   attributes, flattens attribute-free <mrow>s, and
   compares the two sequences of glyphs and gaps. A scripted element that is
   an embellished operator, such as <munderover> with an <mo> base, takes the
   spacing of its core operator outside it, as a row lays it out (MathML Core
   "Layout of <mrow>"); the core operator adds none inside.
3. Checks that every stretchy <mo> sees the same row contents in both trees,
   so that no wrapper separates a bracket from the content it stretches to.
4. Checks that no wrapper sits where a child-position rule of the user-agent or
   Typst stylesheet would treat it differently from its child (see CSS_PARENTS).
5. Reports wrappers that are the base of a script (see SCRIPT_BASE below).

Sources: MathML Core (https://w3c.github.io/mathml-core/), sections "Operator,
fence, separator or accent" (form inference and dictionary) and "User Agent
Stylesheet"; Typst v0.15.1 crates/typst-html/src/mathml.rs (EQUATION_CSS_STYLES).
"""
import json
import sys
from html.parser import HTMLParser
from pathlib import Path

ROWLIKE = {"math", "mrow", "mstyle", "mpadded", "mphantom", "msqrt", "merror", "mtd", "menclose"}
SCRIPTED = {"msub", "msup", "msubsup", "munder", "mover", "munderover", "mmultiscripts", "mfrac", "mroot"}
SCRIPT_BASE_PARENTS = {"msub", "msup", "msubsup", "munder", "mover", "munderover"}

# Every child-position rule in the MathML Core user-agent stylesheet and in
# Typst's EQUATION_CSS_STYLES sets only inherited properties (math-depth,
# math-style, math-shift, font-feature-settings) or font-size, which is
# `math` on every element and so follows math-depth. A wrapper that takes the
# place of an element under such a rule passes the same values on to its
# child. The exceptions are the parents below: their child-position rules set
# display (semantics, maction), depend on siblings (mmultiscripts), or build
# table structure (mtable, mtr). No wrapper may be a direct child of them.
CSS_PARENTS = {"semantics", "maction", "mmultiscripts", "mprescripts", "mtable", "mtr"}

DICT = json.loads(Path(__file__).with_name("mathml-operators.json").read_text(encoding="utf-8"))
CATS = DICT["categories"]


class Node:
    def __init__(self, tag, attrs, parent=None):
        self.tag, self.attrs, self.parent, self.kids = tag, dict(attrs), parent, []
        self.space = None  # (lspace, rspace, stretchy) for <mo>

    def elems(self):
        return [k for k in self.kids if isinstance(k, Node)]

    def text(self):
        return "".join(k if isinstance(k, str) else k.text() for k in self.kids)

    def is_wrapper(self):
        return any(a.startswith("data-denote") for a in self.attrs)


class Parser(HTMLParser):
    VOID = {"mspace", "none", "mprescripts"}

    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.maths, self.cur = [], None

    def handle_starttag(self, tag, attrs):
        if tag == "math":
            self.cur = Node(tag, attrs)
            self.maths.append(self.cur)
            return
        if self.cur is None:
            return
        n = Node(tag, attrs, self.cur)
        self.cur.kids.append(n)
        if tag not in self.VOID:
            self.cur = n

    def handle_startendtag(self, tag, attrs):
        if self.cur is not None:
            self.cur.kids.append(Node(tag, attrs, self.cur))

    def handle_endtag(self, tag):
        if self.cur is not None and tag not in self.VOID:
            self.cur = self.cur.parent

    def handle_data(self, data):
        if self.cur is not None and data.strip():
            self.cur.kids.append(data)


def parse(path):
    p = Parser()
    p.feed(Path(path).read_text(encoding="utf-8"))
    return p.maths


# --- Operator dictionary (port of typst-assets src/mathml.rs) ---------------

def category(content, form):
    units = len(content.encode("utf-16-le")) // 2
    if units == 1:
        c = ord(content)
        if 0x0320 <= c <= 0x03FF:
            return "DEFAULT"
    elif units == 2:
        if len(content) == 1:  # surrogate pair
            return "I" if ord(content) in (0x1EEF0, 0x1EEF1) and form == "postfix" else "DEFAULT"
        first, second = content
        if second in "\u0338\u20d2":
            c = ord(first)
        elif content in DICT["two_ascii_chars"]:
            c = 0x0320 + DICT["two_ascii_chars"].index(content)
        else:
            return "DEFAULT"
    else:
        return "DEFAULT"
    if form == "infix" and c in (0x007C, 0x223C):
        return "FORCEDEFAULT"
    if form == "prefix" and (c in (0x2145, 0x2146, 0x2202) or 0x221A <= c <= 0x221C):
        return "L"
    if form == "infix" and c in (0x2C, 0x3A, 0x3B):
        return "M"
    if c <= 0x03FF:
        key = c
    elif 0x2000 <= c <= 0x2BFF:
        key = c - 0x1C00
    else:
        return "DEFAULT"
    key += {"infix": 0x0000, "prefix": 0x1000, "postfix": 0x2000}[form]
    for k, length, cat in DICT["table"]:
        if k <= key <= k + length:
            return cat
    return "DEFAULT"


def operator_info(content, form, explicit):
    cat = category(content, form)
    if not explicit and cat == "DEFAULT":
        for f in ("infix", "postfix", "prefix"):
            cat = category(content, f)
            if cat != "DEFAULT":
                break
    return CATS[cat]


# --- Form inference and effective spacing ------------------------------------

def space_like(n, text=True):
    if n.tag == "mspace" or (text and n.tag == "mtext"):
        return True
    return n.tag in ROWLIKE and all(space_like(k, text) for k in n.elems())


def embellished(n):
    if n.tag == "mo":
        return True
    ks = n.elems()
    if n.tag in SCRIPTED:
        return bool(ks) and embellished(ks[0])
    if n.tag in ROWLIKE - {"math", "mtd"}:
        core = [k for k in ks if not space_like(k)]
        return len(core) == 1 and embellished(core[0])
    return False


def inferred_form(mo):
    e = mo
    while e.parent is not None and e.parent.tag != "math" and embellished(e.parent):
        e = e.parent
    parent = e.parent
    if parent is None or parent.tag not in ROWLIKE:
        return "infix"
    # MathML Core counts <mtext> as space-like, but Chrome 158 and Firefox 153
    # infer prefix form for the <mo> in <mo>−</mo><mtext>t</mtext>
    # (tests/README.md, calibration), so form inference here skips only <mspace>.
    flow = [k for k in parent.elems() if not space_like(k, text=False)]
    if len(flow) < 2 or e not in flow:
        return "infix"
    if flow[0] is e:
        return "prefix"
    if flow[-1] is e:
        return "postfix"
    return "infix"


def em(value):
    value = value.strip()
    if value.endswith("em"):
        return float(value[:-2])
    if value in ("0", ""):
        return 0.0
    raise ValueError(f"unsupported length {value!r}")


def annotate(node):
    for k in node.elems():
        if k.tag == "mo":
            explicit = "form" in k.attrs
            form = k.attrs["form"] if explicit else inferred_form(k)
            info = operator_info(k.text(), form, explicit)
            l = em(k.attrs["lspace"]) if "lspace" in k.attrs else info["lspace"]
            r = em(k.attrs["rspace"]) if "rspace" in k.attrs else info["rspace"]
            stretchy = k.attrs.get("stretchy", "true" if info["stretchy"] else "false") == "true"
            k.space = (l, r, stretchy)
        annotate(k)


# --- Normalisation -------------------------------------------------------------

# Inherited CSS properties that Typst sets in a `style` attribute (MathML Core
# "math-shift", "math-style", "math-depth"; CSS Fonts font-feature-settings).
INHERITED = {"math-shift", "math-style", "math-depth", "font-feature-settings"}


def declarations(style):
    return dict((k.strip(), v.strip()) for k, v in
                (d.split(":", 1) for d in style.split(";") if ":" in d))


def unwrap(node, inherited=None):
    """Children of `node` with denote wrappers removed and semantic attributes dropped.

    A wrapper's `style` holds inherited properties only, which pass to its
    children as the browser would (Typst puts `math-shift: compact` on a
    wrapper under `overline`, and on each child of a hand-written row). A
    wrapper with any other declaration stays, so that the comparison reports it.
    """
    out = []
    for k in node.kids:
        if isinstance(k, str):
            out.append(k)
            continue
        style = declarations(k.attrs.get("style", ""))
        if k.is_wrapper() and set(style) <= INHERITED:
            out += unwrap(k, {**(inherited or {}), **style})
            continue
        attrs = {a: v for a, v in k.attrs.items() if a not in ("intent", "arg") and not a.startswith("data-")}
        if inherited:
            merged = {**inherited, **style}
            attrs["style"] = "; ".join(f"{d}: {v}" for d, v in sorted(merged.items()))
        elif "style" in attrs:
            attrs["style"] = "; ".join(f"{d}: {v}" for d, v in sorted(style.items()))
        m = Node(k.tag, attrs)
        m.space, m.kids = k.space, unwrap(k)
        if "style" in m.attrs and not has_superscript(m):
            # math-shift only sets how far superscripts are raised (MathML
            # Core, "The math-shift property"), so it has no effect here.
            rest = {d: v for d, v in declarations(m.attrs["style"]).items() if d != "math-shift"}
            if rest:
                m.attrs["style"] = "; ".join(f"{d}: {v}" for d, v in sorted(rest.items()))
            else:
                del m.attrs["style"]
        out.append(m)
    return out


def has_superscript(n):
    return isinstance(n, Node) and (n.tag in ("msup", "msubsup", "mmultiscripts")
                                    or any(has_superscript(k) for k in n.kids))


def core_operator(n):
    """The core <mo> of an embellished operator (MathML Core "Embellished operators")."""
    if n.tag == "mo":
        return n
    ks = n.elems()
    if n.tag in SCRIPTED:
        return core_operator(ks[0])
    return core_operator(next(k for k in ks if not space_like(k)))


def linearise(kids, quiet=()):
    """Glyphs and gaps of a row. `quiet` holds core operators whose spacing
    their embellished ancestor has already added outside itself."""
    out, gap = [], [0.0]

    def flush():
        if round(gap[0], 6):
            out.append(("gap", round(gap[0], 6)))
        gap[0] = 0.0

    def walk(ks):
        for k in ks:
            if isinstance(k, str):
                flush()
                out.append(k)
            elif k.tag == "mrow" and not k.attrs:
                walk(k.kids)
            elif k.tag == "mspace":
                gap[0] += em(k.attrs.get("width", "0em"))
            elif k.tag == "mo":
                l, r, _ = (0.0, 0.0, None) if k in quiet else k.space
                gap[0] += l
                flush()
                out.append(("mo", k.text()))
                gap[0] += r
            else:
                l = r = 0.0
                inner = quiet
                if k.tag in SCRIPTED and embellished(k):
                    core = core_operator(k)
                    if core not in quiet:
                        l, r, _ = core.space
                        inner = (*quiet, core)
                gap[0] += l
                flush()
                attrs = tuple(sorted((a, v) for a, v in k.attrs.items()
                                     if a not in ("form", "lspace", "rspace")))
                out.append((k.tag, attrs, tuple(linearise(k.kids, inner))))
                gap[0] += r
    walk(kids)
    flush()
    return out


# --- Structural checks ------------------------------------------------------

def mos(node):
    for k in node.elems():
        if k.tag == "mo":
            yield k
        yield from mos(k)


def stretch_row(mo):
    """Text of the row a stretchy operator stretches against."""
    e = mo
    while e.parent is not None and e.parent.tag != "math" and embellished(e.parent):
        e = e.parent
    row = e.parent
    return row.text() if row is not None else ""


def wrappers(node):
    for k in node.elems():
        if k.is_wrapper():
            yield k
        yield from wrappers(k)


def check(ref, den):
    problems = []
    annotate(ref)
    annotate(den)
    a, b = linearise(unwrap(ref)), linearise(unwrap(den))
    if a != b:
        problems.append(f"spacing differs\n    ref {a}\n    den {b}")
    ref_mos, den_mos = list(mos(ref)), list(mos(den))
    if len(ref_mos) == len(den_mos):
        for r, d in zip(ref_mos, den_mos):
            if (r.space[2] or d.space[2]) and stretch_row(r) != stretch_row(d):
                problems.append(f"stretchy {r.text()!r} sees {stretch_row(d)!r}, expected {stretch_row(r)!r}")
    for w in wrappers(den):
        if w.parent is not None and w.parent.tag in CSS_PARENTS:
            problems.append(f"wrapper is a direct child of <{w.parent.tag}>")
    return problems


def script_bases(den):
    return [w for w in wrappers(den)
            if w.parent is not None and w.parent.tag in SCRIPT_BASE_PARENTS
            and w.parent.elems() and w.parent.elems()[0] is w]


def compare(ref_path, den_path):
    """Compare two HTML files. Returns (ok, report lines)."""
    ref, den = parse(ref_path), parse(den_path)
    ok = len(ref) == len(den)
    lines = [] if ok else [f"different number of equations: {len(ref)} and {len(den)}"]
    for i, (r, d) in enumerate(zip(ref, den)):
        for p in check(r, d):
            ok = False
            lines.append(f"eq {i}: {p}")
        # A wrapped script base removes italic correction in MathML Core only
        # if the base was a single-glyph token; see tests/README.md, calibration.
        for w in script_bases(d):
            lines.append(f"eq {i}: note: wrapper as script base around {w.text()!r}")
    return ok, lines + ["EQUIVALENT" if ok else "DIFFERENT"]


def main():
    ok, lines = compare(sys.argv[1], sys.argv[2])
    print("\n".join(lines))
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
