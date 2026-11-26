# Typst-Exam-Template — Anleitung für Dozenten

Kurzanleitung für Prof. Weigel und den Lehrstuhl: Repository klonen, PDFs bauen, optional Englisch.

**Repository:** `https://git.thm.de/int-lab/thm-exam-template-fuer-typst.git`

---

## Was ist das?

Ein Typst-Template für THM-Klausuren — funktional vergleichbar mit `thm-exam.cls` (LaTeX):

| Funktion | Ausgabe |
|----------|---------|
| Klausur (Studentenversion) | `out/exam.pdf` |
| Musterlösung | `out/solution.pdf` |
| Klausur auf Englisch | `out/exam-en.pdf` |
| Musterlösung auf Englisch | `out/solution-en.pdf` |
| HTML / Markdown (optional) | `out/exam.html`, `out/exam.md`, … |

Referenzklausur: **Interaktive Systeme** (WiSe 25/26), 9 Aufgaben, 100 Punkte.

---

## Schnellstart (3 Schritte)

### 1. Repository klonen

```bash
git clone https://git.thm.de/int-lab/thm-exam-template-fuer-typst.git
cd thm-exam-template-fuer-typst
```

### 2. Typst einmalig installieren

In **PowerShell** oder **cmd** (nicht Git Bash):

```powershell
.\install-typst.cmd
```

Lädt Typst 0.14.2 (~90 MB) nach `tools/typst/`. Nur einmal nötig.

### 3. Alles bauen

```powershell
.\tools\just.exe build
```

*(Falls `just` global installiert ist, reicht `just build`.)*

**Ergebnis in `out/`:**

- `exam.pdf`, `solution.pdf` — Deutsch
- `exam-en.pdf`, `solution-en.pdf` — Englisch
- `exam-fr.pdf`, `solution-fr.pdf` — Französisch
- `exam.html`, `solution.html`, `exam-html.css`, `exam.md`, `solution.md` — Export

Die Reihenfolge ist sichtbar: deutsche PDFs → HTML/CSS/Markdown → Übersetzungen und deren PDFs.

Der Build dauert typischerweise **~3 Sekunden**.

---

## Englisch — wie funktioniert das?

Die englische Version besteht aus **zwei Teilen**:

| Teil | Dateien | Wer pflegt das? |
|------|---------|-----------------|
| **Rahmen** (Titelseite, Kopf-/Fußzeile, „Solution:", Punktetabelle) | `src/i18n.toml` + `lang: "en"` in `student-en.typ` | Automatisch — kein Übersetzer nötig |
| **Aufgabentexte** | `src/aufgaben/Q01.en.typ`, … + `src/content.en.typ` | Im Repo **bereits enthalten** (Referenzklausur) |

### Fall A — Nur bauen, nichts ändern

Die englischen Aufgabendateien (`*.en.typ`) liegen **fertig im Repository**.
Sie brauchen **kein Python** und **kein Übersetzungstool**.

```powershell
.\install-typst.cmd
.\tools\just.exe build
```

→ Alle vier PDFs werden erzeugt.

### Fall B — Deutsche Aufgaben geändert, Englisch/Französisch aktualisieren

Wenn Sie z. B. `src/aufgaben/Q03.typ` bearbeiten, müssen die gewünschten Sprachversionen nachgezogen werden.

**Schritt 1 — Übersetzung einmalig einrichten:**

```powershell
.\install-opus.cmd
```

Lädt die direkten OPUS-MT-Modelle DE→EN und DE→FR und konvertiert sie nach
CTranslate2 INT8 (zusammen rund 152 MB). Danach läuft die Übersetzung auch bei
getrenntem Netzwerk; Klausurtexte verlassen den Rechner nicht.

**Schritt 2 — Übersetzung ausführen:**

```powershell
.\tools\just.exe translate-all
```

Aktualisiert nur geänderte Aufgaben → schreibt die englischen und französischen
Dateien neu. Das Modell erhält vollständige Sätze/Absätze, nicht einzelne Wörter.

**Schritt 3 — Bauen und committen:**

```powershell
.\tools\just.exe build
git add src/aufgaben/Q03.typ src/aufgaben/Q03.en.typ src/aufgaben/Q03.fr.typ src/content.en.typ src/content.fr.typ
git commit -m "Aufgabe 3 aktualisiert (DE + EN + FR)"
```

**Alternative:** Zieldateien von Hand bearbeiten — dann die Übersetzung überspringen.

### Kurzüberblick Übersetzung

```
Q01.typ (DE, Sie schreiben)
    ↓  just translate-all  (OPUS-MT/CTranslate2 INT8, Satzkontext)
Q01.en.typ + Q01.fr.typ (generiert oder manuell)
    ↓  build.ps1 -Languages en,fr
EN- und FR-PDFs
```

| Befehl | Wann? |
|--------|-------|
| `just build` | Standard — 6 PDFs + HTML/CSS/Markdown, in drei Etappen |
| `just build de only` | Nur `exam.pdf` und `solution.pdf` |
| `just build-de` | Kurzer Alias für den reinen deutschen PDF-Build |
| `just translate` | Nach Änderung an deutschen Aufgaben |
| `just translate-all` | Geänderte Aufgaben nach EN und FR |
| `just translate-force` | Alle Aufgaben neu nach EN und FR übersetzen |

---

## Eigene Klausur anlegen

| Schritt | Datei / Ordner |
|--------|----------------|
| Metadaten (Modul, Datum, Dozent) | `src/config.typ` |
| Neue Aufgabe (Deutsch) | `src/aufgaben/Q10.typ` |
| Aufgabe einbinden | `src/content.typ` — `#include "aufgaben/Q10.typ"` |
| Englisch (nach `just translate`) | `src/aufgaben/Q10.en.typ` + Eintrag in `content.en.typ` |
| Build | `just build` |
| Ergebnis | `out/exam.pdf`, `out/solution.pdf`, … |

**Editor:** VS Code / Cursor mit Extension **Tinymist** — Live-Vorschau der `.typ`-Dateien.
Workspace-Datei: `Exam.code-workspace` öffnen.

---

## PDFs ohne lokalen Build (GitLab CI)

Nach jedem Push baut die Pipeline automatisch PDFs.

1. GitLab → **CI/CD** → **Pipelines** → letzter grüner Lauf
2. **Job-Artifacts** herunterladen
3. Enthält `exam.pdf`, `solution.pdf`, `exam-en.pdf`, `solution-en.pdf`

Details: [`HOSTING.md`](HOSTING.md)

---

## Workflow für den Lehrstuhl

```
Git-Repo (zentral, THM GitLab)
    ↓
Dozent / HiWi klont → bearbeitet Aufgaben → just build
    ↓
Push → GitLab CI baut PDFs → Artifacts
```

Damit ist das Template **versioniert**, **teilbar** und **reproduzierbar** — ohne Docker oder TeX Live.

---

## Systemanforderungen

| Komponente | Pflicht? | Hinweis |
|------------|----------|---------|
| Windows + PowerShell/cmd | für lokalen Build | Git Bash für `.cmd`-Skripte ungeeignet |
| Typst 0.14.2 | ja | `install-typst.cmd` oder GitLab CI |
| `just` | empfohlen | `tools/just.exe` liegt im Repo |
| Python + OPUS-MT/CTranslate2 INT8 | nur bei **neuer** Übersetzung | `install-opus.cmd` — nicht nötig zum reinen Bauen |
| Docker / TeX Live | nein | |

---

## Häufige Fragen

**Warum fehlen `exam-en.pdf` / `solution-en.pdf`?**
→ `content.en.typ` oder `*.en.typ` fehlen, oder Build wurde mit `just build-de` gestartet. Mit dem mitgelieferten Repo: `just build` (nicht `build-de`).

**Viele Warnungen beim HTML-Export (`v was ignored`, `grid was ignored`)?**
→ Normal. Typst-HTML ist noch experimentell. Die **PDFs** sind davon nicht betroffen.

**`install-opus.cmd` schlägt in Git Bash fehl?**
→ In **PowerShell** oder in `cmd.exe` ausführen. Ollama ist dafür nicht erforderlich.

**Muss ich die übersetzten Dateien committen?**
→ Ja, empfohlen. Dann können die PDFs ohne lokales Modell gebaut werden (lokal und in CI).

---

## Hilfe & Dokumentation

- Entwickler-README: [`README.md`](README.md)
- Hosting / CI: [`HOSTING.md`](HOSTING.md)

Bei Fragen: Danielle Noelle Kami Teni · Betreuung Prof. Dr. Martin Weigel
