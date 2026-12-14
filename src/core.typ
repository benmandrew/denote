// Symbols, namespaces, variables, components and occurrences.
#import "util.typ": unwrap, occ-info, speak, concept-name, arg-name

/// A namespace for symbols. The path becomes the first part of every
/// identity: `namespace("algebra/group")` and name `op` give `algebra/group?op`.
#let namespace(path) = {
  assert(type(path) == str and path.len() > 0, message: "denote: namespace path must be a non-empty string")
  (denote-namespace: true, path: path)
}

/// Mark the glyphs of a notation that are the symbol itself, as opposed to
/// its arguments. These are the glyphs that get highlighted and linked.
///
/// - body (content): the component.
/// - class (str, none): maths class for the component, such as "binary" or
///   "relation". Give it for operator components: in HTML export the
///   component is wrapped, and the wrapper only keeps operator spacing when
///   the class is given. Give "large" to a large operator with limits, such
///   as a sum: without a class it loses its limits as a script base.
#let comp(body, class: none) = {
  let body = if type(body) == content and body.func() == math.equation { body.body } else { body }
  // The marker is replaced by a component labelled with its symbol when the
  // occurrence is shown. A component with a class is marked by the label of
  // its class element. One without a class is marked by a sequence that
  // starts with metadata; the body cannot carry the marker itself, because
  // a show rule cannot replace an element's label.
  if class == none [#[#metadata(none)#body]<denote-comp>]
  else [#math.class(class, body)<denote-comp-class>]
}

#let _has-html = "html" in dictionary(std)
#let _symbol-elem = $+$.body.func()

// Everything about a symbol that does not depend on its arguments. It is
// computed once per declaration, so that each occurrence does less work.
#let _prepare(decl) = {
  let id = decl.id
  let comp-label = label("denote:" + id)
  let names = range(decl.arity).map(arg-name)
  // Turn a component marker into a component labelled with its symbol.
  let resolve-pdf = it => [#it.children.slice(1).join()#comp-label]
  let resolve-class = it => [#math.class(it.class, it.body)#comp-label]
  let comp-attrs = ("data-denote-comp": id)
  // A lone operator in a wrapper loses its spacing; only wrap it when
  // `math.class` can restore that spacing.
  let wrap-html = body => {
    if type(body) != content { body = [#body] }
    if body.func() == _symbol-elem [#body#comp-label]
    else [#html.elem("mrow", attrs: comp-attrs, body)#comp-label]
  }
  let resolve-html = it => {
    let body = it.children.slice(1).join()
    if body.func() == _symbol-elem [#body#comp-label]
    else [#html.elem("mrow", attrs: comp-attrs, body)#comp-label]
  }
  let resolve-html-class = it => [#math.class(it.class, html.elem("mrow", attrs: comp-attrs, it.body))#comp-label]
  // A classed component that is a script base has its label inside the
  // class element: a labelled base is a group, which loses its class and so
  // its limits and spacing (`spikes/fuzz/limits.typ`). Elsewhere the label
  // stays outside, where a bracketed script base keeps its height.
  let base-class-pdf = it => math.class(it.class, [#it.body#comp-label])
  let base-class-html = it => math.class(it.class, [#html.elem("mrow", attrs: comp-attrs, it.body)#comp-label])
  // The intent attribute of an occurrence, or none.
  let intent = {
    let it = decl.intent
    let refs = names.map(n => "$" + n)
    if it == none { none }
    else if type(it) == function { it(..refs) }
    else {
      let name = if it == auto { concept-name(id) } else { it }
      if decl.arity == 0 { name } else { name + "(" + refs.join(",") + ")" }
    }
  }
  let attrs = ("data-denote-symbol": id, "data-denote-kind": decl.kind)
  if intent != none { attrs.insert("intent", intent) }
  // Whether each position puts brackets around a compound argument.
  let bracket = if type(decl.bracket) == array { decl.bracket }
    else { range(decl.arity).map(_ => decl.bracket != false) }
  (
    resolve-pdf: resolve-pdf,
    resolve-class: resolve-class,
    resolve-html: resolve-html,
    wrap-html: wrap-html,
    comp-label: comp-label,
    resolve-html-class: resolve-html-class,
    base-class-pdf: base-class-pdf,
    base-class-html: base-class-html,
    attrs: attrs,
    arg-attrs: names.map(n => (arg: n, "data-denote-arg": n)),
    bracket: bracket,
    usage: "denote: " + id + " takes " + str(decl.arity) + " argument(s), got ",
  )
}

#let _script-keys = ("t", "b", "tr", "br", "tl", "bl")
#let _sequence = [a#[b]].func()

// Resolve every classed component that is the base of an `attach` in `n`
// with `f`, or return none if there is none. The walk goes through
// sequences and `attach` elements only, and skips labelled content, such as
// occurrences, which have resolved their own. A sequence is rebuilt with its
// constructor: `join` would merge a labelled child sequence with the
// children after it.
#let _bases(n, f) = {
  if type(n) != content or n.at("label", default: none) != none { return none }
  let g = n.func()
  if g == _sequence {
    let ch = n.children
    if ch.len() > 0 and ch.first().func() == metadata and ch.first().at("label", default: none) == <denote-occ> { return none }
    let new = ch.map(x => _bases(x, f))
    if new.all(x => x == none) { return none }
    return _sequence(ch.zip(new).map(((x, y)) => if y == none { x } else { y }))
  }
  if g != math.attach { return none }
  let fs = n.fields()
  let changed = false
  for (k, v) in fs {
    let w = if k == "base" and type(v) == content and v.at("label", default: none) == <denote-comp-class> { f(v) }
      else { _bases(v, f) }
    if w != none { fs.insert(k, w); changed = true }
  }
  if not changed { return none }
  let base = fs.remove("base")
  math.attach(base, ..fs)
}
#let _resolve-bases(n, f) = {
  let r = _bases(n, f)
  if r == none { n } else { r }
}

// Resolve the component markers in `n` for paged export.
#let _resolve-pdf(prep, n) = {
  show <denote-comp>: prep.resolve-pdf
  show <denote-comp-class>: prep.resolve-class
  n
}

// The notation of an occurrence for paged export.
#let _notation-pdf(decl, prep, shown) = {
  let n = unwrap((decl.notation)(..shown))
  // The notation of a symbol without arguments is all component. It is
  // labelled here, once, rather than by a show rule at every placement.
  if decl.arity == 0 { n = [#n#prep.comp-label] }
  _resolve-bases(n, prep.base-class-pdf)
}

// An `attach` built from its fields; the base is positional.
#let _attach(fs) = {
  let base = fs.remove("base")
  math.attach(base, ..fs)
}

// The fields of an unlabelled `attach`, with the components of each resolved
// on its own. Typst merges scripts only when a script base is itself an
// `attach`, so no field may be wrapped as a whole: a styled base stops the
// merge. A base that is an `attach` is resolved the same way, and a labelled
// one is an occurrence that has resolved its own components. A `primes`
// field must stay unwrapped to be read as primes.
#let _resolve-fields(prep, n) = {
  let fs = n.fields()
  for (k, v) in fs {
    if type(v) != content or v.func() == math.primes { continue }
    if v.func() == math.attach {
      if v.at("label", default: none) == none { fs.insert(k, _attach(_resolve-fields(prep, v))) }
    } else { fs.insert(k, _resolve-pdf(prep, v)) }
  }
  fs
}

// The paged occurrence of a notation that is one `attach`, or none, so that
// an outer script can merge with it. Its metadata goes at the start of a
// script: metadata beside the base glyph would hide the glyph's italic
// correction (`spikes/fuzz/script-base.typ`).
#let _scripted-pdf(prep, n, m) = {
  if n.func() != math.attach or n.at("label", default: none) != none { return none }
  let key = _script-keys.find(k => n.has(k) and n.at(k) != none and n.at(k).func() != math.primes)
  if key == none { return none }
  let fs = _resolve-fields(prep, n)
  fs.insert(key, [#m#fs.at(key)])
  [#_attach(fs)<denote-occ-scripted>]
}

// Whether a compound argument at position `i` of `decl` gets brackets.
// A tight argument never does. When both symbols have a precedence, the
// argument does not if it binds tighter, or if it binds equally and this is
// the side that `assoc` names. Otherwise it does.
#let _needs-brackets(decl, i, inner) = {
  if inner.arity == 0 or inner.tight { return false }
  let p = decl.prec
  let q = inner.prec
  if p == none or q == none { return true }
  if q > p { return false }
  if q < p { return true }
  not ((decl.assoc == "left" and i == 0) or (decl.assoc == "right" and i == decl.arity - 1))
}

// The script slots that argument `x` fills at its top level: an
// occurrence records them in its metadata, and a hand-written `attach` has
// them as fields.
#let _arg-scripts(x, inner) = {
  if inner != none { return inner.scripts }
  let x = unwrap(x)
  if type(x) != content or x.func() != math.attach { return () }
  _script-keys.filter(k => x.has(k) and x.at(k) != none)
}

// Whether scripts `own` on a base that fills `inner` would make two terms
// print alike. Typst moves an outer script into an empty slot of a base
// `attach`, through nested ones too (`spikes/fuzz/script-merge.typ`), so
// `nidx(ginv(a), b)` and `ginv(nidx(a, b))` would both be `a_b^(-1)`. The
// usual reading of `x_i^2` is the square of `x_i`, so only subscripts on
// the base with superscripts added need no brackets.
#let _script-clash(own, inner) = {
  inner.len() > 0 and not (inner.all(k => k in ("b", "br")) and own.all(k => k in ("t", "tr")))
}

// The occurrence of a symbol with the given arguments.
#let _make(decl, prep, ..call) = {
  let named = call.named()
  if named.len() > 0 {
    if named.at("denote-meta", default: false) { return decl }
    assert(false, message: "denote: " + decl.id + " takes no named arguments")
  }
  let args = call.pos()
  if args.len() != decl.arity { assert(false, message: prep.usage + str(args.len())) }
  // One pass over the arguments gives their speech, their structure for the
  // metadata, and the content shown for them.
  let speeches = ()
  let structure = ()
  let shown = ()
  let scripts = decl.script-keys
  for (i, x) in args.enumerate() {
    let inner = occ-info(x)
    let base = i == decl.script-base
    let below = if base { _arg-scripts(x, inner) } else { () }
    // A bracketed argument is spoken in brackets too, so alt text is
    // unambiguous.
    let br = prep.bracket.at(i) and inner != none and (
      _needs-brackets(decl, i, inner) or (base and _script-clash(decl.script-keys, below)))
    if base and not br { scripts = _script-keys.filter(k => k in scripts or k in below) }
    let s = if inner == none { speak(x) } else { inner.speech }
    speeches.push(if br { "(" + s + ")" } else { s })
    structure.push(if inner == none { (text: s) } else { (symbol: inner.symbol, args: inner.args) })
    if type(x) == content and x.func() == math.equation { x = x.body }
    // Brackets go inside the argument wrapper, so that assistive technology
    // reads the grouping.
    shown.push(if br { $(#x)$.body } else { x })
  }
  let speech = if type(decl.speech) == function { (decl.speech)(..speeches) }
    else if type(decl.speech) == str { decl.speech }
    else if decl.arity == 0 { decl.name }
    else { decl.name + " of " + speeches.join(" and ") }
  let info = (
    symbol: decl.id,
    namespace: decl.namespace,
    name: decl.name,
    kind: decl.kind,
    arity: decl.arity,
    tight: decl.tight,
    prec: decl.prec,
    scripts: scripts,
    args: structure,
    speech: speech,
  )
  let m = [#metadata(info)<denote-occ>]
  let body = if not _has-html {
    let n = _notation-pdf(decl, prep, shown)
    if decl.class == none {
      let s = _scripted-pdf(prep, n, m)
      if s != none { return s }
    }
    _resolve-pdf(prep, n)
  } else {
    let hv = {
      let wrapped = ()
      for (x, attrs) in shown.zip(prep.arg-attrs) {
        // `html.elem` takes only content; an argument may be a number or a symbol.
        wrapped.push(html.elem("mrow", attrs: attrs, if type(x) == content { x } else { [#x] }))
      }
      let n = unwrap((decl.notation)(..wrapped))
      if decl.arity == 0 { n = (prep.wrap-html)(n) } else { n = _resolve-bases(n, prep.base-class-html) }
      show <denote-comp>: prep.resolve-html
      show <denote-comp-class>: prep.resolve-html-class
      html.elem("mrow", attrs: prep.attrs, n)
    }
    // `context` hides an `attach` notation from an outer script, so scripts
    // are not merged with the html feature on (`findings.md`).
    context {
      if target() == "html" { hv } else { _resolve-pdf(prep, _notation-pdf(decl, prep, shown)) }
    }
  }
  if decl.class != none { body = math.class(decl.class, body) }
  [#m#body]
}

#let _declare(kind, mod, name, args, notation, speech, intent, tight, prec, assoc, bracket, class) = {
  assert(type(name) == str and name.len() > 0, message: "denote: symbol name must be a non-empty string")
  assert(mod == none or (type(mod) == dictionary and mod.at("denote-namespace", default: false)),
    message: "denote: the first argument must be a namespace from `namespace(…)`, or none")
  assert(type(args) == int and args >= 0, message: "denote: `args` must be a non-negative integer")
  assert(notation != none, message: "denote: " + name + " needs a `notation`")
  assert(prec == none or type(prec) in (int, float), message: "denote: `prec` must be a number or none")
  assert(assoc in (none, "left", "right"), message: "denote: `assoc` must be \"left\", \"right\" or none")
  assert(assoc == none or (prec != none and args > 0),
    message: "denote: " + name + " has `assoc` but no `prec` or no arguments")
  let notation = if type(notation) == function { notation } else { (..a) => notation }
  // For a notation that is one `attach`: the script slots it fills, and the
  // index of the argument that is its base, if one is.
  let probe = range(args).map(i => [#metadata(i)<denote-probe>])
  let n = unwrap(notation(..probe))
  let script-base = none
  let script-keys = ()
  if type(n) == content and n.func() == math.attach {
    script-base = probe.position(x => x == unwrap(n.base))
    script-keys = _script-keys.filter(k => n.has(k) and n.at(k) != none)
  }
  let decl = (
    id: if mod == none { name } else { mod.path + "?" + name },
    namespace: if mod == none { none } else { mod.path },
    name: name,
    kind: kind,
    arity: args,
    notation: notation,
    speech: speech,
    intent: intent,
    tight: tight,
    prec: prec,
    assoc: assoc,
    bracket: bracket,
    class: class,
    script-base: script-base,
    script-keys: script-keys,
  )
  let prep = _prepare(decl)
  if args == 0 { _make(decl, prep) } else { (..call) => _make(decl, prep, ..call) }
}

/// Declare a constant symbol. Returns a function taking `args` arguments,
/// or content when `args` is 0.
///
/// - ns (dictionary, none): namespace from `namespace(…)`, or none.
/// - name (str): name within the namespace.
/// - args (int): arity.
/// - notation (function, content): `(a, b, …) => content`; mark the symbol's
///   own glyphs with `comp`. For `args: 0`, content, all of which is the component.
/// - speech (function, str, none): `(a, b, …) => str` over the arguments'
///   speech, used for alt text. Defaults to the name.
/// - intent (auto, str, function, none): MathML intent concept name, such as
///   "composed-with" or "inverse:postfix"; or `($a, $b, …) => str` for full
///   control. `auto` derives a name from the identity; `none` emits no intent.
/// - tight (bool): the notation binds tighter than any operator (a script,
///   a call or a delimited form), so it gets no brackets as an argument,
///   except with scripts at the base of another script (see the manual).
/// - prec (int, float, none): how tightly the notation binds; higher binds
///   tighter. As an argument of a symbol that also has a precedence, it gets
///   brackets only if it binds less tightly, or equally on a side that
///   `assoc` does not name. `none` means unknown: the argument always gets
///   brackets.
/// - assoc (str, none): "left" or "right". An argument with the same
///   precedence gets no brackets in the first ("left") or last ("right")
///   position, so `a + b + c` needs none.
/// - bracket (auto, bool, array): whether compound arguments get brackets;
///   an array gives one boolean per position, `false` for delimited positions.
/// - class (str, none): maths class of the whole occurrence, for symbols whose
///   notation is a lone operator.
#let symdef(ns, name, args: 0, notation: none, speech: none, intent: auto,
  tight: false, prec: none, assoc: none, bracket: auto, class: none) = {
  _declare("constant", ns, name, args, notation, speech, intent, tight, prec, assoc, bracket, class)
}

/// Declare a variable. Same parameters as `symdef`; the namespace is optional and
/// the intent defaults to none, so assistive technology reads the glyph.
#let vardef(name, ns: none, args: 0, notation: none, speech: none, intent: none,
  tight: false, prec: none, assoc: none, bracket: auto, class: none) = {
  _declare("variable", ns, name, args, notation, speech, intent, tight, prec, assoc, bracket, class)
}

/// The declaration of a symbol: its identity, namespace, name, kind and
/// arity. For a symbol with arguments it also holds the other `symdef`
/// parameters; a symbol without arguments is content and carries only these five.
#let declaration(sym) = {
  if type(sym) == function { return sym(denote-meta: true) }
  let info = occ-info(sym)
  assert(info != none, message: "denote: not a symbol: " + repr(sym))
  (id: info.symbol, namespace: info.namespace, name: info.name, kind: info.kind, arity: info.arity)
}

/// The identity of a symbol, such as "algebra/group?op".
#let identity(sym) = if type(sym) == str { sym } else { declaration(sym).id }

/// The label carried by every component of a symbol, for your own show rules:
/// `#show comp-label(gop): set text(fill: red)`.
#let comp-label(sym) = label("denote:" + identity(sym))
