# `src/` – Quellcode des Templates

Kurzindex — Details in [`../../Doc/implementierung.md`](../../Doc/implementierung.md).

## Module (Template-Logik)

| Datei | Rolle | Anforderungen |
|-------|--------|---------------|
| `config.typ` | Modul, Semester, Farben, i18n-Hilfen | R003, R057, R070.4 |
| `thm-exam.typ` | Dokument-Layout, Titelseite, Kopf/Fuß | R001–R006, R007–R009 (Tabelle) |
| `questions.typ` | Fragen, Punkte, Listen, `exam-grade-table` | R007–R012, R014–R019 |
| `aufgabentypen.typ` | Lücken, MC, Antwortbox | R020–R026 |
| `loesung.typ` | Lösungsmodus `#solution`, `#sol` | R055–R059 |
| `code.typ` | Code-Bloecke, Luecken im Code, Schema-Tabelle | R049–R052, R054 |
| `grafiken.typ` | Bilder, Bildreihen, Bildunterschriften | R036–R040 |
| `html-export.typ` | HTML-Elemente, MC-Markup, eingebettetes CSS | R070.1, R070.3 |
| `i18n.toml` | Feste Texte DE/EN | R070.4 |
| `selftest.typ` | Selbsttest: kompiliert jede Template-Funktion (`just check`) | Beleg fuer R016–R019, R024–R026, R049–R054, R040 |

## Inhalt (Klausur)

| Datei | Rolle |
|-------|--------|
| `content.typ` | Verknüpft alle `aufgaben/*.typ` |
| `aufgaben/Q01.typ` … | Eine Datei pro Aufgabe |
| `student.typ` / `solution.typ` | Build-Einstieg DE (`just build`) |
| `student-en.typ` / `solution-en.typ` | Build-Einstieg EN |
| `main.typ` | Nur Editor-Dev (beliebige Schalter) |
| `selftest.typ` | Kein Klausurinhalt – Regressionstest des Templates |

## Schriften

Das Template setzt **Source Sans 3** (wie `sourcesanspro` im LaTeX-Template).
Die OTF-Dateien liegen in `../fonts/`; jeder Build muss `--font-path fonts`
uebergeben. Ohne den Schalter faellt Typst auf eine andere Schrift zurueck und
die PDFs sind nicht mit der LaTeX-Referenz vergleichbar.

## Abhängigkeiten

```
student.typ / solution.typ
    → thm-exam.typ → config.typ, questions.typ, loesung.typ
    → content.typ → aufgaben/*.typ → questions.typ, aufgabentypen.typ,
                                     grafiken.typ, loesung.typ

selftest.typ
    → thm-exam.typ + questions.typ + aufgabentypen.typ + code.typ
      + grafiken.typ + loesung.typ   (alle Module, damit nichts unbemerkt bricht)
```
