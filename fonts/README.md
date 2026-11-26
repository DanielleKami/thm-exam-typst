# `fonts/` — Schriften

Das Template setzt **Source Sans 3** — dieselbe Familie, die das
LaTeX-Template über `\RequirePackage[default]{sourcesanspro}` verwendet.

Die OTF-Dateien liegen **nicht** im Repository. Sie werden mit einem Skript von
der offiziellen Adobe-Release geholt, auf eine feste Version gepinnt und per
SHA-256 geprüft:

```powershell
.\scripts\get-fonts.ps1     # Windows
```
```bash
bash scripts/get-fonts.sh   # Linux / macOS / CI
```

Danach liegen hier `SourceSans3-Regular.otf`, `-Bold.otf`, `-It.otf` und
`-BoldIt.otf`.

## Warum das wichtig ist

Jeder Build muss `--font-path fonts` übergeben. Ohne den Schalter — und ohne
systemweit installiertes Source Sans — setzt Typst das Dokument in einer
anderen Schrift. Die PDF sieht dann anders aus als die LaTeX-Referenz und ist
für einen Layout- oder Größenvergleich nicht verwendbar.

Prüfen, was tatsächlich eingebettet wurde:

```powershell
typst fonts --font-path fonts | Select-String "Source Sans"
```

## Lizenz

Source Sans 3 steht unter der **SIL Open Font License 1.1** und ist nicht Teil
der MIT-Lizenz dieses Repositorys. Quelle und Lizenztext:
<https://github.com/adobe-fonts/source-sans> (Release `3.052R`).
