// Selbsttest des Templates – KEIN Klausurinhalt.
//
// Zweck: jede exportierte Template-Funktion mindestens einmal kompilieren.
// Ohne diese Datei wird z. B. src/code.typ (R049–R054) von keinem Build
// erfasst – ein Syntaxfehler dort fiele erst beim Einsatz in einer echten
// Klausur auf. `just check` bzw. scripts/ci-build.sh bauen diese Datei mit.
//
// Bauen:  just check      ->  out/selftest.pdf

#import "thm-exam.typ": exam-document
#import "questions.typ": (
  QUESTION, parts, part, subparts, subpart,
  num-list, roman-list, bullet-list, nested-list,
)
#import "aufgabentypen.typ": (
  fillin, fillins, choices, correct, checkboxes, true-false,
  answerbox, answerbox-row, exam-table, fillin-cell,
)
#import "code.typ": exam-code, exam-code-inline, exam-escape, exam-schema
#import "grafiken.typ": exam-image, exam-image-line, exam-images-row, mock-card, mock-bar
#import "loesung.typ": solution, sol, is-solution

// Lösungsmodus an, damit auch die Lösungszweige jeder Funktion kompiliert werden.
#show: exam-document.with(solution: true, lang: "de")

#QUESTION("Listen und Verschachtelung (R016–R019)")
#parts[
  #part(points: 1)[
    R016 – nummeriert:
    #num-list([eins], [zwei])

    R018 – römisch:
    #roman-list([eins], [zwei])

    R019 – Aufzählung:
    #bullet-list([alpha], [beta])

    R017 – fünf Ebenen 1. → (a) → i. → (1) → A.:
    #nested-list[
      + Ebene 1
        + Ebene 2
          + Ebene 3
            + Ebene 4
              + Ebene 5
    ]
  ]
  #part[
    R012 – Punkte je Verschachtelungsebene:
    #subparts[
      #subpart(points: 1.5)[Halbe Punkte, deutsch als 1,5 formatiert]
      #subpart(points: 2)[Ganze Punkte]
    ]
  ]
]

#QUESTION("Aufgabentypen (R020–R029)")
#parts[
  #part(points: 2)[
    R020/R021 – Lückentext:
    Der #fillin([Prototyp], width: 3cm) ist ein #fillin([Modell], width: 3cm).
    Drei leere Lücken: #fillins(3, width: 2cm)
  ]
  #part(points: 2)[
    R022/R023 – Einfachauswahl (○, vertikal):
    #choices([Kurzzeitgedächtnis], correct[Arbeitsgedächtnis], [Langzeitgedächtnis])

    R024 – horizontal:
    #choices([A], correct[B], [C], horizontal: true)

    R026 – Mehrfachauswahl (☐):
    #checkboxes(correct[Konsistenz], [Zufall], correct[Feedback])

    R025 – Richtig/Falsch:
    #true-false(answer: true)
  ]
  #part(points: 2)[
    R029 – leere Zeichenfläche (ohne Lösungstext):
    #answerbox(height: 2cm)

    R029 – Antwortbox mit Musterlösung:
    #answerbox(height: 2cm)[Erwartete Antwort]
  ]
  #part(points: 2)[
    R027/R028 – Vergleichstabelle mit Lücken:
    #exam-table(
      columns: (3cm, 4cm, 4cm),
      ([], [*Spalte A*], [*Spalte B*]),
      ([*Zeile 1*], fillin-cell([Antwort], vspace: 0.4cm), [fest]),
    )
  ]
]

#QUESTION("Code und Formatierung (R049–R054)")
#parts[
  #part(points: 2)[
    R049/R050 – Syntax-Highlighting:
    #exam-code("SELECT id, name FROM buch WHERE frei = 1;", lang: "sql")

    R051 – Lücken im Code (Array-Schreibweise mit Komma!):
    #exam-code(
      "<a href=\"___\" class=\"___\">Buch</a>",
      gaps: ("/books", "btn"),
      lang: "html",
    )

    R052 – Escape und Inline-Code:
    #exam-escape[\*kein Fettdruck\*] und #exam-code-inline("GET /api")
  ]
  #part(points: 2)[
    R054 – Datenbankschema als Referenz:
    #exam-schema(
      ([id], [INTEGER], [Primärschlüssel]),
      ([titel], [VARCHAR(120)], [Buchtitel]),
      caption: [Tabelle: Schema `buch`],
    )
  ]
]

#QUESTION("Grafiken (R036–R040)")
#parts[
  #part(points: 1)[
    R036–R039 – Bild mit Bildunterschrift:
    #exam-image("demo-marker.svg", height: 10mm, caption: [Abb. 1: Markierung])

    R040 – Label + Bild nebeneinander:
    #exam-image-line(
      ([*A*:], "demo-marker.svg", 4mm),
      ([*B*:], "demo-marker.svg", 8mm),
      gap: 2cm,
    )

    R040 – mehrere gleiche Bilder in einer Reihe:
    #exam-images-row("demo-marker.svg", "demo-marker.svg", height: 8mm, caption: [Abb. 2])
  ]
  #part(points: 1)[
    R055–R058 – Lösungsmodus:
    #sol[Inline-Lösung] · #is-solution()
    #solution[Blocklösung mit Titel]
    #solution(force: false)[Diese Zeile darf NIE erscheinen]
    #solution(title: none)[Blocklösung ohne Titel]
  ]
]

#QUESTION("Restliche Anforderungen (R030, R041, R069)")
#parts[
  #part(points: 1)[
    R030 – mehrere Zeichenflächen nebeneinander (Storyboard):
    #answerbox-row(3, height: 2cm)

    R030 – mit Musterlösung je Panel:
    #answerbox-row(([Schritt 1], [Schritt 2]), height: 2cm)
  ]
  #part(points: 1)[
    R041 – UI-Mockup-Bausteine (Karte + Leiste):
    #mock-bar[Titelleiste]
    #v(0.3em)
    #mock-card(width: 4cm, height: 2cm)[Login-Button]
  ]
  #part(points: 1)[
    R069 – Formelnummerierung:
    $ x = (-b plus.minus sqrt(b^2 - 4 a c)) / (2 a) $
  ]
]
// R060 – Wasserzeichen "MUSTERLÖSUNG": wird von exam-document gesetzt
// (solution: true oben) und erscheint auf jeder Seite dieses PDFs.
