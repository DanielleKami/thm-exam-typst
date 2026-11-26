// Kategorie G – Code & Formatierung (R049–R052, R054, E051)

#import "aufgabentypen.typ": exam-table
#import "config.typ": solution-color, exam-lang, translations
#import "loesung.typ": exam-solution

#let exam-code-font = ("Consolas", "Courier New", "DejaVu Sans Mono")
#let exam-code-gap-pattern = regex("_+")

// E051: Lücken (___) im Code nacheinander mit Lösungstexten füllen
#let fill-code-gaps(code, answers) = {
  // Ein einzelner String ist KEIN Array: ("x") == "x". Ohne diese Normalisierung
  // würde über die Einzelzeichen iteriert und die Lücken falsch gefüllt.
  let answers = if type(answers) == str { (answers,) } else { answers }
  let filled = code
  for answer in answers {
    if not filled.contains(exam-code-gap-pattern) {
      break
    }
    filled = filled.replace(exam-code-gap-pattern, str(answer), count: 1)
  }
  filled
}

// R049/R050: Code-Block mit Syntax-Highlighting (code = Quelltext als String).
//   #exam-code("public class Foo { }", lang: "java")
// E051 + R056: Lücken nur in der Studentenversion; Lösungsmodus füllt sie (grün):
//   #exam-code("href=\"___\"", gaps: ("/books",), lang: "html")   // Komma = Array!
// Alternativ kompletter Lösungscode:
//   #exam-code(student-code, solution: full-solution-code, lang: "java")
#let exam-code(code, lang: none, solution: none, gaps: (), inset: 8pt) = context {
  let sol = exam-solution.get()
  let gap-answers = if type(gaps) == str { (gaps,) } else { gaps }
  let display = if sol and gap-answers.len() > 0 {
    fill-code-gaps(code, gap-answers)
  } else if sol and solution != none {
    solution
  } else {
    code
  }
  let highlight = sol and (gap-answers.len() > 0 or solution != none)

  block(
    width: 100%,
    fill: rgb(245, 245, 245),
    stroke: 0.5pt,
    radius: 2pt,
    inset: inset,
    above: 0.5em,
    below: 0.6em,
  )[
    #set text(font: exam-code-font, size: 9.5pt)
    #if highlight {
      text(fill: solution-color)[#raw(display, block: true, lang: lang)]
    } else {
      raw(display, block: true, lang: lang)
    }
  ]
}

// Inline-Code im Fließtext (R052).
//   #exam-code-inline("GET")   oder   #exam-code-inline[levelUp()]
#let exam-code-inline(code, lang: none) = box(baseline: 0.2em)[
  #text(font: exam-code-font, size: 0.92em)[
    #if type(code) == str {
      raw(code, lang: lang)
    } else {
      code
    }
  ]
]

// R052: Literal-Sonderzeichen (z. B. \*bold\*).
#let exam-escape(body) = exam-code-inline(body)

// R054: Datenbankschema als Referenztabelle (Spaltenköpfe über i18n.toml / R070.4).
#let exam-schema(..rows, caption: none) = context {
  let S = translations.at(exam-lang.get())
  let body = exam-table(
    columns: (auto, auto, 1fr),
    (
      [*#S.schema_col*], [*#S.schema_type*], [*#S.schema_desc*],
    ),
    ..rows,
  )
  if caption != none {
    block(above: 0.5em, below: 0.6em)[
      #body
      #align(center + horizon)[#text(size: 9.5pt)[#caption]]
    ]
  } else {
    body
  }
}
