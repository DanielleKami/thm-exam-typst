#!/usr/bin/env bash
# CI / Linux / macOS — Typst-Klausuren bauen (ohne PowerShell).
#
# Baut immer:  den Selbsttest und die Beispielklausur (beides im Repository).
# Baut zusätzlich, falls vorhanden: die eigenen Klausur-Einstiegsdateien unter
# src/ — die liegen nur lokal, weil sie echte Aufgaben einbinden (.gitignore).
#
# Voraussetzung: typst im PATH (z. B. typst-community/setup-typst in Actions)
#                und Schriften in fonts/ (scripts/get-fonts.sh).

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/out"
mkdir -p "$OUT"

if ! command -v typst >/dev/null 2>&1; then
  echo "FEHLER: typst nicht im PATH. Version 0.14.x erforderlich." >&2
  exit 1
fi
echo "Typst: $(typst --version)"

if ! compgen -G "$ROOT/fonts/*.otf" >/dev/null; then
  echo "Schriften fehlen - hole sie ..."
  bash "$ROOT/scripts/get-fonts.sh"
fi

compile() {
  local entry="$1" output="$2"
  echo "-> $output"
  typst compile --features html \
    --root "$ROOT" --font-path "$ROOT/fonts" \
    "$ROOT/$entry" "$OUT/$output"
}

# Selbsttest zuerst: bricht ab, sobald ein Template-Modul nicht mehr
# kompiliert - auch code.typ, das sonst von keiner Klausur benutzt wird.
compile src/selftest.typ selftest.pdf

# Beispielklausur (öffentlich, neutrale Inhalte)
compile beispiel/klausur.typ    beispiel.pdf
compile beispiel/loesung.typ    beispiel-loesung.pdf
compile beispiel/klausur-en.typ beispiel-en.pdf
compile beispiel/klausur-fr.typ beispiel-fr.pdf

# Eigene Klausur, falls lokal vorhanden
for pair in "src/student.typ:exam.pdf" \
            "src/solution.typ:solution.pdf" \
            "src/student-en.typ:exam-en.pdf" \
            "src/solution-en.typ:solution-en.pdf" \
            "src/student-fr.typ:exam-fr.pdf" \
            "src/solution-fr.typ:solution-fr.pdf"; do
  entry="${pair%%:*}"
  output="${pair##*:}"
  if [[ -f "$ROOT/$entry" ]]; then
    compile "$entry" "$output"
  fi
done

echo "Fertig:"
ls -la "$OUT"/*.pdf 2>/dev/null || true
