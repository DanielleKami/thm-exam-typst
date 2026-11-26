# R070.5 – Kompilieren über Toolchain (wie LaTeX-Klausur mit `just build`)
set windows-shell := ["powershell.exe", "-NoLogo", "-NoProfile", "-Command"]

SRC := "./src"
OUT := "./out"
TYPST := "./tools/typst/typst-x86_64-pc-windows-msvc/typst.exe"

[private]
@default:
    just --list

# Standardreihenfolge: DE-PDFs -> HTML/CSS/Markdown -> Uebersetzungen + PDFs.
# Ebenfalls erlaubt: `just build de only` fuer ausschliesslich zwei DE-PDFs.
build language="all" scope="all":
    powershell -NoProfile -ExecutionPolicy Bypass -File ./build.ps1 -BuildLanguage "{{language}}" -BuildScope "{{scope}}"

# Nur PDFs (ohne HTML/Markdown)
build-pdf:
    powershell -NoProfile -ExecutionPolicy Bypass -File ./build.ps1 -PdfOnly

# Nur Deutsch: exam.pdf + solution.pdf
build-de:
    powershell -NoProfile -ExecutionPolicy Bypass -File ./build.ps1 -DeOnly -PdfOnly

# Ausgeschriebener Alias fuer `just build-de`.
build-de-only:
    powershell -NoProfile -ExecutionPolicy Bypass -File ./build.ps1 -DeOnly -PdfOnly

# Schnelle Offline-Uebersetzung DE->EN mit lokalem OPUS-MT/CTranslate2 INT8
translate:
    powershell -NoProfile -ExecutionPolicy Bypass -File ./translate.ps1

# DE->EN und DE->FR in einem Lauf
translate-all:
    powershell -NoProfile -ExecutionPolicy Bypass -File ./translate.ps1 -Languages en,fr

# Alle Aufgaben neu nach EN und FR uebersetzen
translate-force:
    powershell -NoProfile -ExecutionPolicy Bypass -File ./translate.ps1 -Languages en,fr -Force

# Legacy-Setup (nicht installiert; OPUS ist der Standard)
install-translategemma:
    cmd /c install-translategemma.cmd

# Fast default offline translation models (DE->EN and DE->FR, INT8).
install-opus:
    cmd /c install-opus.cmd

# Legacy: kleines Argos-Modell (geringere Uebersetzungsqualitaet)
install-translate:
    cmd /c install-translate.cmd

# Tests der Typst-Maskierung und Offline-Integritaet
test-translate:
    powershell -NoProfile -ExecutionPolicy Bypass -Command "& './tools/.venv/Scripts/python.exe' -m unittest discover -s './tools/tests' -v"

# Nur Englisch: exam-en.pdf + solution-en.pdf (inkl. Uebersetzung)
build-en:
    powershell -NoProfile -ExecutionPolicy Bypass -File ./build-en.ps1

# Alias fuer build (PDF + HTML + Markdown)
build-all:
    powershell -NoProfile -ExecutionPolicy Bypass -File ./build.ps1

# Nur HTML + Markdown (ohne PDFs)
build-export:
    cmd /c build-md.cmd

# Schriften holen (Source Sans 3, gepinnt + SHA-256). Einmalig noetig.
get-fonts:
    powershell -NoProfile -ExecutionPolicy Bypass -File ./scripts/get-fonts.ps1

# Beispielklausur (im Repository enthalten) -> out/beispiel.pdf
beispiel:
    {{TYPST}} compile --features html --root . --font-path ./fonts ./beispiel/klausur.typ {{OUT}}/beispiel.pdf

# Musterloesung der Beispielklausur -> out/beispiel-loesung.pdf
beispiel-loesung:
    {{TYPST}} compile --features html --root . --font-path ./fonts ./beispiel/loesung.typ {{OUT}}/beispiel-loesung.pdf

# Nur Studentenversion (DE) - benoetigt die eigene Klausur unter src/
exam:
    {{TYPST}} compile --features html --root . --font-path ./fonts {{SRC}}/student.typ {{OUT}}/exam.pdf

# Nur Musterloesung (DE) - benoetigt die eigene Klausur unter src/
solution:
    {{TYPST}} compile --features html --root . --font-path ./fonts {{SRC}}/solution.typ {{OUT}}/solution.pdf

# out/ leeren
clean:
    powershell -NoProfile -Command "if (Test-Path '{{OUT}}') { Remove-Item -Recurse -Force '{{OUT}}/*' }"

# Markdown-Export (R070.2) – wie build-md.cmd, in just build bereits enthalten
build-md:
    cmd /c build-md.cmd

# Benchmark LaTeX vs Typst (IntSys)
benchmark:
    powershell -NoProfile -ExecutionPolicy Bypass -File ./scripts/benchmark-robust.ps1 -Runs 3 -Mode All

# Benchmark natif uniquement (Windows: Typst + MiKTeX)
benchmark-native:
    powershell -NoProfile -ExecutionPolicy Bypass -File ./scripts/benchmark-robust.ps1 -Runs 3 -Mode Native

# Benchmark Docker uniquement (images locales, reseau desactive)
benchmark-docker:
    powershell -NoProfile -ExecutionPolicy Bypass -File ./scripts/benchmark-robust.ps1 -Runs 3 -Mode Docker

# Selbsttest: kompiliert jede Template-Funktion einmal (auch sonst ungenutzte
# Module wie code.typ) -> out/selftest.pdf. Bricht mit Fehler ab, wenn ein
# Modul kaputt ist. Vor jedem Commit / vor "just build" sinnvoll.
check:
    powershell -NoProfile -ExecutionPolicy Bypass -Command "New-Item -ItemType Directory -Force -Path '{{OUT}}' | Out-Null; & '{{TYPST}}' compile --features html --root . --font-path fonts '{{SRC}}/selftest.typ' '{{OUT}}/selftest.pdf'"
