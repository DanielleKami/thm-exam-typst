// Klausur-Metadaten (entspricht config.tex der LaTeX-Vorlage)

#let module = "INF2206/CS2370"
#let lecture = "Interaktive Systeme"
#let short-lecture = "IntSys"
#let semester = "WiSe 2025/2026"
#let exam-date = "13. Februar 2026"
#let university = "Technische Hochschule Mittelhessen"
#let professor = "Prof. Dr. Martin Weigel"

// Layout
#let extra-empty-pages = 2

// THM-Farben (thm-colors.sty)
#let thm-red = rgb(156, 19, 46)
#let thm-lightblue = rgb(0, 184, 228)
#let thm-green = rgb(128, 186, 36)

// Farbe für Lösungen im Lösungsmodus (R057)
#let solution-color = rgb(0, 128, 0)

// ── R070.4: Sprachschalter (DE/EN) ───────────────────────────────────────────

#let exam-lang = state("exam-lang", "de")
#let translations = toml("i18n.toml")
#let tx(s) = eval(s, mode: "markup")
#let txs(s, ..vars) = eval(s, mode: "markup", scope: vars.named())
#let page-count-sentinel = "PAGE_COUNT"
