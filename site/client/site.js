// The theme switch, the path on the 404 page, and the package search. Without
// this script the pages still read fine, in the dark theme, with every package
// listed.

const root = document.documentElement

// 1) theme: dark unless the reader picked light; the choice is remembered
const toggle = document.querySelector("[data-theme-toggle]")
if (toggle) {
  const show = () => {
    const light = root.dataset.theme === "light"
    toggle.textContent = light ? "Dark" : "Light"
    toggle.setAttribute("aria-label", light ? "Switch to the dark theme" : "Switch to the light theme")
  }
  toggle.hidden = false
  show()
  toggle.addEventListener("click", () => {
    const next = root.dataset.theme === "light" ? "dark" : "light"
    root.dataset.theme = next
    try {
      localStorage.setItem("theme", next)
    } catch {}
    show()
  })
}

// 2) the 404 page names the address that was asked for
const asked = document.querySelector("[data-path]")
if (asked) asked.textContent = location.pathname

// 3) search: every word typed must appear in a package's name, description or
// keywords; ?q= in the address fills the box, so a search can be linked
const form = document.querySelector("form[data-find]")
if (form) {
  const input = form.querySelector("input")
  const status = form.querySelector(".find-status")
  const rows = [...document.querySelectorAll(".pkgs li")]
  const show = () => {
    const words = input.value.trim().toLowerCase().split(/\s+/).filter(Boolean)
    let shown = 0
    for (const row of rows) {
      const hay = row.dataset.find || ""
      const hit = words.every((w) => hay.includes(w))
      row.hidden = !hit
      if (hit) shown++
    }
    if (!words.length) status.textContent = ""
    else if (!shown) status.textContent = `Nothing matches “${input.value.trim()}”.`
    else status.textContent = `${shown} of ${rows.length}`
  }
  form.hidden = false
  input.value = new URLSearchParams(location.search).get("q") || ""
  show()
  input.addEventListener("input", show)
  form.addEventListener("submit", (e) => {
    e.preventDefault()
    const first = rows.find((r) => !r.hidden)
    if (first) first.querySelector("a").click()
  })
  input.addEventListener("keydown", (e) => {
    if (e.key === "Escape") {
      input.value = ""
      show()
    }
  })
}
