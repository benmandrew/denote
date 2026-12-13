"""Read every <math> in an HTML file with MathCAT, one line per equation.

Usage: python3 -I speak.py FILE   (needs MATHCAT and MATHCAT_RULES)

FILE is an HTML export or any text file holding <math> elements.
"""
import os
import re
import subprocess
import sys

tool, rules = os.environ["MATHCAT"], os.environ["MATHCAT_RULES"]
for i, m in enumerate(re.findall(r"<math\b.*?</math>", open(sys.argv[1]).read(), re.S)):
    m = m.replace("<math", '<math xmlns="http://www.w3.org/1998/Math/MathML"', 1)
    r = subprocess.run([tool, "-r", rules, "--mathml", m], capture_output=True, text=True)
    print(i, (r.stdout.strip().splitlines() or [""])[-1] if r.returncode == 0 else f"failed, exit {r.returncode}")
