# thm-exam-typst

Ein Klausur-Template für [Typst](https://typst.app) — als möglichst genauer
Nachbau des LaTeX-`exam`-Templates, das an der THM für Klausuren im Einsatz ist.

Typst hat bisher kein Gegenstück zur LaTeX-Klasse `exam`. Dieses Template
schließt die Lücke: automatische Punkteauswertung, Multiple-Choice,
Lückentexte, Musterlösung per Schalter, HTML- und Markdown-Export — und eine
**Übersetzung der Klausur nach Englisch und Französisch, die vollständig
offline auf dem eigenen Rechner läuft**.

Entstanden in der Praxisphase im Studiengang Informatik an der
[Technischen Hochschule Mittelhessen](https://www.thm.de).

---

## Vorschau

![Deckblatt der Beispielklausur mit automatisch gefüllter Punktetabelle](docs/preview/deckblatt.png)

Punktetabelle, Gesamtsumme und die Seitenzahl im Hinweistext („Die Klausur
besitzt 8 Seiten") entstehen aus den Aufgaben selbst. Keine dieser Zahlen wird
von Hand gepflegt — wer eine Teilfrage einfügt oder streicht, muss nichts
nachrechnen.

![Dieselbe Seite als Klausur und als Musterlösung nebeneinander](docs/preview/klausur-vs-loesung.png)

Links `solution: false`, rechts `solution: true` — **dieselbe Quelldatei**.
Im Lösungsmodus sind die richtigen Antworten angekreuzt und grün, Lückentexte
gefüllt und die Seiten mit „MUSTERLÖSUNG" gekennzeichnet. Es gibt keine zweite
Datei, die beim Korrigieren aus dem Takt geraten könnte.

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
| **Sprachen** | Deckblatt, Kopf-/Fußzeile, Hinweise und Punktetabelle in DE / EN / FR über `lang:`; Aufgabentexte per Offline-Übersetzung ([eigener Abschnitt](#offline-übersetzung-ohne-cloud)) |
| **Export** | PDF, HTML mit semantischen Klassen, Markdown |
| **Mathematik** | vollständig über Typsts eigene Formelsyntax |

Den vollständigen Nachweis liefert [`src/selftest.typ`](src/selftest.typ) —
jede Funktion wird dort einmal aufgerufen. Der Selbsttest läuft bei jedem
CI-Build mit, damit kein Modul unbemerkt kaputtgeht.

## Offline-Übersetzung ohne Cloud

Klausuren an der THM werden häufig zweisprachig ausgegeben. Von Hand ist das
mühsam und fehleranfällig, und ein Cloud-Übersetzer kommt für eine noch nicht
geschriebene Klausur nicht in Frage: Aufgaben und Musterlösung dürfen den
Rechner nicht verlassen. Das Template löst das auf zwei Ebenen.

### Ebene 1 — Template-Texte

Deckblatt, Kopf- und Fußzeile, Prüfungshinweise und Punktetabelle stehen in
`src/i18n.toml`. Ein Schalter genügt:

```typst
#show: exam-document.with(solution: false, lang: "fr")
```

![Dasselbe Deckblatt in Deutsch, Englisch und Französisch](docs/preview/sprachen.png)

Alles außer dem Aufgabentext ist übersetzt — bis hin zum französischen
Leerzeichen vor dem Doppelpunkt („Nom :", „Total :"). Die Seitenzahl im
Hinweistext und die Punktetabelle werden pro Sprache neu berechnet.

### Ebene 2 — Aufgabentexte, lokal übersetzt

Die Aufgaben selbst übersetzt ein lokales Modell: **OPUS-MT DE→EN und DE→FR**,
ausgeführt mit **CTranslate2 in INT8**. Beide sind auf Satzübersetzung
spezialisiert, laufen auf einer normalen CPU und brauchen keine Grafikkarte.

```powershell
.\install-opus.cmd                  # einmalig, nur dieser Schritt braucht Internet
.\translate.ps1 -Languages en,fr    # erzeugt src/aufgaben/*.en.typ und *.fr.typ
.\build.ps1 -Languages en,fr        # PDFs in allen drei Sprachen
```

Das Entscheidende ist, **was nicht übersetzt wird**. Typst-Makros, Formeln,
Code-Blöcke, Maßangaben und Klammerstrukturen werden vor dem Modellaufruf
lokal geschützt und danach exakt wiederhergestellt; nur die
zusammenhängenden natürlichsprachlichen Phrasen dazwischen gehen durch das
Modell. Mehrzeilige Prosa wird vorher zu vollständigen Sätzen verbunden, damit
nicht Zeile für Zeile aus dem Zusammenhang gerissen übersetzt wird. Aus

```typst
#part(points: 3)[
  Ein #fillin([Prototyp], width: 4cm) ist ein vorläufiges Modell.
]
```

wird so eine englische Fassung, die `#part(points: 3)`, `#fillin(...)` und
`width: 4cm` unangetastet lässt.

### Dass es wirklich offline ist, lässt sich nachstellen

Nach dem einmaligen Setup liegt alles unter `tools/models`. `translate.ps1`
lädt zur Laufzeit nichts nach und kennt keinen Cloud-Fallback — fehlt ein
lokales Modell, bricht der Lauf ab, statt heimlich ins Netz zu gehen. Der
Abnahmetest dafür ist denkbar einfach: Netzwerk trennen,
`.\translate.ps1 -Languages en,fr -Force` ausführen, Ergebnis prüfen.

### Grenzen

Maschinelle Übersetzung ersetzt kein Korrektorat. Fachbegriffe, Negationen,
Punktwerte und Musterlösungen gehören vor der Freigabe zweisprachig
gegengelesen. Genau deshalb werden die erzeugten `*.en.typ` und `*.fr.typ`
bewusst versioniert: So ist bei jeder Neuübersetzung im Diff sichtbar, was
sich geändert hat. Details in
[`OFFLINE-UEBERSETZUNG.md`](OFFLINE-UEBERSETZUNG.md).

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
