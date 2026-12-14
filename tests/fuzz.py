"""Property-based tests of denote, driven by Hypothesis.

Usage (from the repository root, in `nix develop`):
    python3 -I tests/fuzz.py [--examples N] [--seed S] [--jobs J]

Each example declares a few random symbols, builds random terms over them,
and writes one Typst document holding every term twice: as `denote` calls,
and as the notation a person would write by hand, bracketed by a Python model
of the bracketing rule. Symbols get a random precedence table. Most
examples draw one that a careful author could write (see `precedences`), so
with precedence and associativity the output must still be unambiguous. The
rest draw any table (see `incoherent`), which `denote` rejects when a term
nests two symbols whose precedences print two terms alike (`clash`). The
checks:

1. layout     The hand-written and denote PDFs have identical page content,
              with and without `--features html`.
2. metadata   `query(<denote-occ>)` gives each occurrence's identity, argument
              structure and speech as the model predicts.
3. alt text   `#show: alt-text` and `deq` give the model's speech as alt text.
4. html       The spacing checker finds every pair equivalent, and the
              `intent`/`arg` tree of each equation matches the term.
5. mathcat    MathCAT reads every equation without an error (only when
              MATHCAT and MATHCAT_RULES are set).
6. ambiguity  Two terms with different notation never give the same PDF page,
              and two different terms never give the same alt text, unless
              the check is turned off (`check-prec: false`) and one of the
              two terms holds a nesting that `clash` flags with it on.
7. check      With the check on, the document fails to compile, naming the
              first clash, exactly when a term holds a nesting that `clash`
              flags; else checks 1-6 run. `clash` never flags a coherent
              table.

Each example also holds tree rotations of its terms, which keep the symbols
but move the brackets, to give the ambiguity check pairs worth comparing.

The failing document is written to tests/.tmp/fuzz/pPID/failure.typ, where
PID is the process id; the path is printed. Compile it with
`--input variant=ref|denote|alt|deq`.
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from html.parser import HTMLParser
from pathlib import Path

from hypothesis import HealthCheck, Phase, given, settings, strategies as st

ROOT = Path(__file__).resolve().parent.parent
TESTS = ROOT / "tests"
# Each process has its own work folder, so that several runs, and the test
# suite, can go at once.
WORK = TESTS / ".tmp" / "fuzz" / f"p{os.getpid()}"
sys.path.insert(0, str(TESTS / "tools"))
from compare import pdf_pages  # noqa: E402  # pyright: ignore[reportMissingImports]
import check_spacing  # noqa: E402  # pyright: ignore[reportMissingImports]

# --- Model -----------------------------------------------------------------


@dataclass(frozen=True)
class Shape:
    """A notation. `notation` is the denote form, with `comp` marking the
    symbol's glyphs; `ref` is the hand-written form. Both use {0}, {1}, … for
    the arguments, with the same spacing: in maths a space before text such as
    `"t"` is kept."""
    key: str
    arity: int
    notation: str
    ref: str
    tight: bool = False
    bracket: tuple = ()


def infix(glyph, cls):
    return Shape(f"infix {glyph}", 2, f'{{0}} #comp($ {glyph} $, class: "{cls}") {{1}}',
                 f"{{0}} {glyph} {{1}}", bracket=(True, True))


SHAPES = (
    [Shape(f"atom {g}", 0, g, g) for g in ("e", "0", "emptyset", "pi", "bb(N)", "infinity")]
    + [
        Shape("prefix -", 1, "#comp($-$){0}", "-{0}", bracket=(True,)),
        Shape("prefix not", 1, "#comp($not$) {0}", "not {0}", bracket=(True,)),
        Shape("postfix ^-1", 1, "{0}^#comp($-1$)", "{0}^(-1)", tight=True, bracket=(True,)),
        Shape("postfix ^T", 1, "{0}^#comp($T$)", "{0}^T", tight=True, bracket=(True,)),
        Shape("postfix !", 1, "{0}#comp($!$)", "{0}!", tight=True, bracket=(True,)),
        Shape("call sin", 1, "#comp($sin$, class: \"large\") ({0})", "sin ({0})", tight=True, bracket=(False,)),
        Shape("abs", 1, "lr(#comp($|$) {0} #comp($|$))", "lr(| {0} |)", tight=True, bracket=(False,)),
        Shape("floor", 1, "lr(#comp($⌊$) {0} #comp($⌋$))", "lr(⌊ {0} ⌋)", tight=True, bracket=(False,)),
        Shape("sqrt", 1, "sqrt({0})", "sqrt({0})", tight=True, bracket=(False,)),
        Shape("overline", 1, "overline({0})", "overline({0})", tight=True, bracket=(False,)),
        Shape("index P", 1, "#comp($P$)_({0})", "P_({0})", tight=True, bracket=(False,)),
    ]
    + [infix(g, "binary") for g in ("compose", "+", "times", "-", "dot", "union", "plus.o")]
    + [infix(g, "relation") for g in ("<=", "=", "in", "subset.eq", "arrow.r", "approx")]
    + [
        Shape("frac", 2, "frac({0}, {1})", "frac({0}, {1})", tight=True, bracket=(False, False)),
        Shape("binom", 2, "binom({0}, {1})", "binom({0}, {1})", tight=True, bracket=(False, False)),
        Shape("call gcd", 2, "#comp($gcd$, class: \"large\") ({0}, {1})", "gcd ({0}, {1})", tight=True, bracket=(False, False)),
        Shape("interval", 2, "lr(#comp($[$) {0}, {1} #comp($]$))", "lr([ {0}, {1} ])", tight=True,
              bracket=(False, False)),
        Shape("subscript", 2, "{0}_({1})", "{0}_({1})", tight=True, bracket=(True, False)),
        Shape("sum", 3, "#comp($sum$, class: \"large\")_({0})^({1}) {2}", "sum_({0})^({1}) {2}", bracket=(False, False, True)),
        Shape("maps", 3, '{0} #comp($:$, class: "relation") {1} #comp($->$, class: "relation") {2}',
              "{0} : {1} -> {2}", bracket=(True, True, True)),
    ]
)

# Leaves: Typst source in maths, and the speech `denote` gives it.
LEAVES = [("a", "a"), ("b", "b"), ("x", "x"), ("1", "1"), ("alpha", "α"),
          ("x_1", "x sub 1"), ("x^2", "x to the 2"), ("#3", "3"), ('#"t"', "t")]

ARG_NAMES = "abc"


@dataclass(frozen=True)
class Symbol:
    index: int
    shape: Shape
    kind: str        # "constant" or "variable"
    namespaced: bool
    intent: str      # "auto", "name", "func" or "none"
    speech: str      # "default" or "custom"
    prec: int | None = None
    assoc: str | None = None  # "left", "right" or None
    check: bool = True        # `check-prec`

    @property
    def name(self):
        return f"s{self.index}"

    @property
    def id(self):
        return f"fz?{self.name}" if self.namespaced else self.name

    @property
    def arity(self):
        return self.shape.arity

    @property
    def tight(self):
        return self.shape.tight

    def declare(self):
        """The Typst declaration."""
        n = self.arity
        params = ", ".join(ARG_NAMES[:n])
        body = self.shape.notation.format(*(f"#({p})" for p in ARG_NAMES[:n]))
        notation = f"$ {body} $" if n == 0 else f"({params}) => $ {body} $"
        opts = [f"args: {n}", f"notation: {notation}"]
        if n:
            opts += [f"tight: {str(self.tight).lower()}",
                     "bracket: (" + "".join(f"{str(b).lower()}, " for b in self.shape.bracket) + ")"]
        if self.prec is not None:
            opts.append(f"prec: {self.prec}")
        if self.assoc is not None:
            opts.append(f'assoc: "{self.assoc}"')
        if not self.check:
            opts.append("check-prec: false")
        if self.speech == "custom":
            opts.append(f'speech: "w{self.index}"' if n == 0 else
                        f'speech: (..s) => "w{self.index} " + s.pos().join(" then ")')
        opts.append({"auto": "intent: auto", "none": "intent: none", "name": f'intent: "nm{self.index}"',
                     "func": f'intent: (..r) => "fn{self.index}(" + r.pos().join(",") + ")"'}[self.intent])
        if self.kind == "constant":
            ns = "fz" if self.namespaced else "none"
            return f'#let {self.name} = symdef({ns}, "{self.name}", {", ".join(opts)})'
        ns = ", ns: fz" if self.namespaced else ""
        return f'#let {self.name} = vardef("{self.name}"{ns}, {", ".join(opts)})'

    def intent_value(self):
        """The intent attribute the occurrence must carry, or None."""
        refs = [f"${p}" for p in ARG_NAMES[:self.arity]]
        if self.intent == "none":
            return None
        if self.intent == "func":
            return f"fn{self.index}(" + ",".join(refs) + ")"
        name = concept_name(self.id) if self.intent == "auto" else f"nm{self.index}"
        return name if self.arity == 0 else name + "(" + ",".join(refs) + ")"

    def speak(self, args):
        if self.speech == "custom":
            return f"w{self.index}" if self.arity == 0 else f"w{self.index} " + " then ".join(args)
        return self.name if self.arity == 0 else self.name + " of " + " and ".join(args)


def concept_name(ident):
    """Python copy of `concept-name` in src/util.typ."""
    s = re.sub(r"[^a-z0-9._-]", "-", ident.lower())
    return s if re.match(r"[a-z]", s) else "x-" + s


# A term is ("leaf", source, speech) or ("occ", symbol, (child, …)).

# The argument a script shape sets as its base (or None), and the script
# slots it fills, in the order of `_script-keys` in src/core.typ.
SCRIPT_SLOTS = {"postfix ^-1": (0, ("t",)), "postfix ^T": (0, ("t",)),
                "subscript": (0, ("b",)), "index P": (None, ("b",))}
SCRIPT_KEYS = ("t", "b", "tr", "br", "tl", "bl")


def scripts(t):
    """The script slots a term fills at its top level: the `scripts` entry of
    its metadata. An unbracketed base merges its slots with the notation's."""
    if t[0] == "leaf":
        return tuple(k for k, c in (("t", "^"), ("b", "_")) if c in t[1])
    base, own = SCRIPT_SLOTS.get(t[1].shape.key, (None, ()))
    if base is None or brackets(t[1], base, t[2][base]):
        return own
    below = scripts(t[2][base])
    return tuple(k for k in SCRIPT_KEYS if k in own or k in below)


def script_clash(own, inner):
    """Python copy of `_script-clash` in src/core.typ."""
    return bool(inner) and not (all(k in ("b", "br") for k in inner) and all(k in ("t", "tr") for k in own))


def brackets(sym, i, child):
    """Python copy of the bracket rule in `_make` and `_needs-brackets` in
    src/core.typ, for a position that `bracket` does not exclude."""
    if not sym.shape.bracket[i] or child[0] != "occ":
        return False
    base, own = SCRIPT_SLOTS.get(sym.shape.key, (None, ()))
    if base == i and script_clash(own, scripts(child)):
        return True
    inner = child[1]
    if inner.arity == 0 or inner.tight:
        return False
    p, q = sym.prec, inner.prec
    if p is None or q is None:
        return True
    if q != p:
        return q < p
    return not ((sym.assoc == "left" and i == 0) or (sym.assoc == "right" and i == sym.arity - 1))


def clash(sym, i, child, honour=True):
    """Python copy of `_prec-clash` in src/core.typ: the kind of precedence
    table that the nesting of `child` at position i of `sym` shows to print
    two terms alike, or None. With `honour` false, `check-prec: false` is
    ignored."""
    if not sym.shape.bracket[i] or child[0] != "occ" or brackets(sym, i, child):
        return None
    inner = child[1]
    if inner.arity == 0 or inner.tight or (honour and not (sym.check and inner.check)):
        return None
    if sym.tight:
        return "tight"
    if inner.prec != sym.prec or inner.assoc is None:
        return None
    if (sym.arity == 1) != (inner.arity == 1):
        return "unary"
    if sym.arity > 1 and inner.assoc != sym.assoc:
        return "assoc"
    return None


def clashes(t, honour=True):
    """The clashes in a term, in the order Typst evaluates them: arguments
    first, then the positions of the symbol in order."""
    if t[0] == "leaf":
        return []
    out = [c for k in t[2] for c in clashes(k, honour)]
    for i, k in enumerate(t[2]):
        kind = clash(t[1], i, k, honour)
        if kind:
            out.append((t[1], k[1], kind))
    return out


def ref_source(t):
    if t[0] == "leaf":
        return t[1]
    sym, kids = t[1], t[2]
    parts = []
    for i, k in enumerate(kids):
        s = ref_source(k)
        if brackets(sym, i, k):
            s = f"({s})"
        elif re.search(r"\{%d\}[_^!]" % i, sym.shape.ref) and not re.fullmatch(r'[A-Za-z0-9#"]+', s):
            # A script base. By hand, `a^(-1)^(-1)` means `a^((-1)^(-1))`,
            # and `x_1!` means `x_(1!)`; an argument's own scripts need
            # grouping, as denote's `#a` gives.
            s = f"#($ {s} $)"
        parts.append(s)
    return sym.shape.ref.format(*parts)


def denote_source(t):
    if t[0] == "leaf":
        return t[1]
    sym, kids = t[1], t[2]
    return sym.name if sym.arity == 0 else f"{sym.name}(" + ", ".join(map(denote_source, kids)) + ")"


def speech(t):
    if t[0] == "leaf":
        return t[2]
    sym, kids = t[1], t[2]
    return sym.speak([f"({speech(k)})" if brackets(sym, i, k) else speech(k) for i, k in enumerate(kids)])


def structure(t):
    """The `args` entry the metadata gives for a term used as an argument."""
    if t[0] == "leaf":
        return {"text": t[2]}
    return {"symbol": t[1].id, "args": [structure(k) for k in t[2]]}


def occurrences(t):
    """Expected `<denote-occ>` metadata values, in document (pre-)order."""
    if t[0] == "leaf":
        return []
    sym, kids = t[1], t[2]
    info = {"symbol": sym.id, "namespace": "fz" if sym.namespaced else None, "name": sym.name,
            "kind": sym.kind, "arity": sym.arity, "tight": sym.tight, "prec": sym.prec,
            "assoc": sym.assoc, "check-prec": sym.check, "scripts": list(scripts(t)),
            "args": [structure(k) for k in kids], "speech": speech(t)}
    return [info] + [o for k in kids for o in occurrences(k)]


def notation_key(t):
    """What a reader sees: two terms with the same key may render alike."""
    if t[0] == "leaf":
        # The leaf `x_1` looks like the subscript shape applied to x and 1.
        return ("subscript", ("x", "1")) if t[1] == "x_1" else t[1]
    return (t[1].shape.key, tuple(notation_key(k) for k in t[2]))


def identity_key(t):
    if t[0] == "leaf":
        return t[1]
    return (t[1].id, tuple(identity_key(k) for k in t[2]))


def rotations(t):
    """Terms made by pulling one argument occurrence above its parent."""
    out = []
    if t[0] != "occ":
        return out
    sym, kids = t[1], t[2]
    for i, c in enumerate(kids):
        if c[0] == "occ" and c[1].arity > 0:
            for j, g in enumerate(c[2]):
                lowered = ("occ", sym, kids[:i] + (g,) + kids[i + 1:])
                out.append(("occ", c[1], c[2][:j] + (lowered,) + c[2][j + 1:]))
        out += [("occ", sym, kids[:i] + (r,) + kids[i + 1:]) for r in rotations(c)]
    return out


# --- Strategies ------------------------------------------------------------


# Precedence levels for symbols whose arguments can need brackets, and one
# above them all for tight symbols.
LEVELS = (10, 20, 30, 40, 50, 60)
TOP = 100
OPEN = ("infix", "prefix", "sum", "maps")


def category(shape):
    if shape.arity == 0:
        return "atom"
    if shape.tight:
        # A tight symbol is never bracketed, so its precedence decides only
        # whether its own open positions (a script base, a postfix operand) are.
        return "tight-open" if any(shape.bracket) else "delimited"
    return shape.key.split()[0]


@st.composite
def precedences(draw, shapes):
    """A precedence table a careful author could write, which `denote` must
    print unambiguously:

    - each level holds one category of notation (infix, prefix, sum or maps),
      and its symbols share one associativity;
    - symbols with the same notation share a precedence;
    - a tight symbol with an open position binds tighter than any other.

    Tables that break these rules are ambiguous by design: `s0(s1(a, b), c)`
    and `s1(a, s0(b, c))` print alike when s0 and s1 share a level with
    "left" and "right"."""
    rows = {lv: (draw(st.sampled_from(OPEN)), draw(st.sampled_from([None, "left", "right"]))) for lv in LEVELS}
    table = {}
    for shape in dict.fromkeys(shapes):
        c = category(shape)
        own = [lv for lv in LEVELS if rows[lv][0] == c]
        if c in OPEN:
            # None one time in four, and as the value to shrink to.
            prec = draw(st.sampled_from(own)) if own and draw(st.integers(0, 3)) else None
            assoc = rows[prec][1] if prec else None
        else:
            prec = draw(st.sampled_from([None, TOP] if c == "tight-open" else [None, *LEVELS, TOP]))
            assoc = draw(st.sampled_from([None, "left", "right"])) if prec and shape.arity else None
        table[shape] = (prec, assoc)
    return table


@st.composite
def incoherent(draw, shapes):
    """Any precedence table, with few levels so that symbols often share one.
    Symbols with the same notation still share a precedence: two `+` at
    different levels print `a + b + c` for two terms, which no check on
    precedences alone can see."""
    table = {}
    for shape in dict.fromkeys(shapes):
        prec = draw(st.sampled_from([60, 30, 60, TOP, None]))
        assoc = draw(st.sampled_from(["left", "right", None])) if prec and shape.arity else None
        table[shape] = (prec, assoc)
    return table


# How an example draws its precedence table and the check: a coherent table
# with the check on; any table with the check on for most symbols; any
# table with the check off for every symbol.
MODES = ("coherent", "checked", "unchecked")


# Shapes whose arguments can need brackets. Any table draws them more
# often, the prefix ones most, so that clashes are common.
OPEN_SHAPES = [s for s in SHAPES if category(s) in (*OPEN, "tight-open")]
OPEN_SHAPES += [s for s in OPEN_SHAPES if s.key.startswith("prefix")] * 3


@st.composite
def symbols(draw, mode="coherent"):
    if mode == "coherent":
        shapes = draw(st.lists(st.sampled_from(SHAPES), min_size=1, max_size=5))
    else:
        # Fewer symbols, so that the terms nest each pair more often.
        shapes = draw(st.lists(st.sampled_from(SHAPES) | st.sampled_from(OPEN_SHAPES), min_size=2, max_size=3))
    if all(s.arity == 0 for s in shapes):
        shapes.append(draw(st.sampled_from([s for s in SHAPES if s.arity > 0])))
    table = draw(precedences(shapes) if mode == "coherent" else incoherent(shapes))
    out = []
    for i, shape in enumerate(shapes):
        kind = draw(st.sampled_from(["constant", "variable"]))
        intents = ["auto", "name", "none"] + (["func"] if shape.arity else [])
        check = mode == "coherent" or (mode == "checked" and draw(st.integers(0, 3)) > 0)
        out.append(Symbol(i, shape, kind, draw(st.booleans()), draw(st.sampled_from(intents)),
                          draw(st.sampled_from(["default", "custom"])), *table[shape], check))
    return out


# Typst functions that take only content: `sqrt(#3)` is an error by hand too.
CONTENT_ONLY = {"sqrt", "overline", "frac", "binom"}


def valid(sym, kids):
    return not (sym.shape.key in CONTENT_ONLY and any(k[0] == "leaf" and k[1].startswith("#") for k in kids))


def all_valid(t):
    return t[0] == "leaf" or (valid(t[1], t[2]) and all(all_valid(k) for k in t[2]))


def terms(syms, depth):
    leaf = st.sampled_from(LEAVES).map(lambda lv: ("leaf", *lv))
    atoms = [s for s in syms if s.arity == 0]
    if atoms:
        leaf = leaf | st.sampled_from(atoms).map(lambda s: ("occ", s, ()))
    if depth == 0:
        return leaf
    sub = terms(syms, depth - 1)
    ops = [s for s in syms if s.arity > 0]
    node = st.sampled_from(ops).flatmap(
        lambda s: st.tuples(*[sub] * s.arity).filter(lambda kids: valid(s, kids)).map(lambda kids: ("occ", s, kids)))
    return st.one_of(node, leaf) if depth < 3 else node


@st.composite
def batches(draw):
    mode = draw(st.sampled_from(MODES))
    syms = draw(symbols(mode))
    base = draw(st.lists(terms(syms, 3), min_size=1, max_size=4))
    seen, batch = set(), []
    for t in base + [r for t in base for r in rotations(t) if all_valid(r)]:
        if identity_key(t) not in seen and len(batch) < 12:
            seen.add(identity_key(t))
            batch.append(t)
    return mode, syms, batch


# --- Running Typst ---------------------------------------------------------


def document(syms, batch):
    lines = ['#import "/lib.typ": *',
             "#set page(width: auto, height: auto, margin: 2pt)",
             '#let variant = sys.inputs.at("variant", default: "denote")',
             '#let fz = namespace("fz")']
    lines += [s.declare() for s in syms]
    lines.append('#show: it => if variant == "alt" { alt-text(it) } else { it }')
    # Equations listed in `skip` become empty pages, so that a known layout bug
    # in one equation cannot change the font subset, and so the bytes, of others.
    lines.append('#let skip = sys.inputs.at("skip", default: "").split(",")')

    def block(eq):
        return "\n#pagebreak()\n".join(f'#if "{i}" not in skip [{eq(t)}]' for i, t in enumerate(batch))
    lines.append("#if variant == \"ref\" [\n" + block(lambda t: f"$ {ref_source(t)} $")
                 + '\n] else if variant == "deq" [\n' + block(lambda t: f"#deq($ {denote_source(t)} $)")
                 + "\n] else [\n" + block(lambda t: f"$ {denote_source(t)} $") + "\n]")
    return "\n".join(lines) + "\n"


# Independent Typst and MathCAT runs go in parallel; most of their time is
# process start-up and compilation, not Python.
POOL = ThreadPoolExecutor(max_workers=os.cpu_count() or 4)
EXECUTIONS = [0]


def typst(*args):
    # Both variants use only Typst's embedded fonts; scanning system fonts
    # costs about 57 ms a run.
    r = subprocess.run(["typst", *args, "--root", str(ROOT), "--ignore-system-fonts"],
                       capture_output=True, text=True, cwd=ROOT)
    assert r.returncode == 0, "typst " + " ".join(args) + " failed:\n" + r.stderr.strip()
    return r.stdout


def compile_pdf(src, variant, *flags, skip=(), tag=""):
    out = WORK / f"{variant}{'-html' if flags else ''}{tag}.pdf"
    typst("compile", *flags, "--input", f"variant={variant}", "--input", "skip=" + ",".join(map(str, skip)),
          str(src), str(out))
    return pdf_pages(out)


def compile_html(src, variant):
    out = WORK / f"{variant}.html"
    typst("compile", "--features", "html", "--format", "html", "--input", f"variant={variant}", str(src), str(out))
    return out


def evaluate(src, expr, variant):
    return json.loads(typst("eval", expr, "--in", str(src), "--input", f"variant={variant}"))


# --- Known bugs ------------------------------------------------------------
# Each predicate says whether an equation shows a bug recorded in findings.md,
# so that the checks fail only on new ones. Remove a predicate once its bug is fixed.

SCRIPT_SHAPES = {"postfix ^-1", "postfix ^T", "index P", "subscript"}


def walk(t):
    yield t
    if t[0] == "occ":
        for k in t[2]:
            yield from walk(k)


def component_subscript_base(t):
    """A component is the base of a subscript, so the subscript loses the
    glyph's italic correction in PDF (spikes/fuzz/script-base.typ)."""
    return any(n[0] == "occ" and re.search(r"#comp\(\$[^$]*\$\)_", n[1].shape.notation) for n in walk(t))


def occurrence_subscript_base(t):
    """An occurrence is the base of a subscript. Its metadata hides the base
    glyph's maths kerning, as for a component (spikes/fuzz/script-base.typ).
    An occurrence with its own scripts keeps its metadata in a script, and
    is left to `occurrence_script_base`."""
    return any(n[0] == "occ" and re.search(r"\{%d\}_" % i, n[1].shape.ref) and k[0] == "occ"
               and k[1].shape.key not in SCRIPT_SHAPES for n in walk(t) for i, k in enumerate(n[2]))


def occurrence_script_base(t):
    """An occurrence with its own scripts is the base of another script. By
    hand Typst merges the scripts. With `--features html` the occurrence's
    `context` stops the merge in PDF (spikes/fuzz/nested-scripts-pdf.typ)."""
    return any(n[0] == "occ" and re.search(r"\{%d\}[_^]" % i, n[1].shape.ref) and k[0] == "occ"
               and has_scripts(k) for n in walk(t) for i, k in enumerate(n[2]))


def starts_large(t):
    """The first atom of a term is a large operator such as sin or sum."""
    if t[0] == "leaf":
        return False
    sym, kids = t[1], t[2]
    if re.match(r"#comp\(\$(sin|gcd|sum)\$", sym.shape.notation):
        return True
    return sym.shape.notation.startswith("{0}") and not brackets(sym, 0, kids[0]) and starts_large(kids[0])


def starts_fence(t):
    """A term starts with an opening bracket: its own, or one that denote
    adds around it as an argument (checked by the caller)."""
    if t[0] == "leaf":
        return False
    sym, kids = t[1], t[2]
    if sym.shape.notation.startswith(("lr(", "binom(")):
        # In MathML, `binom` is an `<mo>(</mo>` before the `mfrac`.
        return True
    return sym.shape.notation.startswith("{0}") and (brackets(sym, 0, kids[0]) or starts_fence(kids[0]))


def large_before_fence(t):
    """The summand of a sum starts with an opening bracket. By hand Typst
    gives the sum `rspace="0em"` before an opening fence; the argument
    wrapper hides the bracket, and Typst writes a 1/6 em gap instead. PDF is
    the same (findings.md, "Wrappers hide neighbours")."""
    return any(n[0] == "occ" and n[1].shape.key == "sum"
               and (brackets(n[1], 2, n[2][2]) or starts_fence(n[2][2])) for n in walk(t))


def large_after_prefix(t):
    """A prefix operator's argument starts with a large operator. Typst gives
    `-sin` a 1/6 em gap as the lspace of sin, which the HTML argument wrapper
    hides (spikes/fuzz/large-argument.typ)."""
    return any(n[0] == "occ" and n[1].shape.key.startswith("prefix") and starts_large(n[2][0])
               and not brackets(n[1], 0, n[2][0]) for n in walk(t))


def starts_text(t):
    """The first atom of a term is text."""
    if t[0] == "leaf":
        return t[1] == '#"t"'
    sym, kids = t[1], t[2]
    return sym.shape.notation.startswith("{0}") and not brackets(sym, 0, kids[0]) and starts_text(kids[0])


def prefix_text(t):
    """A prefix operator's argument starts with text. By hand, Typst writes no
    `form` on the minus in `(-"t")`, and MathML Core makes the row an infix
    embellished operator, as Firefox 153 draws it; denote's wrapper changes
    the row (spikes/html/prefix-form-text.typ, a Typst bug). When the text is
    inside a further occurrence, as in `not #"t"!`, the space before the text
    is next to the argument wrapper, so the 0.2222 em gap is lost
    (spikes/fuzz/text-in-script.typ)."""
    return any(n[0] == "occ" and n[1].shape.key.startswith("prefix") and starts_text(n[2][0])
               and not brackets(n[1], 0, n[2][0]) for n in walk(t))


def script_positions(sym, i, script):
    """Whether argument i of sym is in script style, given its parent's style.
    Fraction parts reach script style when fractions nest."""
    return script or bool(re.search(r"[_^]\(\{%d\}\)" % i, sym.shape.notation)) \
        or sym.shape.key in ("frac", "binom")


def large_after_component(t, script=False):
    """In script style, an argument that follows a component or a comma
    starts with a large operator. Typst gives `x_(a compose sin(a))` a 1/6 em
    gap as the lspace of sin, and leaves the lspace of the sum in
    `x_(gcd (a, sum_(i)^(n) x))` to the browser, which gives 1/6 em; inside
    the HTML argument wrapper the operator comes first and gets
    `lspace="0em"`. Display style has no gap (spikes/fuzz/large-argument.typ)."""
    if t[0] == "leaf":
        return False
    sym, kids = t[1], t[2]
    for i, k in enumerate(kids):
        if script and re.search(r"(#comp\([^)]*\)|,)\s*\{%d\}" % i, sym.shape.notation) \
                and starts_large(k) and not brackets(sym, i, k):
            return True
        if large_after_component(k, script_positions(sym, i, script)):
            return True
    return False


def text_before_bracket(t, script=False):
    """In script style, text is directly before a `]` component. Typst lays
    out text before a literal `]` wider than before the same glyph in content,
    so the component moves it, in PDF (spikes/fuzz/text-bracket.typ)."""
    if t[0] == "leaf":
        return False
    sym, kids = t[1], t[2]
    for i, k in enumerate(kids):
        if script and k[1] == '#"t"' and re.search(r"\{%d\} #comp\(\$\]\$\)" % i, sym.shape.notation):
            return True
        if text_before_bracket(k, script_positions(sym, i, script)):
            return True
    return False


def text_in_script(t, script=False):
    """Text is next to a space inside a script or a fraction. In script style Typst keeps the
    space as a 0.2222 em gap in HTML, but the argument wrapper means the space
    is no longer next to text, so `denote` loses the gap; PDF is the same
    (spikes/fuzz/text-in-script.typ)."""
    if t[0] == "leaf":
        return False
    sym, kids = t[1], t[2]
    for i, k in enumerate(kids):
        in_script = script_positions(sym, i, script)
        if in_script and k[1] == '#"t"' and re.search(r" \{%d\}|\{%d\} " % (i, i), sym.shape.notation):
            return True
        if text_in_script(k, in_script):
            return True
    return False


def cramped_wrapper(t):
    """An argument with a superscript is the content of overline. Typst marks
    that content `math-shift: compact` in HTML, but not when it is a single
    wrapper, so the superscript sits higher (spikes/fuzz/cramped-wrapper.typ)."""
    return any(n[0] == "occ" and n[1].shape.key == "overline" and superscripted(n[2][0]) for n in walk(t))


def superscripted(t):
    return any((n[0] == "leaf" and "^" in n[1]) or (n[0] == "occ" and "^" in n[1].shape.ref) for n in walk(t))


def has_scripts(t):
    return ("_" in t[1] or "^" in t[1]) if t[0] == "leaf" else t[1].shape.key in SCRIPT_SHAPES


def nested_scripts(t):
    """An argument with scripts is the base of another script, so HTML gives
    nested elements where Typst would merge them (spikes/fuzz/nested-scripts.typ)."""
    for n in walk(t):
        if n[0] == "occ":
            for i, k in enumerate(n[2]):
                if re.search(r"\{%d\}[_^]" % i, n[1].shape.ref) and has_scripts(k):
                    return True
    return False


# --- MathML ----------------------------------------------------------------


class Node:
    def __init__(self, tag, attrs):
        self.tag, self.attrs, self.kids = tag, dict(attrs), []


class Tree(HTMLParser):
    VOID = {"mspace", "mprescripts", "none", "meta", "link", "br", "hr", "img", "input"}

    def __init__(self, text):
        super().__init__()
        self.maths, self.stack = [], []
        self.feed(text)

    def handle_starttag(self, tag, attrs):
        n = Node(tag, attrs)
        if self.stack:
            self.stack[-1].kids.append(n)
        elif tag == "math":
            self.maths.append(n)
        if tag not in self.VOID and (self.stack or tag == "math"):
            self.stack.append(n)

    def handle_startendtag(self, tag, attrs):
        if self.stack:
            self.stack[-1].kids.append(Node(tag, attrs))

    def handle_endtag(self, tag):
        if self.stack and self.stack[-1].tag == tag:
            self.stack.pop()


def find_args(node, name):
    """MathML 4 argument search: descendants with arg=name, not descending
    into elements that carry intent or arg."""
    found = []
    for k in node.kids:
        if k.attrs.get("arg") == name:
            found.append(k)
        elif "intent" not in k.attrs and "arg" not in k.attrs:
            found += find_args(k, name)
    return found


def first_occurrence(node):
    """The outermost occurrence element inside node, or None."""
    for k in node.kids:
        if "data-denote-symbol" in k.attrs:
            return k
        if "data-denote-arg" not in k.attrs:
            r = first_occurrence(k)
            if r is not None:
                return r
    return None


def check_intent(node, t, where):
    """The occurrence element `node` encodes term `t`."""
    sym, kids = t[1], t[2]
    a = node.attrs
    assert a.get("data-denote-symbol") == sym.id, f"{where}: symbol {a.get('data-denote-symbol')} != {sym.id}"
    assert a.get("data-denote-kind") == sym.kind, f"{where}: kind {a.get('data-denote-kind')}"
    assert a.get("intent") == sym.intent_value(), f"{where}: intent {a.get('intent')!r} != {sym.intent_value()!r}"
    for i, k in enumerate(kids):
        name = ARG_NAMES[i]
        found = find_args(node, name)
        assert len(found) == 1, f"{where}: ${name} resolves to {len(found)} elements"
        inner = first_occurrence(found[0])
        if k[0] == "occ":
            assert inner is not None, f"{where}: argument {name} holds no occurrence"
            check_intent(inner, k, f"{where}/{name}")
        else:
            assert inner is None, f"{where}: leaf argument {name} holds an occurrence"


def mathcat_crashes(t):
    """MathCAT 0.7.8 (and `main` at a9a81c0) fails on two shapes, for intents
    read by its generic rule, as every concept name the fuzzer makes is:

    - the last argument is a constant: an occurrence with a zero-argument
      intent (spikes/intent/constant-argument.typ, mathcat-issue.md);
    - an argument holds only another element with `arg`. An overline without
      an intent gives this, because Typst 0.15.1 drops overline from MathML
      (spikes/intent/nested-arg.typ)."""
    if t[0] == "leaf":
        return False
    sym, kids = t[1], t[2]
    if sym.intent_value() and kids:
        last = kids[-1]
        if last[0] == "occ" and last[1].arity == 0 and last[1].intent_value():
            return True
        if any(k[0] == "occ" and k[1].shape.key == "overline" and not k[1].intent_value() for k in kids):
            return True
    return any(mathcat_crashes(k) for k in kids)


def mathcat(maths, batch):
    tool, rules = os.environ.get("MATHCAT"), os.environ.get("MATHCAT_RULES")
    if not tool or not rules:
        return
    def read(m):
        m = m.replace("<math", '<math xmlns="http://www.w3.org/1998/Math/MathML"', 1)
        return m, subprocess.run([tool, "-r", rules, "--mathml", m], capture_output=True, text=True)
    todo = [i for i in range(len(maths)) if not mathcat_crashes(batch[i])]
    for i, (m, r) in zip(todo, POOL.map(read, [maths[i] for i in todo])):
        assert r.returncode == 0 and r.stdout.strip(), \
            f"equation {i}: MathCAT failed (exit {r.returncode}):\n{r.stderr.strip()[-500:]}\n{m}"


# --- The property ----------------------------------------------------------


def check(mode, syms, batch):
    EXECUTIONS[0] += 1
    WORK.mkdir(parents=True, exist_ok=True)
    src = WORK / "doc.typ"
    src.write_text(document(syms, batch), encoding="utf-8")
    try:
        found = [c for t in batch for c in clashes(t)]
        # A coherent table never prints two terms alike, so the check must
        # never fire for one.
        assert mode != "coherent" or not found, f"the check fires for a coherent table: {found[0]}"
        if found:
            check_rejected(src, found[0])
        else:
            run_checks(src, batch)
    except AssertionError:
        (WORK / "failure.typ").write_text(src.read_text(encoding="utf-8"), encoding="utf-8")
        raise


def check_rejected(src, first):
    """7. check: both paged compiles fail on the first clash."""
    outer, inner, kind = first
    want = [f"the precedences of {outer.id} (prec {outer.prec}", f"and {inner.id} (prec {inner.prec}",
            f"print two terms alike ({kind}):"]
    for flags in ((), ("--features", "html")):
        r = subprocess.run(["typst", "compile", *flags, "--root", str(ROOT), "--ignore-system-fonts",
                            str(src), str(WORK / "rejected.pdf")], capture_output=True, text=True, cwd=ROOT)
        assert r.returncode != 0, f"compiled{' with --features html' if flags else ''}, but the model " \
            f"finds a clash ({kind}) of {outer.name} over {inner.name}"
        assert all(w in r.stderr for w in want), f"expected the error to contain {want}:\n{r.stderr.strip()}"


def run_checks(src, batch):
    n = len(batch)
    show = lambda i: f"equation {i}: {denote_source(batch[i])}  (by hand: {ref_source(batch[i])})"  # noqa: E731

    skip = [i for i, t in enumerate(batch) if component_subscript_base(t) or occurrence_subscript_base(t)
            or text_before_bracket(t)]
    # Each skip list needs its own reference: a skipped equation changes the
    # font subset, and so the bytes, of the others.
    skip_html = sorted(set(skip) | {i for i, t in enumerate(batch) if occurrence_script_base(t)})
    jobs = {
        "ref": POOL.submit(compile_pdf, src, "ref", skip=skip),
        "ref-html": POOL.submit(compile_pdf, src, "ref", skip=skip_html, tag="-skip-html"),
        "den": POOL.submit(compile_pdf, src, "denote", skip=skip),
        "den-html": POOL.submit(compile_pdf, src, "denote", "--features", "html", skip=skip_html),
        "occs": POOL.submit(evaluate, src, "query(<denote-occ>).map(it => it.value)", "denote"),
        "alt": POOL.submit(evaluate, src, "query(math.equation).map(e => e.alt)", "alt"),
        "deq": POOL.submit(evaluate, src, "query(math.equation).map(e => e.alt)", "deq"),
        "html-ref": POOL.submit(compile_html, src, "ref"),
        "html-den": POOL.submit(compile_html, src, "denote"),
    }
    try:
        results = {k: j.result() for k, j in jobs.items()}
    finally:
        for j in jobs.values():
            j.cancel()

    # 1. layout
    for flags, ref, den in [((), results["ref"], results["den"]),
                            (("--features", "html"), results["ref-html"], results["den-html"])]:
        assert len(ref) == n, f"expected {n} pages, found {len(ref)}"
        for i in range(n):
            assert ref[i] == den[i], "layout differs" + (" with --features html" if flags else "") + "\n" + show(i)

    # 2. metadata
    occs = results["occs"]
    expected = [o for t in batch for o in occurrences(t)]
    # Typst lays out a superscript before its subscript, so query order is not
    # source order inside scripts: compare as multisets.
    key = lambda o: json.dumps(o, sort_keys=True)  # noqa: E731
    got, want = sorted(map(key, occs)), sorted(map(key, expected))
    assert got == want, "metadata differs:\n got only  " + "\n           ".join(sorted(set(got) - set(want))) \
        + "\n want only " + "\n           ".join(sorted(set(want) - set(got)))

    # 3. alt text
    speeches = [speech(t) for t in batch]
    for variant in ("alt", "deq"):
        alts = results[variant]
        for i, (got, want) in enumerate(zip(alts, speeches)):
            assert got == want, f"alt text ({variant}) {got!r} != {want!r}\n{show(i)}"

    # 4. html. The spacing checker runs while the intent tree is checked and
    # MathCAT reads the equations.
    a, b = results["html-ref"], results["html-den"]
    spacing = POOL.submit(check_spacing.compare, a, b)
    text = b.read_text(encoding="utf-8")
    maths = Tree(text).maths
    assert len(maths) == n, f"{len(maths)} <math> elements, expected {n}"
    for i, (m, t) in enumerate(zip(maths, batch)):
        if t[0] == "occ":
            top = first_occurrence(m)
            assert top is not None, f"no occurrence element\n{show(i)}"
            check_intent(top, t, show(i))

    # 5. mathcat
    try:
        mathcat(re.findall(r"<math\b.*?</math>", text, re.S), batch)
        mathcat_error = None
    except AssertionError as e:
        mathcat_error = e
    ok, lines = spacing.result()
    report = "\n".join(lines)
    flagged = {int(i) for i in re.findall(r"^eq (\d+): (?!note)", report, re.M)}
    known = (nested_scripts, large_after_prefix, large_before_fence, large_after_component, prefix_text,
             text_in_script, cramped_wrapper)
    unknown = [i for i in flagged if not any(f(batch[i]) for f in known)]
    assert ok or (flagged and not unknown), "spacing checker:\n" + report + "".join("\n" + show(i) for i in unknown)
    if mathcat_error:
        raise mathcat_error

    # 6. ambiguity. A clash that the check skips, because a symbol has
    # `check-prec: false`, may explain a pair.
    ref = results["ref"]
    pages, said = {}, {}
    for i, t in enumerate(batch):
        # A skipped equation is an empty page.
        page = [] if i in skip else pages.setdefault(ref[i], [])
        alike = said.setdefault(speeches[i], [])
        for j in page:
            assert notation_key(batch[j]) == notation_key(t) or explained(batch[j], t), \
                f"same PDF page for different notation:\n{show(j)}\n{show(i)}"
        for j in alike:
            assert identity_key(batch[j]) == identity_key(t) or explained(batch[j], t), \
                f"same alt text {speeches[i]!r} for different terms:\n{show(j)}\n{show(i)}"
        page.append(i)
        alike.append(i)


def explained(a, b):
    """Two terms that print alike are allowed only if one of them holds a
    nesting that the check would flag with every symbol opted in."""
    return bool(clashes(a, honour=False) or clashes(b, honour=False))


def run(examples=50, seed=None, derandomize=False, database=True):
    """Run the property; raise on the first (shrunk) failure."""
    from hypothesis import seed as with_seed
    from hypothesis.database import DirectoryBasedExampleDatabase
    s = settings(max_examples=examples, deadline=None, derandomize=derandomize,
                 database=DirectoryBasedExampleDatabase(str(TESTS / ".tmp" / "hypothesis")) if database else None,
                 suppress_health_check=[HealthCheck.too_slow, HealthCheck.data_too_large],
                 phases=[p for p in Phase if p.name != "explain"])
    test = s(given(batches())(lambda b: check(*b)))
    if seed is not None:
        test = with_seed(seed)(test)
    test()
    # Kept on failure, for failure.typ.
    shutil.rmtree(WORK, ignore_errors=True)


def parallel(jobs, examples, seed):
    """Run `jobs` processes with their own seeds; return the exit status."""
    per = -(-examples // jobs)
    procs = []
    for k in range(jobs):
        cmd = [sys.executable, "-I", __file__, "--examples", str(per)]
        if seed is not None:
            cmd += ["--seed", str(seed + k)]
        procs.append(subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True))
    status = 0
    for k, pr in enumerate(procs):
        out = pr.communicate()[0]
        status = status or pr.returncode
        print(f"--- process {k}" + (f", seed {seed + k}" if seed is not None else "") + ":")
        # A passing process prints only its summary; a failing one its traceback.
        print(out.strip() if pr.returncode else "\n".join(out.strip().splitlines()[-2:]))
    return status


def main():
    p = argparse.ArgumentParser(description=(__doc__ or "").split("\n")[0])
    p.add_argument("--examples", type=int, default=50)
    p.add_argument("--seed", type=int)
    p.add_argument("--jobs", type=int, default=1,
                   help="processes to run at once, each with EXAMPLES/JOBS examples and its own seed")
    a = p.parse_args()
    if not (os.environ.get("MATHCAT") and os.environ.get("MATHCAT_RULES")):
        print("note: MATHCAT and MATHCAT_RULES are not set; the MathCAT check is skipped")
    start = time.perf_counter()
    if a.jobs > 1:
        status = parallel(a.jobs, a.examples, a.seed)
        print(f"{a.jobs} processes in {time.perf_counter() - start:.1f} s")
        sys.exit(status)
    try:
        run(a.examples, a.seed)
        print(f"{a.examples} examples passed")
    except BaseException:
        print(f"failing document: {(WORK / 'failure.typ').relative_to(ROOT)}")
        raise
    finally:
        t = time.perf_counter() - start
        print(f"{EXECUTIONS[0]} executions in {t:.1f} s ({EXECUTIONS[0] / t:.1f} a second)")


if __name__ == "__main__":
    main()
