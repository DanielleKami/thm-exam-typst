// Kategorie C + B (R014, R015, R011, R010, R007–R009): Fragen, Punkte, Tabelle

#import "config.typ": thm-red, translations, exam-lang
#import "html-export.typ": is-html-target, exam-html

#let exam-question = counter("exam-question")
#let exam-part = counter("exam-part")
#let exam-subpart = counter("exam-subpart")

// Aufgabensumme: nur Blattpunkte werden hier registriert
//   "Aufgabennummer" -> Summe aller Blätter dieser Aufgabe
#let exam-points = state("exam-points", (:))

// Summe je Teilfrage (R012): Schlüssel "q-p" -> Summe ihrer Unterpunkte
#let exam-part-points = state("exam-part-points", (:))

#let reset-question-counter() = {
  exam-question.update(0)
  exam-part.update(0)
  exam-subpart.update(0)
  exam-points.update((:))
  exam-part-points.update((:))
}

// ──R010: Anzeige der Summe ─────────────────────────────────────────────────

// Punktzahl sprachgerecht formatieren: 1,5 (de) bzw. 1.5 (en); 4.0 -> 4
#let fmt-points(n) = context {
  let s = str(n)
  if exam-lang.get() == "de" { s.replace(".", ",") } else { s }
}

// Anzeige „(1 Punkt)“ / „(15 Punkte)“ bzw. „(1 point)“ / „(15 points)“
#let question-points-label(total) = context {
  let S = translations.at(exam-lang.get())
  let word = if total == 1 { S.point_sg } else { S.point_pl }
  [ (#fmt-points(total) #word)]
}

// ── R014 + R010: Fragentitel mit automatischer, aufgabenbezogener Summe ──────

// newpage: steuert den Seitenumbruch vor Aufgabe 2+ (Standard: true).
//   #QUESTION("Titel", newpage: false) -> Aufgabe schließt fließend an die vorige an
// Das LaTeX-Original (thm-exam.cls) erzwingt ebenfalls einen Seitenumbruch vor
// jeder Aufgabe (per Seitenvergleich mit IntSys-WiSe2025.pdf verifiziert) -
// Standard true bildet das exakt nach. newpage: false bleibt als Option für
// Klausuren, die bewusst enger gesetzt werden sollen.
#let question(title, newpage: true) = {
  // Mutationen außerhalb von context: werden in Dokumentreihenfolge angewandt
  exam-question.step()
  exam-part.update(0)

  context {
    // get() sieht jetzt das vorausgegangene step() -> korrekte Nummer
    let num = exam-question.get().first()

    // Nur die Summe, die unter genau dieser Nummer registriert wurde
    let total = exam-points.final().at(str(num), default: 0)

    if is-html-target() {
      // R070.1: Fragentitel als <h2>
      exam-html(
        "h2",
        [#num #title#if total > 0 { question-points-label(total) }],
        class: "exam-question",
      )
    } else {
      // Jede Aufgabe ab Nr. 2 auf einer neuen Seite (abschaltbar, s. newpage:)
      if num > 1 and newpage {
        pagebreak()
      }

      block(
        breakable: false,
        above: 1.2em,
        below: 0.5em,
      )[
        #text(weight: "bold", size: 14pt)[
          #num
          #h(0.75em)
          #title
          #if total > 0 { question-points-label(total) }
        ]
      ]
    }
  }
}

#let QUESTION = question

// ── R015 + R011 + R012: Teilfragen (a),(b) und Unterpunkte i.,ii. ───────────

#let part-label(letter) = text(weight: "bold")[(#letter)]

#let part-points(n) = align(right)[(#fmt-points(n))]

// Punkte als Blatt in der Aufgabensumme registrieren
#let register-leaf(q, points) = exam-points.update(d => {
  let key = str(q)
  d.insert(key, d.at(key, default: 0) + points)
  d
})

// Teilfrage (a), (b), …
//   - mit points:  -> Blatt, zeigt eigene Punkte, zählt zur Aufgabensumme
//   - ohne points: -> Container, zeigt Summe seiner #subpart (R012)
#let part(body, points: none) = {
  exam-part.step()
  exam-subpart.update(0)

  context {
    let q = exam-question.get().first()
    let p = exam-part.get().first()
    let letter = numbering("a", p)
    let part-key = str(q) + "-" + str(p)

    // Blatt: eigene Punkte sofort zur Aufgabensumme
    if points != none {
      register-leaf(q, points)
    }

    // Anzuzeigende Punkte rechts:
    //   Blatt -> eigene Punkte; Container -> Summe der Unterpunkte (Vorausschau)
    let shown = if points != none {
      points
    } else {
      exam-part-points.final().at(part-key, default: 0)
    }

    if is-html-target() {
      exam-html(
        "div",
        {
          exam-html("span", [(#letter)], class: "exam-part-label")
          exam-html("span", body, class: "exam-part-body")
          if shown > 0 { exam-html("span", [(#shown)], class: "exam-part-points") }
        },
        class: "exam-part",
      )
    } else {
      v(0.45em)
      grid(
        columns: (2.1em, 1fr, 2.4em),
        column-gutter: (0.35em, 0.5em),
        align: (left + top, left, right + top),
        part-label(letter),
        body,
        if shown > 0 { part-points(shown) } else { [] },
      )
      v(0.4em)
    }
  }
}

// Unterpunkt i., ii., iii. … (immer ein Blatt mit eigenen Punkten – R012)
#let subpart(body, points: none) = {
  exam-subpart.step()

  context {
    let q = exam-question.get().first()
    let p = exam-part.get().first()
    let s = exam-subpart.get().first()
    let label = numbering("i.", s)
    let part-key = str(q) + "-" + str(p)

    if points != none {
      // zählt zur Aufgabensumme UND zur Summe der übergeordneten Teilfrage
      register-leaf(q, points)
      exam-part-points.update(d => {
        d.insert(part-key, d.at(part-key, default: 0) + points)
        d
      })
    }

    if is-html-target() {
      exam-html(
        "div",
        {
          exam-html("span", [#label], class: "exam-subpart-label")
          exam-html("span", body, class: "exam-subpart-body")
          if points != none { exam-html("span", [(#points)], class: "exam-part-points") }
        },
        class: "exam-subpart",
      )
    } else {
      v(0.35em)
      pad(left: 2.0em)[
        #grid(
          columns: (2.1em, 1fr, 2.4em),
          column-gutter: (0.35em, 0.5em),
          align: (left + top, left, right + top),
          label,
          body,
          if points != none { part-points(points) } else { [] },
        )
      ]
      v(0.3em)
    }
  }
}

// Strukturelle Wrapper (wie \begin{parts}/\begin{subparts})
#let parts(body) = body
#let subparts(body) = body

// ── R016 / R018 / R019: Listen ──────────────────────────────────────────────

// R016: Nummerierte Liste 1., 2., 3., …
#let num-list(..items) = enum(
  numbering: "1.",
  indent: 0.6em,
  spacing: 0.7em,
  ..items,
)

// R018: Römische Ziffern i., ii., iii., …
#let roman-list(..items) = enum(
  numbering: "i.",
  indent: 0.6em,
  spacing: 0.9em,
  ..items,
)

// R019: Aufzählung mit • (Bulletpoints)
#let bullet-list(..items) = list(
  marker: [•],
  indent: 0.6em,
  spacing: 0.7em,
  ..items,
)

// R017: Verschachtelungsebenen 1. → (a) → i. → (1) → A.
// Format je Ebene über die Verschachtelungstiefe (full: true liefert alle Ebenen).
#let nested-list-formats = ("1.", "(a)", "i.", "(1)", "A.")

#let nested-list(body) = {
  set enum(
    full: true,
    indent: 0.8em,
    numbering: (..nums) => {
      let values = nums.pos()
      let depth = values.len()
      let n = values.last()
      let fmt = nested-list-formats.at(
        calc.min(depth - 1, nested-list-formats.len() - 1),
      )
      numbering(fmt, n)
    },
  )
  body
}

// ── R007–R009: Auswertungstabelle (gradetable) ──────────────────────────────
// Liest per .final() die Endwerte: Anzahl Aufgaben + Punkte je Aufgabe.

#let exam-grade-table() = context {
  let S = translations.at(exam-lang.get())
  // Anzahl der Aufgaben (Endstand des Aufgabenzählers)
  let count = exam-question.final().first()
  let points = exam-points.final()

  if count == 0 {
    return none
  }

  let nums = range(1, count + 1)
  let per-question = nums.map(n => points.at(str(n), default: 0))
  let total = per-question.sum(default: 0)

  if is-html-target() {
    // HTML: kein align() in Zellen – sonst wird der Inhalt verworfen (wie bei Bildern)
    table(
      columns: (auto, ..nums.map(_ => 1fr), auto),
      align: (left + horizon, ..nums.map(_ => center + horizon), center + horizon),
      stroke: 0.5pt,
      inset: (x: 6pt, y: 6pt),
      [*#S.grade_question*],
      ..nums.map(n => text(fill: thm-red, weight: "bold")[#n]),
      [*#S.grade_sum*],
      [*#S.grade_points*],
      ..per-question.map(p => [#p]),
      [*#total*],
      [*#S.grade_result*],
      ..nums.map(_ => []),
      [],
    )
  } else {
    // PDF: Zellen mit align() für exakte Zentrierung
    let header-row = (
      [*#S.grade_question*],
      ..nums.map(n => align(center)[#text(fill: thm-red, weight: "bold")[#n]]),
      [*#S.grade_sum*],
    )
    let points-row = (
      [*#S.grade_points*],
      ..per-question.map(p => align(center)[#p]),
      align(center)[*#total*],
    )
    let result-row = (
      [*#S.grade_result*],
      ..nums.map(_ => []),
      [],
    )

    table(
      columns: (auto, ..nums.map(_ => 1fr), auto),
      align: (left + horizon, ..nums.map(_ => center + horizon), center + horizon),
      stroke: 0.5pt,
      inset: (x: 6pt, y: 6pt),
      ..header-row,
      ..points-row,
      ..result-row,
    )
  }
}
