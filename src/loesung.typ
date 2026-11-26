// Kategorie H – Lösungsmodus (R055–R059)
// Der Dozent schreibt Frage UND Antwort zusammen. Dieser Schalter entscheidet,
// ob Antworten angezeigt (Korrekturversion) oder versteckt werden (Studentenversion).

#import "config.typ": solution-color, translations, exam-lang
#import "html-export.typ": is-html-target, exam-html

// R055/R059: globaler Schalter, im selben Dokument
#let exam-solution = state("exam-solution", false)

// Wird vom Template gesetzt: exam-document.with(solution: true/false)
#let set-solution(value) = exam-solution.update(value)

// R058: Hilfsmittel zum Lesen (in context) – auch für eigene Logik nutzbar
#let is-solution() = context { exam-solution.get() }

// ── R056/R057: Lösungsinhalt anzeigen/verstecken ────────────────────────────

// Block-Lösung (wie LaTeX \begin{solution}) mit Titel „Lösung:“
//   #solution[ ... ]                -> nur im Lösungsmodus, grün
//   #solution(force: true)[ ... ]   -> immer anzeigen (R058, pro Aufgabe)
//   #solution(force: false)[ ... ]  -> nie anzeigen
//   #solution(title: none)[ ... ]   -> ohne „Lösung:“-Titel
#let solution(
  body,
  color: solution-color,
  title: auto,
  force: none,
) = context {
  let show-it = if force != none { force } else { exam-solution.get() }
  if show-it {
    let head = if title == auto {
      [*#translations.at(exam-lang.get()).solution_title* ]
    } else if title == none {
      []
    } else {
      title
    }
    if is-html-target() {
      exam-html(
        "div",
        {
          if head != [] { exam-html("span", head, class: "exam-solution-title") }
          body
        },
        class: "exam-solution",
      )
    } else {
      block(
        above: 0.5em,
        below: 0.5em,
        fill: color.lighten(88%),
        inset: (x: 8pt, y: 6pt),
        radius: 2pt,
        width: 100%,
      )[
        #text(fill: color)[#head#body]
      ]
    }
  }
}

// Inline-Lösung (wie LaTeX \sol{...}) – im Fließtext, farbig, ohne Titel
//   … das #sol[Konzeptuelle Modell] rekonstruieren
#let sol(body, color: solution-color, force: none) = context {
  let show-it = if force != none { force } else { exam-solution.get() }
  if show-it {
    if is-html-target() {
      exam-html("span", body, class: "exam-sol")
    } else {
      text(fill: color)[#body]
    }
  }
}
