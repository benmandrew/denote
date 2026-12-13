"""Generate mathml-operators.json from typst-assets' MathML Core operator dictionary.

Usage: python3 -I gen_operators.py <typst-assets checkout>/files/mathml/data.rs

The source is typst-assets v0.15.1 (Apache-2.0), itself generated from the
MathML Core operator dictionary (w3c/mathml-core, tables/operator-dictionary-compact.html).
Licences and the list of changes are in LICENSE-mathml-operators.
"""
import json
import re
import sys
from pathlib import Path

src = Path(sys.argv[1]).read_text(encoding="utf-8")


def grab(pattern, text, group=1):
    m = re.search(pattern, text, re.S)
    if m is None:
        sys.exit(f"pattern not found in data.rs: {pattern}")
    return m.group(group)


# Category name -> (form, lspace, rspace, stretchy)
cats = {}
for name, body in re.findall(r"static CATEGORY_(\w+): OperatorInfo = OperatorInfo \{(.*?)\};", src, re.S):
    form = grab(r"form: (None|Some\(Form::(\w+)\))", body, 2)
    cats[name] = {
        "form": form.lower() if form else None,
        "lspace": float(grab(r"lspace: ([\d.]+)", body)),
        "rspace": float(grab(r"rspace: ([\d.]+)", body)),
        "stretchy": "STRETCHY" in body,
    }

enc = {int(k, 16): v.upper() for k, v in re.findall(r"(0x[0-9a-f]+) => Category::(\w+)", src)}
table_src = grab(r"OPERATOR_TABLE: &\[\(u16, u8\)\] = &\[(.*?)\];", src)
table = [(int(k, 16), int(d, 16)) for k, d in re.findall(r"\((0x[0-9a-f]+), (0x[0-9a-f]+)\)", table_src)]
two = re.findall(r'"(..)"', grab(r"TWO_ASCII_CHARS_TABLE: &\[&str\] = &\[(.*?)\];", src))

out = {
    "source": "typst-assets v0.15.1 files/mathml/data.rs (Apache-2.0), from the MathML Core operator dictionary",
    "categories": {"DEFAULT": cats["DEFAULT"], "FORCEDEFAULT": cats["FORCEDEFAULT"],
                   **{k: v for k, v in cats.items() if len(k) == 1}},
    # (key, length, category): key covers key..key+length, see get_operator_category.
    "table": [[k, d & 0x0F, enc[d >> 4]] for k, d in table],
    "two_ascii_chars": two,
}
dest = Path(__file__).with_name("mathml-operators.json")
dest.write_text(json.dumps(out, indent=0) + "\n", encoding="utf-8")
print(f"wrote {dest} ({len(table)} ranges)")
