// Beispielklausur – Aufgabe 2
// Zeigt: Multiple-Choice einfach/mehrfach (R022–R026), Richtig/Falsch (R025),
//        Unterpunkte mit eigenen Punkten (R012), Listen (R016–R019).

#import "../../src/questions.typ": (
  QUESTION, parts, part, subparts, subpart, num-list, bullet-list, roman-list,
)
#import "../../src/aufgabentypen.typ": choices, correct, checkboxes, true-false
#import "../../src/loesung.typ": sol

#QUESTION("Auswahlaufgaben")

#parts[
  #part[
    Beantworten Sie die folgenden Teilfragen. Die Punkte der Teilfragen
    ergeben die Punktzahl dieser Teilaufgabe (R012).

    #subparts[
      #subpart(points: 2)[
        Welche Aussage beschreibt eine *Nebenläufigkeit* am besten?
        #choices(
          [Zwei Aufgaben werden nacheinander ausgeführt.],
          correct[Zwei Aufgaben machen abwechselnd Fortschritt.],
          [Zwei Aufgaben benötigen zwingend zwei Prozessorkerne.],
        )
      ]

      #subpart(points: 3)[
        Welche der folgenden Eigenschaften gehören zu einer Transaktion?
        *(Mehrfachauswahl möglich.)*
        #checkboxes(
          correct[Atomarität],
          correct[Dauerhaftigkeit],
          [Rekursion],
          correct[Isolation],
        )
      ]

      #subpart(points: 1)[
        Ein Index beschleunigt grundsätzlich *jede* Art von Zugriff.
        #true-false(answer: false)
      ]
    ]
  ]

  #part(points: 2)[
    Ordnen Sie zu, indem Sie die Antwort horizontal ankreuzen:
    Welche Ebene ist für die Adressierung zuständig?
    #choices([Bitübertragung], correct[Vermittlung], [Sitzung], horizontal: true)
  ]

  #part(points: 2)[
    Nennen Sie drei Schritte in der richtigen Reihenfolge:

    #num-list(
      [Anforderungen erheben],
      [Entwurf erstellen],
      [Umsetzung und Test],
    )

    Beachten Sie dabei: #sol[Die Reihenfolge ist iterativ, nicht streng linear.]

    #bullet-list([Rückschritte sind erlaubt], [Jeder Schritt wird überprüft])

    #roman-list([Erhebung], [Entwurf], [Prüfung])
  ]
]
