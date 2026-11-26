# Nur englische PDFs (Uebersetzung + Kompilierung)
$ErrorActionPreference = "Stop"
& (Join-Path $PSScriptRoot "build.ps1") -EnOnly -Languages en
