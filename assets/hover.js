// denote: highlight every occurrence of a symbol while one of them is hovered.
// Opt-in; include with `#hover-assets()` or copy into your own script.
(() => {
  const key = el => el.closest("[data-denote-symbol]")?.getAttribute("data-denote-symbol");
  const mark = (id, on) => {
    for (const el of document.querySelectorAll("math [data-denote-symbol]")) {
      if (el.getAttribute("data-denote-symbol") === id) el.classList.toggle("denote-hover", on);
    }
  };
  document.addEventListener("mouseover", e => { const id = key(e.target); if (id) mark(id, true); });
  document.addEventListener("mouseout", e => { const id = key(e.target); if (id) mark(id, false); });
})();
