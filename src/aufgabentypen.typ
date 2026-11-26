// Kategorie D – Aufgabentypen
// R020: Lückentext mit Platzhalter   R021: mehrere Lücken in einem Satz
// Mit Lösungsmodus: die übergebene Antwort wird nur in der Korrekturversion gezeigt.

#import "config.typ": solution-color, translations, exam-lang
#import "loesung.typ": exam-solution
#import "html-export.typ": (
  is-html-target, exam-html, html-choices-list, html-choice-marker-symbol,
  opt-body, opt-correct,
)

// Eine Lücke: unterstrichener Leerraum, inline auf der Grundlinie.
//   #fillin()                       -> leere Lücke (Standardbreite)
//   #fillin(width: 5cm)             -> eigene Breite
//   #fillin([Antwort])              -> Studentenversion: leer; Lösungsmodus: Antwort grün
#let fillin-box(width, body) = box(
  width: width,
  baseline: 0.2em,
  inset: (bottom: 0.2em),
  stroke: (bottom: 0.6pt + black),
)[#body]

#let fillin(..args, width: 4cm) = context {
  let answer = args.pos().at(0, default: none)
  let filled = exam-solution.get() and answer != none
  if is-html-target() {
    exam-html(
      "span",
      if filled { answer } else { [] },
      class: if filled { "exam-fillin exam-fillin-filled" } else { "exam-fillin" },
    )
  } else if filled {
    fillin-box(
      width,
      align(center + horizon, text(fill: solution-color)[#answer]),
    )
  } else {
    fillin-box(width, [])
  }
}

// R021: bequemer Helfer für mehrere Lücken hintereinander in einem Satz.
//   #fillins(2)              -> zwei Standard-Lücken mit kleinem Abstand
//   #fillins(3, width: 3cm)  -> drei Lücken fester Breite
#let fillins(count, width: 4cm, gap: 0.4em) = {
  for i in range(count) {
    fillin(width: width)
    if i < count - 1 { h(gap) }
  }
}

// ── R022–R026: Multiple-Choice / Richtig-Falsch / Checkboxen ─────────────────

// Leere Auswahlsymbole (gezeichnet, schriftunabhängig, inline an der Grundlinie).
#let mc-circle = box(baseline: 0.2em, circle(radius: 0.33em, stroke: 0.6pt))
#let mc-square = box(baseline: 0.18em, rect(width: 0.66em, height: 0.66em, stroke: 0.6pt))

// Markierte Symbole für den Lösungsmodus (R057): ausgefüllt / abgehakt.
#let mc-circle-correct = box(
  baseline: 0.2em,
  circle(radius: 0.33em, stroke: 0.6pt + solution-color)[
    #place(center + horizon, circle(radius: 0.16em, fill: solution-color))
  ],
)
#let mc-square-correct = box(
  baseline: 0.18em,
  rect(width: 0.66em, height: 0.66em, stroke: 0.6pt + solution-color)[
    #place(center + horizon, text(fill: solution-color, weight: "bold", size: 0.7em)[✓])
  ],
)

// Richtige Option markieren: der Dozent schreibt z. B. #correct[Kurzzeitgedächtnis]
#let correct(body) = (exam-correct: true, body: body)

// Hilfen opt-body / opt-correct kommen aus html-export.typ (dort einmal definiert),
// damit PDF- und HTML-Zweig garantiert dieselbe Logik verwenden.

// Eine Option: Symbol + Text (Symbol oben an erster Zeile ausgerichtet)
#let choice-row(marker, body) = grid(
  columns: (1.4em, 1fr),
  column-gutter: 0.5em,
  align: (left + top, left + top),
  marker, body,
)

// Wählt das Symbol je nach Modus und Korrektheit
#let pick-marker(is-correct, multi, sol) = {
  if sol and is-correct {
    if multi { mc-square-correct } else { mc-circle-correct }
  } else {
    if multi { mc-square } else { mc-circle }
  }
}

// Antwortmöglichkeiten.
//   #choices([A], #correct[B], [C])          -> ○ Einfachauswahl, vertikal (R022–R024)
//   #choices([A], #correct[B], multi: true)  -> ☐ Mehrfachauswahl (R026)
//   #choices(..., horizontal: true)          -> nebeneinander (R024)
// Richtige Optionen werden nur im Lösungsmodus markiert (R056/R057).
#let choices(..opts, multi: false, horizontal: false, gap: 0.9em) = context {
  let sol = exam-solution.get()
  let items = opts.pos()
  if is-html-target() {
    html-choices-list(items, multi, horizontal, sol)
  } else if horizontal {
    items.map(o => {
      let m = pick-marker(opt-correct(o), multi, sol)
      let b = opt-body(o)
      let b = if sol and opt-correct(o) { text(fill: solution-color)[#b] } else { b }
      // kein zusaetzliches box(): das verschoebe die Grundlinie der ganzen Zeile
      [#m#h(0.4em)#b]
    }).join(h(2.2em))
  } else {
    stack(
      dir: ttb,
      spacing: gap,
      ..items.map(o => {
        let m = pick-marker(opt-correct(o), multi, sol)
        let b = opt-body(o)
        let b = if sol and opt-correct(o) { text(fill: solution-color)[#b] } else { b }
        choice-row(m, b)
      }),
    )
  }
}

// R026: Mehrfachauswahl mit Checkboxen ☐ (Alias für choices(multi: true))
#let checkboxes(..opts) = choices(..opts.pos(), multi: true)

// Antwortbox mit Schreibplatz (wie LaTeX \begin{solutionbox}).
//   #answerbox(height: 5cm)                  -> leere Box zum Hineinschreiben
//   #answerbox(height: 5cm)[Lösungstext]     -> Lösungsmodus: Antwort grün in der Box
//   #answerbox([Lösungstext], height: 5cm)   -> gleiches Verhalten (positional)
// body ist optional: ohne Argument entsteht eine leere Zeichen-/Schreibfläche.
#let answerbox(..args, height: 4cm) = context {
  let content = args.pos().at(0, default: none)
  let show-answer = exam-solution.get() and content != none
  if is-html-target() {
    exam-html(
      "div",
      if show-answer { content } else { [] },
      class: "exam-answerbox",
    )
  } else {
    block(
      width: 100%,
      height: height,
      stroke: 0.5pt,
      inset: 8pt,
      radius: 2pt,
      above: 0.6em,
      below: 0.6em,
      breakable: false,
    )[
      #if show-answer {
        text(fill: solution-color)[#content]
      }
    ]
  }
}

// R030: Mehrere Zeichenflächen nebeneinander (z. B. 3 Storyboard-Panels).
//   #answerbox-row(3, height: 3cm)                        -> drei leere Panels
//   #answerbox-row(([Panel 1], [Panel 2]), height: 3cm)    -> mit Musterlösung je Panel
#let answerbox-row(content, height: 4cm, gap: 0.4em) = context {
  let items = if type(content) == int { range(content).map(_ => none) } else { content }
  if is-html-target() {
    exam-html(
      "div",
      { for item in items { answerbox(item, height: height) } },
      class: "exam-answerbox-row",
    )
  } else {
    grid(
      columns: items.len(),
      column-gutter: gap,
      ..items.map(item => answerbox(item, height: height)),
    )
  }
}

// R025: Richtig/Falsch – Label direkt neben dem Kreis, beide in einer Zeile.
//   #true-false()                 -> beide leer (Labels je nach Sprache, R070.4)
//   #true-false(answer: true)     -> Lösungsmodus markiert „Richtig“
//   #true-false(answer: false)    -> Lösungsmodus markiert „Falsch“
//   #true-false(true-label: [Ja], false-label: [Nein])  -> eigene Labels
// auto = Standardtext aus i18n.toml, schaltet automatisch DE/EN um.
// ── R027: Tabellen mit Lücken ─────────────────────────────────────────────────

// Lücke in einer Tabellenzelle (mit Abstand nach oben, wie LaTeX \vspace + \fillin).
//   #fillin-cell([Semi-Strukturiertes Interview])
//   #fillin-cell([Antwort], width: 3cm, vspace: 0.5cm)
// width: 100% → Linie nur innerhalb der Tabellenzelle (nicht 4cm fest, das überlappt)
#let fillin-cell(..args, width: 100%, vspace: 1cm) = {
  let answer = args.pos().at(0, default: none)
  block(width: 100%, breakable: false)[
    #v(vspace)
    #fillin(answer, width: width)
  ]
}

// Einfache / mehrspaltige Tabelle (R027). Jede Zeile = Array mit Zelleninhalt.
// Zellen können Text, #fillin, #fillin-cell(…) oder [] sein.
//   #exam-table(
//     columns: (2cm, 4cm, 4cm, 4cm),
//     ([], [*Spalte A*], [#fillin-cell([…])], [*Spalte C*]),
//     ([*Fragen*], [#fillin-cell([…])], [Frei], [Frei]),
//   )
#let exam-table(
  columns: (2cm, 4cm, 4cm, 4cm),
  ..rows,
  centered: true,
  inset: 8pt,
  stroke: 0.5pt,
  row-align: left + top,
) = {
  let ncols = columns.len()
  let cells = ()
  for row in rows.pos() {
    assert(
      row.len() == ncols,
      message: "exam-table: jede Zeile braucht " + str(ncols) + " Zellen, hat " + str(row.len()),
    )
    for cell in row {
      cells.push(cell)
    }
  }
  let t = table(
    columns: columns,
    align: (..range(ncols).map(_ => row-align)),
    stroke: stroke,
    inset: inset,
    ..cells,
  )
  // Im HTML-Export den align-Wrapper weglassen (align verwirft dort seinen Inhalt)
  context {
    if is-html-target() {
      t
    } else if centered {
      align(center + horizon, t)
    } else {
      t
    }
  }
}

#let true-false(true-label: auto, false-label: auto, answer: none) = context {
  let S = translations.at(exam-lang.get())
  let t-label = if true-label == auto { S.tf_true } else { true-label }
  let f-label = if false-label == auto { S.tf_false } else { false-label }
  let sol = exam-solution.get()
  if is-html-target() {
    // R025 als semantische Auswahlliste (○/●) mit markierter Antwort im Lösungsmodus
    let t-correct = sol and answer == true
    let f-correct = sol and answer == false
    exam-html(
      "ul",
      {
        exam-html(
          "li",
          [#html-choice-marker-symbol(false, t-correct, sol) #t-label],
          class: if t-correct { "exam-choice exam-choice-correct" } else { "exam-choice" },
        )
        exam-html(
          "li",
          [#html-choice-marker-symbol(false, f-correct, sol) #f-label],
          class: if f-correct { "exam-choice exam-choice-correct" } else { "exam-choice" },
        )
      },
      class: "exam-choices exam-truefalse",
    )
  } else {
    let t-marker = pick-marker(sol and answer == true, false, sol)
    let f-marker = pick-marker(sol and answer == false, false, sol)
    [#t-marker #h(0.4em) #t-label #h(2.2em) #f-marker #h(0.4em) #f-label]
  }
}
