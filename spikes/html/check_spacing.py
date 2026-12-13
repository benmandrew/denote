"""Prototype: is a denote MathML tree spacing-equivalent to the hand-written one?
Step 1: unwrap elements marked data-denote, strip semantic attrs, compare exactly.
Step 2: wrappers must not change inferred operator form (MathML Core rules)."""
import sys
from html.parser import HTMLParser

SEMANTIC = {"intent", "arg"}
ROWLIKE = {"math", "mrow", "mstyle", "mpadded", "mphantom", "msqrt", "merror", "mtd"}
SCRIPTED = {"msub", "msup", "msubsup", "munder", "mover", "munderover", "mmultiscripts", "mfrac"}

class Node:
    def __init__(s, tag, attrs, parent=None):
        s.tag, s.attrs, s.parent, s.kids = tag, dict(attrs), parent, []

class P(HTMLParser):
    def __init__(s):
        super().__init__(convert_charrefs=True); s.maths, s.cur = [], None
    def handle_starttag(s, t, a):
        if t == "math": s.cur = Node(t, a); s.maths.append(s.cur); return
        if s.cur is None: return
        n = Node(t, a, s.cur); s.cur.kids.append(n); s.cur = n
    def handle_startendtag(s, t, a):
        if s.cur is not None: s.cur.kids.append(Node(t, a, s.cur))
    def handle_endtag(s, t):
        if s.cur is not None: s.cur = s.cur.parent
    def handle_data(s, d):
        if s.cur is not None and d.strip(): s.cur.kids.append(d)

def maths(path):
    p = P(); p.feed(open(path, encoding="utf-8").read()); return p.maths

def unwrap(n):
    out = []
    for k in n.kids:
        if isinstance(k, str): out.append(k); continue
        if any(a.startswith("data-denote") for a in k.attrs): out += unwrap(k)
        else:
            m = Node(k.tag, {a: v for a, v in k.attrs.items()
                             if a not in SEMANTIC and not a.startswith("data-")})
            m.kids = unwrap(k); m.form = getattr(k, 'form', None); out.append(m)
    return out

def ser(kids):
    return "".join(k if isinstance(k, str) else
        f"<{k.tag}{''.join(f' {a}={v!r}' for a, v in sorted(k.attrs.items()))}>{ser(k.kids)}</{k.tag}>"
        for k in kids)

def elems(n): return [k for k in n.kids if not isinstance(k, str)]
def spacelike(n): return n.tag in {"mtext", "mspace"} or (n.tag in ROWLIKE and all(spacelike(k) for k in elems(n)))
def embellished(n):
    if n.tag == "mo": return True
    ks = elems(n)
    if n.tag in SCRIPTED: return bool(ks) and embellished(ks[0])
    if n.tag in ROWLIKE - {"math"}:
        e = [k for k in ks if not spacelike(k)]
        return len(e) == 1 and embellished(e[0])
    return False


def annotate(root):
    """Store each mo's effective form (explicit, else MathML Core inference on this tree)."""
    for k in elems(root):
        if k.tag == "mo":
            if "form" in k.attrs: k.form = k.attrs["form"]
            else:
                e = k
                while e.parent is not None and e.parent.tag != "math" and embellished(e.parent): e = e.parent
                sib = [x for x in elems(e.parent)] if e.parent is not None and e.parent.tag in ROWLIKE else [e]
                k.form = "infix" if len(sib) < 2 else "prefix" if sib[0] is e else "postfix" if sib[-1] is e else "infix"
        annotate(k)

def em(v): return float(v.removesuffix("em"))

def norm(kids):
    """Linearise: plain mrows flattened, spacing merged into numeric gaps,
    implicit operator spacing kept symbolic as (char, form)."""
    out, gap = [], [0.0, ()]
    def flush():
        if gap[0] or gap[1]: out.append(("gap", round(gap[0], 6), gap[1]))
        gap[0], gap[1] = 0.0, ()
    def walk(ks):
        for k in ks:
            if isinstance(k, str): flush(); out.append(k); continue
            if k.tag == "mrow" and not k.attrs: walk(k.kids); continue
            if k.tag == "mspace": gap[0] += em(k.attrs.get("width", "0em")); continue
            if k.tag == "mo":
                ch = ser(k.kids)
                for side in ("lspace", "rspace"):
                    if side == "rspace": flush(); out.append(("mo", ch))
                    if side in k.attrs: gap[0] += em(k.attrs[side])
                    else: gap[1] += ((ch, k.form, side),)
                continue
            flush()
            m = {a: v for a, v in k.attrs.items() if a not in ("form",)}
            out.append((k.tag, tuple(sorted(m.items())), tuple(norm(k.kids))))
    walk(kids); flush(); return out

ref, den = maths(sys.argv[1]), maths(sys.argv[2])
ok = len(ref) == len(den)
for i, (r, d) in enumerate(zip(ref, den)):
    annotate(r); annotate(d)
    a, b = norm(unwrap(r)), norm(unwrap(d))
    if a != b:
        ok = False; print(f"eq {i}: spacing differs\n  ref {a}\n  den {b}")
print("EQUIVALENT" if ok else "DIFFERENT"); sys.exit(0 if ok else 1)
