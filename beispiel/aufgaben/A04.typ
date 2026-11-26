// Beispielklausur – Aufgabe 4
// Zeigt: mehrere Zeichenflächen nebeneinander (R030), UI-Bausteine (R041),
//        Bilder nebeneinander (R040), verschachtelte Nummerierung (R017).

#import "../../src/questions.typ": QUESTION, parts, part, nested-list
#import "../../src/aufgabentypen.typ": answerbox, answerbox-row
#import "../../src/grafiken.typ": (
  exam-image, exam-image-line, mock-card, mock-bar,
)

#QUESTION("Entwurf und Skizze")

#parts[
  #part(points: 6)[
    *Zeichnen Sie ein Storyboard* mit drei Bildern, das zeigt, wie eine
    Nutzerin ein ausgeliehenes Medium vormerkt und benachrichtigt wird.

    #answerbox-row(3, height: 4.2cm)
  ]

  #part(points: 2)[
    Der folgende Ablauf ist vorgegeben:

    #exam-image("demo-ablauf.svg", width: 90%, caption: [Abb. 2: Grobablauf])

    Die beiden Markierungen unterscheiden sich nur in der Größe:

    #exam-image-line(
      ([*A*:], "demo-marker.svg", 6mm),
      ([*B*:], "demo-marker.svg", 12mm),
      gap: 3cm,
    )

    Welche Markierung lässt sich schneller treffen? Begründen Sie.

    #answerbox(height: 3cm)[
      1P: B, weil das Ziel größer ist. 1P: Begründung über die Zielgröße
      (größeres Ziel → kürzere Zeigezeit).
    ]
  ]

  #part(points: 2)[
    Skizzieren Sie den Aufbau eines Fensters. Die Bausteine sind vorgegeben
    (R041 — direkt in Typst gezeichnet, ohne externes Bild):

    #mock-bar(height: 0.9cm)[Titelleiste]
    #v(0.3em)
    #grid(
      columns: (1fr, 1fr),
      column-gutter: 0.5em,
      mock-card(height: 2.2cm)[Navigation],
      mock-card(height: 2.2cm)[Inhalt],
    )

    Benennen Sie die Ebenen der folgenden Gliederung:

    #nested-list[
      + Fenster
        + Bereich
          + Element
            + Zustand
    ]
  ]
]
