# `beispiel/` — Beispielklausur

Eine vollständige, frei erfundene Klausur, die jedes Feature des Templates
einmal zeigt. Sie ersetzt im Repository die echten Klausuren, mit denen das
Template entwickelt wurde — die bleiben aus urheberrechtlichen Gründen lokal
(siehe `.gitignore`).

| Datei | Inhalt |
|-------|--------|
| `klausur.typ` | Studentenversion (DE) → `out/beispiel.pdf` |
| `loesung.typ` | Musterlösung (DE) → `out/beispiel-loesung.pdf` |
| `klausur-en.typ` | Englisches Deckblatt → `out/beispiel-en.pdf` |
| `klausur-fr.typ` | Französisches Deckblatt → `out/beispiel-fr.pdf` |
| `inhalt.typ` | bindet die Aufgaben ein, wie `content.tex` im LaTeX-Template |
| `aufgaben/A01.typ` | Lückentext, Bild mit Bildunterschrift, Antwortbox |
| `aufgaben/A02.typ` | Multiple-Choice, Checkboxen, Richtig/Falsch, Listen |
| `aufgaben/A03.typ` | Code mit Lücken, Schema-Tabelle, Vergleichstabelle, Formeln |
| `aufgaben/A04.typ` | Zeichenflächen nebeneinander, UI-Bausteine, Bildreihen |

Bauen:

```bash
typst compile --features html --root . --font-path fonts \
    beispiel/klausur.typ out/beispiel.pdf
```

`klausur.typ` und `loesung.typ` binden **dieselbe** `inhalt.typ` ein. Der
einzige Unterschied ist `solution: false` bzw. `true`. Es gibt keine zweite
Quelldatei, die auseinanderlaufen könnte.

## Sprachen

`klausur.typ`, `klausur-en.typ` und `klausur-fr.typ` unterscheiden sich nur in
`lang:`. Übersetzt werden dadurch die **Template-Texte** aus `src/i18n.toml`
(Deckblatt, Kopf-/Fußzeile, Hinweise, Punktetabelle) — die Aufgabentexte
bleiben hier bewusst deutsch, damit der Unterschied sichtbar ist.

Für die Aufgabentexte gibt es die lokale Offline-Übersetzung
(`.\translate.ps1 -Languages en,fr`), siehe
[`../OFFLINE-UEBERSETZUNG.md`](../OFFLINE-UEBERSETZUNG.md).

## Deckblatt anpassen

Hochschule, Modul, Semester, Datum und Dozentenname stehen nicht hier, sondern
in [`../src/config.typ`](../src/config.typ). Die Beispielklausur erbt die
dortigen Werte — trag dort deine eigenen ein.
