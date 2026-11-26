# thm-exam-typst

Ein Klausur-Template für [Typst](https://typst.app) — als möglichst genauer
Nachbau des LaTeX-`exam`-Templates, das an der THM für Klausuren im Einsatz ist.

Typst hat bisher kein Gegenstück zur LaTeX-Klasse `exam`. Dieses Template
schließt die Lücke: automatische Punkteauswertung, Multiple-Choice,
Lückentexte, Musterlösung per Schalter, mehrsprachige Deckblätter sowie
HTML- und Markdown-Export.

Entstanden in der Praxisphase im Studiengang Informatik an der
[Technischen Hochschule Mittelhessen](https://www.thm.de).

---

## Auf einen Blick

```typst
#import "../src/thm-exam.typ": exam-document
#show: exam-document.with(solution: false, lang: "de")

#QUESTION("Grundbegriffe")

#parts[
  #part(points: 3)[
    Ein #fillin([Prototyp], width: 4cm) ist ein vorläufiges Modell.
  ]

  #part(points: 2)[
    Welche Aussage trifft zu?
    #choices([Falsch], correct[Richtig], [Auch falsch])
  ]
]
```

Daraus entsteht eine Klausur mit nummerierten Aufgaben, Teilfragen `(a)`,
Punkten im rechten Rand, einer automatisch gefüllten Punktetabelle auf dem
Deckblatt und Leerseiten am Ende. `solution: true` erzeugt aus derselben Quelle
die Musterlösung — die Lücke zeigt dann „Prototyp" in Grün, die richtige
Antwort ist angekreuzt.

## Schnellstart

```bash
git clone https://github.com/<DEIN-ACCOUNT>/thm-exam-typst.git
cd thm-exam-typst

bash scripts/get-fonts.sh     # Source Sans 3 holen (gepinnt, SHA-256-geprüft)
bash scripts/ci-build.sh      # Selbsttest + Beispielklausur -> out/
```

Unter Windows:

```powershell
.\scripts\get-fonts.ps1
.\install-typst.cmd           # einmalig, falls Typst noch fehlt
.\build.ps1
```

Oder direkt:

```bash
typst compile --features html --root . --font-path fonts \
    beispiel/klausur.typ out/beispiel.pdf
```

> **`--font-path fonts` ist nicht optional.** Ohne den Schalter setzt Typst das
> Dokument in einer anderen Schrift, und die PDF sieht nicht mehr aus wie die
> LaTeX-Vorlage. Siehe [`fonts/README.md`](fonts/README.md).

## Aufbau

```
src/              Template — hier steckt die Logik
  thm-exam.typ      Dokument, Deckblatt, Kopf-/Fußzeile, Leerseiten
  questions.typ     Aufgaben, Teilfragen, Punkte, Punktetabelle, Listen
  aufgabentypen.typ Lückentext, Multiple-Choice, Antwortboxen, Tabellen
  code.typ          Code-Blöcke, Lücken im Code, Schema-Tabellen
  grafiken.typ      Bilder, Bildreihen, UI-Bausteine für Mockups
  loesung.typ       Lösungsmodus (#solution, #sol)
  html-export.typ   HTML-Zweig aller Funktionen
  config.typ        Modul, Semester, Dozent, Farben  ← hier anpassen
  i18n.toml         Feste Texte in DE / EN / FR
  selftest.typ      Regressionstest über alle Module

beispiel/         Vollständige Beispielklausur (neutrale Inhalte)
  klausur.typ       Studentenversion
  loesung.typ       Musterlösung — gleicher Inhalt, Schalter umgelegt
  klausur-en.typ    Englische Fassung
  aufgaben/A01–A04  eine Datei je Aufgabe

scripts/          get-fonts, ci-build, HTML→Markdown, Benchmark
fonts/            Source Sans 3 (per Skript, nicht im Repository)
assets/           CSS für den HTML-Export
```

## Eigene Klausur schreiben

1. `src/config.typ` anpassen (Modul, Vorlesung, Semester, Datum, Dozent).
2. Einen Ordner wie `beispiel/` anlegen, eine Datei je Aufgabe.
3. In `klausur.typ` `solution: false`, in `loesung.typ` `solution: true` —
   beide binden dieselbe `inhalt.typ` ein. Es gibt keine zweite Quelle,
   die auseinanderlaufen könnte.

Punkte werden nie von Hand summiert: `#part(points: 3)` meldet die Punkte an,
der Aufgabentitel zeigt die Summe der Aufgabe, und die Punktetabelle auf dem
Deckblatt füllt sich selbst.

## Funktionsumfang

| Bereich | Was geht |
|---------|----------|
| **Punkte** | Punkte je Teilfrage und Unterpunkt, Summe je Aufgabe, Gesamtpunktzahl, Punktetabelle auf dem Deckblatt — alles automatisch |
| **Aufgabentypen** | Lückentext (einzeln und mehrfach), Multiple-Choice (einfach, mehrfach, horizontal), Richtig/Falsch, Checkboxen, Antwortboxen, Zeichenflächen nebeneinander, Tabellen mit Lücken |
| **Listen** | nummeriert, römisch, Aufzählung, fünf Verschachtelungsebenen `1. → (a) → i. → (1) → A.` |
| **Code** | Syntax-Highlighting, Lücken im Code, Escape-Sequenzen, Schema-Referenztabellen |
| **Grafiken** | PNG/JPG/PDF/SVG, Bildunterschriften, mehrere Bilder nebeneinander, UI-Bausteine für Mockups direkt in Typst |
| **Lösungsmodus** | ein globaler Schalter, pro Aufgabe übersteuerbar, Lösungen farbig, immer dieselbe Quelldatei |
| **Sprachen** | Deckblatt, Kopf-/Fußzeile, Hinweise und Punktetabelle in DE / EN / FR über `lang:` |
| **Export** | PDF, HTML mit semantischen Klassen, Markdown |
| **Mathematik** | vollständig über Typsts eigene Formelsyntax |

Den vollständigen Nachweis liefert [`src/selftest.typ`](src/selftest.typ) —
jede Funktion wird dort einmal aufgerufen. Der Selbsttest läuft bei jedem
CI-Build mit, damit kein Modul unbemerkt kaputtgeht.

## Warum Typst

Gemessen an derselben Klausur, gleicher Rechner:

| | LaTeX (`latexmk`) | Typst |
|---|---|---|
| Kompilierzeit | mehrere Sekunden, mehrere Durchläufe | unter einer Sekunde, ein Durchlauf |
| Spitzenspeicher | deutlich höher | ~57 MB |
| Installation | TeX-Distribution (GB) | eine Binärdatei (~45 MB) |

Rund die Hälfte der Typst-Laufzeit ist Prozessstart und Schriftenladen — der
Template-Code selbst kostet wenige Millisekunden. Die Messskripte liegen unter
[`scripts/`](scripts/); die Zahlen stammen aus der zugehörigen Praxisphasen-Arbeit.

## Was hier bewusst fehlt

Die Klausuren, mit denen das Template entwickelt und gegen die LaTeX-Vorlage
geprüft wurde, sind **nicht** Teil dieses Repositorys. Aufgabentexte,
Musterlösungen, Bewertungsschemata und Vorlesungsgrafiken gehören ihren
Urheberinnen und Urhebern, nicht diesem Projekt. `.gitignore` hält sie
draußen; wer das Template benutzt, legt seine Aufgaben lokal daneben.

Die Beispielklausur in `beispiel/` ist eigens dafür geschrieben und zeigt
jedes Feature.

## Mitwirken

Fehlerberichte und Vorschläge gern als Issue. Vor einem Pull Request bitte

```bash
bash scripts/ci-build.sh
```

laufen lassen — wenn der Selbsttest durchläuft, kompiliert jedes Modul.

## Lizenz und Herkunft

Der Code steht unter der [MIT-Lizenz](LICENSE).

Die Schriften in `fonts/` sind **nicht** Teil davon: Source Sans 3 steht unter
der SIL Open Font License 1.1 und wird beim Build von
[adobe-fonts/source-sans](https://github.com/adobe-fonts/source-sans) geholt.

Das Layout orientiert sich am LaTeX-Klausur-Template von
**Prof. Dr. Martin Weigel** (THM), das auf der LaTeX-Klasse
[`exam`](https://ctan.org/pkg/exam) aufbaut. Dieses Projekt ist ein
eigenständiger Typst-Nachbau, kein Fork davon.
