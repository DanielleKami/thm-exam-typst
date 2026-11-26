#!/usr/bin/env bash
# Holt Source Sans 3 (SIL OFL 1.1) nach fonts/.
# Feste Version + SHA-256-Prüfung, damit jeder Build dieselbe Schrift bekommt.
set -euo pipefail

VERSION="3.052R"
SHA256="a4ebbdea20b08ccbd7bf3665a9462454eefdd01d9a6307129d3b3d4672981074"
URL="https://github.com/adobe-fonts/source-sans/releases/download/${VERSION}/OTF-source-sans-${VERSION}.zip"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FONTS="$ROOT/fonts"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$FONTS"
echo "Lade Source Sans 3 ${VERSION} ..."
curl -fsSL -o "$TMP/ss3.zip" "$URL"

echo "${SHA256}  $TMP/ss3.zip" | sha256sum -c - \
  || { echo "FEHLER: Prüfsumme stimmt nicht." >&2; exit 1; }

unzip -oq "$TMP/ss3.zip" -d "$TMP"
for f in Regular Bold It BoldIt; do
  cp "$TMP/OTF/SourceSans3-$f.otf" "$FONTS/"
done

echo "Fertig:"
ls -la "$FONTS"/*.otf
