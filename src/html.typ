// Opt-in HTML assets.

/// The hover stylesheet and script, as `<style>` and `<script>` elements.
/// They highlight every occurrence of a symbol while one is hovered. Emits
/// nothing outside HTML export.
#let hover-assets() = context {
  if target() == "html" {
    html.elem("style", read("../assets/hover.css"))
    html.elem("script", read("../assets/hover.js"))
  }
}
