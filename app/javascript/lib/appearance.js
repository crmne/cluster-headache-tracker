// Light or dark, for people who picked one in Account. The server writes it on <html>, but Turbo only replaces <body>,
// so every visit copies it over. On paper it's always light.
const root = document.documentElement

function apply(appearance) {
  if (appearance) root.dataset.theme = appearance
  else delete root.dataset.theme
}

document.addEventListener("turbo:before-render", ({ detail: { newBody } }) => apply(newBody.dataset.appearance))
document.addEventListener("turbo:load", () => apply(document.body.dataset.appearance))
window.addEventListener("beforeprint", () => { if (root.dataset.theme) apply("light") })
window.addEventListener("afterprint", () => apply(document.body.dataset.appearance))
