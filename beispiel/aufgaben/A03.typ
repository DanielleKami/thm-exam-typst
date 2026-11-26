// Beispielklausur – Aufgabe 3
// Zeigt: Code mit Syntax-Highlighting (R049/R050), Lücken im Code (R051),
//        Escape-Sequenzen (R052), Schema-Referenztabelle (R054),
//        Vergleichstabelle mit Lücken (R027/R028), Mathematik (R061–R068).

#import "../../src/questions.typ": QUESTION, parts, part
#import "../../src/aufgabentypen.typ": exam-table, fillin-cell, answerbox
#import "../../src/code.typ": exam-code, exam-code-inline, exam-escape, exam-schema

#QUESTION("Code, Tabellen und Formeln")

#parts[
  #part(points: 3)[
    Gegeben ist folgendes Schema:

    #exam-schema(
      ([id], [INTEGER], [Primärschlüssel]),
      ([titel], [VARCHAR(120)], [Titel des Mediums]),
      ([frei], [BOOLEAN], [1 = ausleihbar]),
      caption: [Tabelle 1: Relation `medium`],
    )

    Ergänzen Sie die Abfrage, die alle ausleihbaren Titel alphabetisch liefert:

    #exam-code(
      "SELECT titel
FROM medium
WHERE ___ = 1
ORDER BY ___;",
      gaps: ("frei", "titel"),
      lang: "sql",
    )
  ]

  #part(points: 3)[
    Vervollständigen Sie die Gegenüberstellung:

    #exam-table(
      columns: (3cm, 4.2cm, 4.2cm),
      ([], [*Stapel (Stack)*], [*Schlange (Queue)*]),
      ([*Prinzip*], fillin-cell([LIFO], vspace: 0.5cm), [FIFO]),
      ([*Einfügen*], [push], fillin-cell([enqueue], vspace: 0.5cm)),
    )
  ]

  #part(points: 2)[
    Die mittlere Suchdauer im balancierten Baum wächst mit
    $O(log_2 n)$. Für $n = 1024$ ergibt das

    $ log_2 1024 = 10 $

    Vergleichsoperatoren schreibt man in Markdown mit einem vorangestellten
    Backslash, etwa #exam-escape[\*nicht fett\*]; eine HTTP-Anfrage beginnt mit
    #exam-code-inline("GET /api/medien").

    #answerbox(height: 3cm)[
      1P für den korrekten Wert 10, 1P für eine nachvollziehbare Begründung
      über die Baumhöhe.
    ]
  ]
]
