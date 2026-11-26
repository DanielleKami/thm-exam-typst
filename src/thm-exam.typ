// THM-Klausur-Template 
// Kategorie A (Dokumentstruktur & Layout)

#import "config.typ": (
  module, lecture, short-lecture, semester, exam-date, university, professor,
  extra-empty-pages, thm-red, translations, exam-lang, tx, txs, page-count-sentinel,
)
#import "questions.typ": reset-question-counter, exam-grade-table
#import "loesung.typ": set-solution
#import "html-export.typ": is-html-target, exam-html, exam-html-styles

// Schrift wie in thm-exam.cls (\RequirePackage[default]{sourcesanspro}).
// Die OTF-Dateien liegen in fonts/ – jeder Build muss `--font-path fonts` setzen.
// Bewusst KEIN Arial-Fallback: sonst entsteht still eine PDF, die typografisch
// nicht mit der LaTeX-Referenz vergleichbar ist (siehe fonts/README.md).
// Nur "Source Sans 3" listen: "Source Sans Pro" ist nicht eingebettet und
// erzeugte bei jedem Build eine "unknown font family"-Warnung ins Leere.
#let exam-font = ("Source Sans 3",)

// ── R001: Titelseiten-Kopf ───────────────────────────────────────────────────

#let exam-title-block(S) = {
  set align(center)
  v(1.5em)
  text(size: 17pt, weight: "bold")[
    #lecture – #S.title_word #semester
  ]
  v(1.2em)
  university
  linebreak()
  professor
  linebreak()
  exam-date
  v(1.5em)
}

// ── R002: Felder Nachname / Vorname / Matrikelnummer ─────────────────────────

#let student-field(label) = {
  grid(
    columns: (3.2cm, 1fr),
    column-gutter: 0.4em,
    align: (left + horizon, horizon),
    text(label),
    line(length: 100%, stroke: 0.5pt),
  )
  v(0.35em)
}

#let exam-student-fields(S) = {
  set align(left)
  v(5mm)
  student-field(S.last_name)
  student-field(S.first_name)
  student-field(S.student_id)
  v(5mm)
}

// ── R003: Klausurhinweise mit automatischer Seitenanzahl ─────────────────────

#let page-count-instruction(S) = {
  context {
    let total = counter(page).final().first()
    let colored = text(fill: thm-red, weight: "bold")[#total]
    txs(S.page_count, n: colored)
  }
}

#let exam-instructions-block(S) = {
  let items = S.instructions.map(item => {
    if item == page-count-sentinel { page-count-instruction(S) } else { tx(item) }
  })
  list(..items)
  v(1em)
  text(size: 12pt)[*#S.good_luck*]
}

// ── R004 / R005: Kopf- und Fußzeile auf Inhaltsseiten ────────────────────────

#let running-header(S) = context {
  let page-num = counter(page).get().first()
  if page-num == 1 {
    none
  } else {
    let is-odd = calc.rem(page-num, 2) == 1
    let head-left = [#module #short-lecture]
    let head-center = if is-odd { [#S.header_name] } else { [] }
    let head-right = if is-odd { [#S.header_id] } else { [THM #semester] }

    [
      #grid(
        columns: (1fr, 1fr, 1fr),
        align: (left, center, right),
        head-left, head-center, head-right,
      )
      #v(0.3em)
      #line(length: 100%, stroke: 0.5pt)
    ]
  }
}

#let page-footer(S) = context {
  let page-num = counter(page).get().first()
  if page-num == 1 {
    none
  } else {
    let total = counter(page).final().first()
    align(center)[#txs(S.footer, p: page-num, n: total)]
  }
}

// ── R060: Wasserzeichen „MUSTERLÖSUNG" auf jeder Seite der Korrekturversion ──
// box(width: auto): Text bekommt seine natürliche (ungebrochene) Breite statt
// der Seitenbreite – sonst bricht Typst das Wort bei 90pt in zwei Zeilen um,
// weil der Zeilenumbruch VOR dem rotate() anhand der Spaltenbreite berechnet wird.
#let exam-watermark(S) = place(
  center + horizon,
  rotate(-35deg, box(width: auto)[
    #set par(justify: false)
    #text(size: 90pt, weight: "bold", fill: rgb(156, 19, 46, 35))[#S.watermark]
  ]),
)

// ── R006: Leere Zusatzseiten am Ende ─────────────────────────────────────────

#let make-empty-box() = {
  pagebreak(weak: true)
  v(1fr, weak: true)
  block(
    width: 100%,
    height: 78%,
    stroke: 0.5pt,
    inset: 0pt,
  )[]
  v(1fr, weak: true)
}



// ──Auswertungsblock (Überschrift + Punktetabelle)  ──────────────────────

#let exam-evaluation-block(S) = {
  v(1em)
  text(size: 13pt, weight: "bold")[#S.evaluation]
  v(0.6em)
  exam-grade-table()
}


// ── die 04 Blöcke der ersten Seite zusammenreihen ──────────────────────


#let exam-front-matter(S) = {
  exam-title-block(S)
  exam-student-fields(S)
  exam-instructions-block(S)
  exam-evaluation-block(S)
}

// Titelseite der Musterlösung: Kopf + „Musterlösung“ + Einsicht-Hinweise
#let exam-solution-front-matter(S) = {
  exam-title-block(S)
  v(2cm)
  
  align(center, text(size: 24.88pt)[#S.solution_page_title])
  v(0.25cm)
  text(weight: "bold")[#S.solution_notes_heading]
  v(0.3em)
  let items = S.solution_instructions.map(item => tx(item))
  list(
    spacing: 0.95em,
    indent: 0.6em,
    body-indent: 0.4em,
    ..items,
  )
}

// ── R070.1/R070.3: Semantische Titelseite für den HTML-Export ────────────────

// Leere, ausfüllbare Linie als <span> (Nachname/Vorname/Matrikelnr.)
#let exam-html-field(label) = exam-html(
  "div",
  {
    exam-html("span", label, class: "exam-field-label")
    exam-html("span", [], class: "exam-field-blank")
  },
  class: "exam-field",
)

#let exam-html-front-matter(S, solution) = {
  exam-html(
    "header",
    {
      exam-html("h1", [#lecture – #S.title_word #semester], class: "exam-title")
      exam-html(
        "p",
        [#university #linebreak() #professor #linebreak() #exam-date],
        class: "exam-meta",
      )
    },
    class: "exam-front",
  )

  if solution {
    exam-html("h2", S.solution_page_title, class: "exam-solution-page-title")
    exam-html("p", strong(S.solution_notes_heading))
    exam-html(
      "ul",
      { for item in S.solution_instructions { exam-html("li", tx(item)) } },
      class: "exam-instructions",
    )
  } else {
    exam-html(
      "div",
      { for label in (S.last_name, S.first_name, S.student_id) { exam-html-field(label) } },
      class: "exam-fields",
    )
    exam-html(
      "ul",
      {
        for item in S.instructions {
          // Seitenzahl-Hinweis ist im HTML (ohne Seiten) nicht sinnvoll → auslassen
          if item != page-count-sentinel { exam-html("li", tx(item)) }
        }
      },
      class: "exam-instructions",
    )
    exam-html("p", strong(S.good_luck), class: "exam-goodluck")
    exam-html("h3", S.evaluation, class: "exam-eval-title")
    exam-grade-table()
  }
}

// ── Dokument-Template ──────────────────────────────────────────────────────────

// solution: false -> Studentenversion (Antworten versteckt)
// solution: true  -> Korrekturversion (Antworten sichtbar)
// lang: "de" | "en" -> Sprache der Template-Texte (R070.4)
#let exam-document(body, solution: false, lang: "de") = context {
  let S = translations.at(lang)

// R055: Lösungsmodus, R070.4: Sprache :  beide Schalter global setzen
  set-solution(solution)
  exam-lang.update(lang)

  if is-html-target() {
    // ── R070.1: Export als HTML mit erhaltener Struktur ──────────────────────
    exam-html-styles()
    exam-html-front-matter(S, solution)
    reset-question-counter()
    exam-html("main", body, class: "exam-body")
  } else {
    // ── PDF (Standard) ───────────────────────────────────────────────────────
    // Schrift & Absätze
    set text(font: exam-font, size: 11pt, lang: lang)
    set par(justify: true, leading: 0.65em)

    // R069: Formelnummerierung "(1)", "(2)", … für abgesetzte Gleichungen
    set math.equation(numbering: "(1)")

    // Seitenlayout
    set page(
      paper: "a4",
      margin: (top: 2.2cm, bottom: 2cm, left: 2cm, right: 2cm),
      header: running-header(S),
      footer: page-footer(S),
      numbering: "1",
      // R060: Wasserzeichen nur in der Musterlösung, auf jeder Seite
      background: if solution { exam-watermark(S) },
    )

    // Titelseite: Studentenversion vs. Musterlösung
    if solution {
      exam-solution-front-matter(S)
    } else {
      exam-front-matter(S)
    }
    pagebreak()

    // Aufgaben-Inhalt
    reset-question-counter()
    body
    // R006: Leere Zusatzseiten für Notizen/Extra-Antworten – nur in der
    // Studentenversion sinnvoll, die Musterlösung braucht sie nicht.
    if not solution {
      for _ in range(extra-empty-pages) {
        make-empty-box()
      }
    }
  }
}
