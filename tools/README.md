# `tools/` — lokale Werkzeuge

Dieser Ordner ist im Repository **leer** (siehe `.gitignore`). Er nimmt
Binärdateien und Umgebungen auf, die mehrere hundert Megabyte groß sind und
die sich jederzeit neu beschaffen lassen:

| Inhalt | Beschaffen mit |
|--------|----------------|
| `typst/` — Typst-Binary für Windows | `.\install-typst.cmd` |
| `.venv/` — Python-Umgebung für die Offline-Übersetzung | `.\install-translate.cmd` |
| `models/` — Übersetzungsmodelle (Argos / CTranslate2) | `.\install-translate.cmd` |
| `just.exe` — optionaler Task-Runner | <https://github.com/casey/just> |

Unter Linux und macOS reicht ein `typst` im `PATH`; `scripts/ci-build.sh`
prüft das und bricht sonst mit einer Meldung ab.
