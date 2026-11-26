<#
.SYNOPSIS
    Holt Source Sans 3 (SIL OFL 1.1) nach fonts\.

.DESCRIPTION
    Feste Version und SHA-256-Pruefung, damit jeder Build dieselbe Schrift
    bekommt. Ohne diese Dateien setzt Typst das Dokument in einer anderen
    Schrift und die PDF ist nicht mit der LaTeX-Referenz vergleichbar.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\get-fonts.ps1
#>

param(
    [string]$Version = "3.052R",
    [string]$Sha256 = "a4ebbdea20b08ccbd7bf3665a9462454eefdd01d9a6307129d3b3d4672981074"
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Root  = Split-Path $PSScriptRoot -Parent
$Fonts = Join-Path $Root "fonts"
$Url   = "https://github.com/adobe-fonts/source-sans/releases/download/$Version/OTF-source-sans-$Version.zip"
$Tmp   = Join-Path ([System.IO.Path]::GetTempPath()) ("ss3-" + [guid]::NewGuid().Guid)

New-Item -ItemType Directory -Force -Path $Fonts, $Tmp | Out-Null
try {
    $zip = Join-Path $Tmp "ss3.zip"
    Write-Host "Lade Source Sans 3 $Version ..."
    Invoke-WebRequest -Uri $Url -OutFile $zip -UseBasicParsing

    $actual = (Get-FileHash -Path $zip -Algorithm SHA256).Hash.ToLower()
    if ($actual -ne $Sha256.ToLower()) {
        throw "Pruefsumme stimmt nicht.`n  erwartet: $Sha256`n  erhalten: $actual"
    }

    Expand-Archive -Path $zip -DestinationPath $Tmp -Force
    foreach ($f in @("Regular", "Bold", "It", "BoldIt")) {
        Copy-Item (Join-Path $Tmp "OTF\SourceSans3-$f.otf") $Fonts -Force
    }

    Write-Host "Fertig:" -ForegroundColor Green
    Get-ChildItem $Fonts -Filter *.otf | ForEach-Object { Write-Host ("  " + $_.Name) }
} finally {
    Remove-Item $Tmp -Recurse -Force -ErrorAction SilentlyContinue
}
