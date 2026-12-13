import json, subprocess, sys, os, threading, queue
HERE = os.path.dirname(os.path.abspath(__file__))
# Tinymist binary: $TINYMIST, else `tinymist` on PATH. Tested with v0.15.14.
BIN = os.environ.get("TINYMIST", "tinymist")
WORK = os.path.join(HERE, "work")
p = subprocess.Popen([BIN, "lsp"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
q = queue.Queue(); nid = [0]
def reader():
    f = p.stdout
    while True:
        n = None
        while True:
            l = f.readline()
            if not l: return
            l = l.strip()
            if not l: break
            if l.lower().startswith(b"content-length:"): n = int(l.split(b":")[1])
        q.put(json.loads(f.read(n)))
threading.Thread(target=reader, daemon=True).start()
def send(m):
    b = json.dumps(m).encode()
    p.stdin.write(b"Content-Length: %d\r\n\r\n" % len(b) + b); p.stdin.flush()
def req(method, params, timeout=30):
    nid[0] += 1; i = nid[0]
    send({"jsonrpc": "2.0", "id": i, "method": method, "params": params})
    while True:
        m = q.get(timeout=timeout)
        if m.get("id") == i and "method" not in m: return m.get("result", m.get("error"))
        if "method" in m and "id" in m:  # server request
            send({"jsonrpc": "2.0", "id": m["id"], "result": None})
def note(method, params): send({"jsonrpc": "2.0", "method": method, "params": params})
uri = lambda f: "file://" + os.path.join(WORK, f)
req("initialize", {"processId": os.getpid(), "rootUri": "file://" + WORK,
    "capabilities": {"textDocument": {"hover": {"contentFormat": ["markdown"]},
      "signatureHelp": {"signatureInformation": {"documentationFormat": ["markdown"], "parameterInformation": {"labelOffsetSupport": True}}},
      "completion": {"completionItem": {"snippetSupport": True, "documentationFormat": ["markdown"]}}}},
    "workspaceFolders": [{"uri": "file://" + WORK, "name": "w"}]})
note("initialized", {})
texts = {}
for f in ["lib.typ", "doc.typ", "imp.typ", "ns.typ", "sanity.typ"]:
    texts[f] = open(os.path.join(WORK, f)).read()
    note("textDocument/didOpen", {"textDocument": {"uri": uri(f), "languageId": "typst", "version": 1, "text": texts[f]}})
import time; time.sleep(4)
def pos(f, needle, nth=0, delta=0):
    t = texts[f]; idx = -1
    for _ in range(nth + 1): idx = t.index(needle, idx + 1)
    idx += delta
    line = t.count("\n", 0, idx); col = idx - (t.rfind("\n", 0, idx) + 1)
    return {"line": line, "character": col}
# (label, file, needle, nth, delta-into-needle)
cases = [
 ("local math call gop",   "doc.typ", "$ gop(", 0, 3),
 ("local math nested ginv","doc.typ", "ginv(b)", 0, 1),
 ("local markup call",     "doc.typ", "#gop($a", 0, 2),
 ("imported math call",    "imp.typ", "$ gop(", 0, 3),
 ("imported markup call",  "imp.typ", "#gop($a", 0, 2),
 ("namespaced math group.op","ns.typ", "$ group.op(", 0, 9),
 ("namespaced math group", "ns.typ", "$ group.op(", 0, 4),
 ("namespaced markup op",  "ns.typ", "#group.op(", 0, 8),
]
for label, f, n, k, d in cases:
    P = {"textDocument": {"uri": uri(f)}, "position": pos(f, n, k, d)}
    print("=====", label, P["position"])
    for m in ["textDocument/hover", "textDocument/definition", "textDocument/signatureHelp"]:
        P2 = dict(P); P2["context"]={"triggerKind":1,"isRetrigger":False}
        # signature help inside parens: move to just after "("
        if m.endswith("signatureHelp"):
            t = texts[f]; off = t.index("(", t.index(n) + 0) + 1
            P2["position"] = {"line": t.count("\n", 0, off), "character": off - (t.rfind("\n", 0, off) + 1)}
        print("--", m); print(json.dumps(req(m, P2), indent=1)[:1500])
for f, n in [("doc.typ", "$ go "), ("imp.typ", "$ go "), ("ns.typ", "$ group.o ")]:
    P = {"textDocument": {"uri": uri(f)}, "position": pos(f, n, 0, len(n) - 1)}
    r = req("textDocument/completion", P)
    items = r.get("items", r) if isinstance(r, dict) else r
    print("===== completion", f, P["position"], "n=", len(items or []))
    for it in (items or [])[:60]:
        if any(s in it["label"] for s in ("gop", "ginv", "op", "group")) :
            print(json.dumps(it)[:600])
    print("first labels:", [i["label"] for i in (items or [])[:8]])
print("===== extra signatureHelp probes")
def sh(f, needle, after, label):
    t=texts[f]; off=t.index(needle)+len(after)
    P={"textDocument":{"uri":uri(f)},"position":{"line":t.count("\n",0,off),"character":off-(t.rfind("\n",0,off)+1)},"context":{"triggerKind":1,"isRetrigger":False}}
    print(label, json.dumps(req("textDocument/signatureHelp",P))[:700])
sh("doc.typ","$ gop(a, ginv(b)) $","$ gop(a, ","math, after comma in gop")
sh("doc.typ","$ gop(a, ginv(b)) $","$ gop(a, ginv(","math, inside ginv(")
sh("doc.typ","#gop($a$, $b$)","#gop(","markup, after (")
sh("doc.typ","#gop($a$, $b$)","#gop($a$, ","markup, after comma")
sh("imp.typ","#gop($a$, $b$)","#gop($a$, ","imported markup, after comma")
sh("ns.typ","#group.op($a$, $b$)","#group.op($a$, ","ns markup, after comma")
sh("ns.typ","$ group.op(a, b) $","$ group.op(a, ","ns math, after comma")
sh("sanity.typ","#upper(","#upper(\"a","SANITY builtin inside arg")
sh("doc.typ","#gop($a$, $b$)","#gop($a","SANITY user markup inside arg")
sh("doc.typ","$ gop(a, ginv(b)) $","$ gop(a","SANITY user math inside arg")
sh("doc.typ","$ gop(a, ginv(b)) $","$ gop(a, g","SANITY user math 2nd arg")
sh("sanity.typ","#upper(","#upper(","SANITY builtin markup #upper(")
sh("sanity.typ","frac(1","$ frac(1, ","SANITY builtin math frac(1, ")
print("===== signatureHelp sweep (char: activeParameter) per line")
for f, ln in [("doc.typ",6),("doc.typ",7),("imp.typ",1),("imp.typ",2),("ns.typ",5),("ns.typ",6),("sanity.typ",0),("sanity.typ",1)]:
    line = texts[f].split("\n")[ln]; hits = []
    for c in range(len(line) + 1):
        r = req("textDocument/signatureHelp", {"textDocument": {"uri": uri(f)}, "position": {"line": ln, "character": c}})
        if r: hits.append((c, r["signatures"][0]["label"][:12], r["signatures"][0].get("activeParameter")))
    print(f, repr(line), hits)
req("shutdown", None); note("exit", None)
