// Beispielklausur – Aufgabe 1
// Zeigt: Teilfragen mit Punkten (R011), Lückentext (R020/R021),
//        Bild mit Bildunterschrift (R036–R039), Antwortbox (R029).

#import "../../src/questions.typ": QUESTION, parts, part
#import "../../src/aufgabentypen.typ": fillin, fillins, answerbox
#import "../../src/grafiken.typ": exam-image
#import "../../src/loesung.typ": solution

#QUESTION("Grundbegriffe")

#parts[
  #part(points: 3)[
    Ergänzen Sie die Definition:
    Ein #fillin([Prototyp], width: 4cm) ist ein vorläufiges Modell eines
    Systems, das erstellt wird, um eine Annahme früh und günstig zu
    #fillin([überprüfen], width: 4cm).

    #solution[
      1P je richtig eingesetztem Begriff, 1P für eine sinngemäß gleichwertige
      Formulierung.
    ]
  ]

  #part(points: 2)[
    Tragen Sie die drei Schichten in der richtigen Reihenfolge ein
    (von außen nach innen): #fillins(3, width: 3cm)
  ]

  #part(points: 4)[
    Die folgende Abbildung zeigt den Entwurf einer Suchmaske.

    #exam-image(
      "demo-wireframe.svg",
      width: 62%,
      caption: [Abb. 1: Entwurf der Trefferliste],
    )

    Nennen Sie *zwei* Eigenschaften des Entwurfs, die das Auffinden eines
    Titels erleichtern, und begründen Sie Ihre Auswahl kurz.

    #answerbox(height: 5cm)[
      Je 1P für eine benannte Eigenschaft (z. B. Statusangabe je Titel,
      durchgehende Suchleiste, eindeutige Hauptaktion), je 1P für eine
      tragfähige Begründung.
    ]
  ]
]
