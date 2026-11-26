# Baut die Beispielklausur unter Windows, ohne `just`.
#   .\build-beispiel.ps1
$ErrorActionPreference = "Stop"
$Root = $PSScriptRoot
$Out = Join-Path $Root "out"
New-Item -ItemType Directory -Force -Path $Out | Out-Null

$Typst = Join-Path $Root "tools\typst\typst-x86_64-pc-windows-msvc\typst.exe"
if (-not (Test-Path $Typst)) { $Typst = Join-Path $Root "tools\typst\typst.exe" }
if (-not (Test-Path $Typst)) { $Typst = "typst" }

if (-not (Get-ChildItem (Join-Path $Root "fonts") -Filter *.otf -ErrorAction SilentlyContinue)) {
    Write-Host "Schriften fehlen - hole sie ..."
    & (Join-Path $Root "scripts\get-fonts.ps1")
}

foreach ($job in @(
    @{ In = "src\selftest.typ";       Out = "selftest.pdf" },
    @{ In = "beispiel\klausur.typ";   Out = "beispiel.pdf" },
    @{ In = "beispiel\loesung.typ";   Out = "beispiel-loesung.pdf" },
    @{ In = "beispiel\klausur-en.typ";Out = "beispiel-en.pdf" }
)) {
    Write-Host ("-> " + $job.Out)
    & $Typst compile --features html --root $Root --font-path (Join-Path $Root "fonts") `
        (Join-Path $Root $job.In) (Join-Path $Out $job.Out)
    if ($LASTEXITCODE -ne 0) { throw ("Build fehlgeschlagen: " + $job.In) }
}
Write-Host "Fertig - PDFs liegen in out\" -ForegroundColor Green
