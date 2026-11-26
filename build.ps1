# R070.5 - Toolchain: erzeugt alle Ausgaben in out/
#   PDF:  exam.pdf, solution.pdf, exam-<lang>.pdf, solution-<lang>.pdf (je -Languages)
#   HTML: exam.html, solution.html, exam-html.css (Deutsch)
#   MD:   exam.md, solution.md (Deutsch)
#
# WICHTIG: Die deutschen PDFs werden ZUERST gebaut und sind unabhaengig von der
# Uebersetzung. Schlaegt die Offline-Uebersetzung fuer eine Sprache fehl, bricht
# NUR diese Sprache ab - die deutschen PDFs und bereits fertige andere Sprachen
# bleiben in out/ erhalten.
#
# Mehrsprachigkeit: -Languages steuert, in welche Sprachen zusaetzlich zu
# Deutsch uebersetzt und kompiliert wird (Standard: Englisch und Franzoesisch).
#   .\build.ps1                          -> DE + EN + FR
#   .\build.ps1 -Languages en,fr         -> DE + EN + FR
#   .\build.ps1 -Languages fr -DeOnly:$false -EnOnly   # nur DE + FR, kein EN
# Jede Sprache braucht einen [xx]-Block in src/i18n.toml (feste Texte) UND ein
# lokal installierte OPUS-MT-Modelle (.\install-opus.cmd).
#
# Performance: Uebersetzung wird pro Sprache uebersprungen, wenn *.<lang>.typ
# bereits aktuell sind (aelter als die deutsche Quelle waere der Fall zum Neubauen).

param(
    [switch]$SkipTranslate,    # Zielsprachen ohne neue Uebersetzung (nutzt vorhandene *.<lang>.typ)
    [switch]$ForceTranslate,   # alle Aufgaben neu uebersetzen
    [switch]$DeOnly,           # nur exam.pdf + solution.pdf
    [switch]$EnOnly,           # nur uebersetzte PDFs (kein Deutsch) - historischer Name, gilt fuer alle -Languages
    [switch]$PdfOnly,          # nur PDFs, kein HTML/Markdown
    [string[]]$Languages = @("en", "fr"),  # Zielsprachen zusaetzlich zu Deutsch
    [ValidateSet("opus", "translategemma", "argos")]
    [string]$TranslationBackend = "opus",
    [string]$TranslationModel = "translategemma:4b",
    [string]$BuildLanguage = "",
    [string]$BuildScope = ""
)

# Erlaubt die gut lesbare Just-Aufrufvariante: `just build de only`.
if ($BuildLanguage -or $BuildScope) {
  if ($BuildLanguage -ieq "all" -and $BuildScope -ieq "all") {
    # Standard-Build, keine Schalter noetig.
  } elseif ($BuildLanguage -ieq "de" -and $BuildScope -ieq "only") {
    $DeOnly = $true
    $PdfOnly = $true
  } else {
    throw "Unbekannter Build-Modus '$BuildLanguage $BuildScope'. Erlaubt: just build oder just build de only."
  }
}

$Root = $PSScriptRoot
$Typst = Join-Path $Root "tools\typst\typst-x86_64-pc-windows-msvc\typst.exe"
if (-not (Test-Path $Typst)) {
  $alt = Join-Path $Root "tools\typst\typst.exe"
  if (Test-Path $alt) { $Typst = $alt }
}
$Src = Join-Path $Root "src"
$Out = Join-Path $Root "out"

# --- Typst pruefen (ohne Typst geht gar nichts) ---
if (-not (Test-Path $Typst)) {
  Write-Host ""
  Write-Host "FEHLER: Typst nicht gefunden unter tools\typst\..." -ForegroundColor Red
  Write-Host "Einmalig installieren:  .\install-typst.cmd" -ForegroundColor Yellow
  exit 1
}

# --- out/ sicher anlegen ---
New-Item -ItemType Directory -Force -Path $Out | Out-Null

$produced = @()
$failed = @()
$producedPdf = @()
$failedPdf = @()
$producedExport = @()
$failedExport = @()

function Test-TranslationUpToDate([string]$Lang) {
  $aufgaben = Join-Path $Src "aufgaben"
  $contentLang = Join-Path $Src "content.$Lang.typ"
  if (-not (Test-Path $contentLang)) { return $false }

  # *.<beliebige-2-Buchstaben-Sprache>.typ ausschliessen, nicht nur *.$Lang.typ -
  # sonst wuerde z. B. beim FR-Check auch Q01.en.typ faelschlich als "Quelle"
  # durchgehen (siehe dieselbe Absicherung in tools/translate.py _is_source_typ).
  $sources = Get-ChildItem $aufgaben -Filter "*.typ" |
    Where-Object { $_.Name -notmatch '\.[a-z]{2}\.typ$' }
  if ($sources.Count -eq 0) { return $false }

  foreach ($src in $sources) {
    $translated = Join-Path $aufgaben ($src.BaseName + ".$Lang.typ")
    if (-not (Test-Path $translated)) { return $false }
    if ($src.LastWriteTimeUtc -gt (Get-Item $translated).LastWriteTimeUtc) { return $false }
  }

  $expectedHeader = '// AUTO-GENERATED'
  $contentLines = (Get-Content $contentLang)
  if ($contentLines.Count -lt 2 -or -not $contentLines[0].StartsWith($expectedHeader)) {
    return $false
  }

  $expected = @($contentLines[0], '')
  foreach ($src in ($sources | Sort-Object Name)) {
    $expected += '#include "aufgaben/' + $src.BaseName + ".$Lang.typ" + '"'
  }
  $actualLines = Get-Content $contentLang
  if ($actualLines.Count -ne $expected.Count) { return $false }
  for ($i = 0; $i -lt $expected.Count; $i++) {
    if ($actualLines[$i] -ne $expected[$i]) { return $false }
  }
  return $true
}

# Einstiegdateien student-<lang>.typ / solution-<lang>.typ existieren als
# committete Dateien fuer de/en; fuer jede weitere -Languages-Sprache werden
# sie hier bei Bedarf automatisch angelegt (immer derselbe 3-Zeilen-Aufbau
# wie student-en.typ / solution-en.typ - kein Grund, das von Hand zu pflegen).
function Ensure-EntryFile([string]$Lang, [bool]$Solution) {
  $suffix = if ($Solution) { "solution" } else { "student" }
  $path = Join-Path $Src "$suffix-$Lang.typ"
  if (Test-Path $path) { return }
  $kind = if ($Solution) { "Musterloesung" } else { "Studentenversion" }
  $solutionFlag = if ($Solution) { "true" } else { "false" }
  $content = @"
// $kind ($($Lang.ToUpper())) - AUTO-GENERATED von build.ps1, falls nicht vorhanden.
// Gleiches Muster wie student-en.typ / solution-en.typ.

#import "thm-exam.typ": exam-document

#show: exam-document.with(solution: $solutionFlag, lang: "$Lang")

#include "content.$Lang.typ"
"@
  Set-Content -Path $path -Value $content -Encoding UTF8
  Write-Host "Angelegt: src/$suffix-$Lang.typ"
}

function Register-BuildSuccess($OutputName, [switch]$Export) {
  $script:produced += $OutputName
  if ($Export) {
    $script:producedExport += $OutputName
  } else {
    $script:producedPdf += $OutputName
  }
}

function Register-BuildFailure($OutputName, [switch]$Export) {
  $script:failed += $OutputName
  if ($Export) {
    $script:failedExport += $OutputName
  } else {
    $script:failedPdf += $OutputName
  }
}

function Invoke-TypstCompileCore {
  param(
    [Parameter(Mandatory)][string]$InputRel,
    [Parameter(Mandatory)][string]$OutputName,
    [string]$CompileRoot = $Src,
    [switch]$Html
  )

  # Einheitliche Projektwurzel fuer PDF und HTML: exam-html-styles() liest
  # /assets/exam-html.css wurzel-absolut, deshalb muss --root immer $Root sein.
  $inputPath = Join-Path $Src (Split-Path $InputRel -Leaf)
  $compileRoot = $Root
  $outputPath = Join-Path $Out $OutputName

  if (-not (Test-Path $inputPath)) {
    Write-Warning "Einstiegdatei fehlt, uebersprungen: $InputRel"
    Register-BuildFailure $OutputName -Export:$Html
    return
  }

  $label = if ($Html) { " (HTML)" } else { "" }
  Write-Host "Kompiliere $InputRel -> out/$OutputName$label"
  # --font-path fonts: Source Sans 3 wie im LaTeX-Template. Ohne diesen Schalter
  # faellt Typst auf eine andere Schrift zurueck und die PDFs sind nicht vergleichbar.
  & $Typst compile --features html --root $compileRoot --font-path (Join-Path $Root "fonts") $inputPath $outputPath
  if ($LASTEXITCODE -ne 0 -or -not (Test-Path $outputPath)) {
    Write-Warning "Kompilierung fehlgeschlagen: $InputRel"
    Register-BuildFailure $OutputName -Export:$Html
  } else {
    Register-BuildSuccess $OutputName -Export:$Html
  }
}

function Invoke-TypstCompile($InputRel, $OutputName) {
  Invoke-TypstCompileCore $InputRel $OutputName
}

function Invoke-TypstHtmlCompile($InputRel, $OutputName) {
  Invoke-TypstCompileCore $InputRel $OutputName -Html
}

function Invoke-TypstCompileBatch {
  param(
    [Parameter(Mandatory)][array]$Jobs,
    [switch]$Html
  )
  foreach ($job in $Jobs) {
    Invoke-TypstCompileCore $job.InputRel $job.OutputName -Html:$Html
  }
}

function Invoke-HtmlToMarkdown($HtmlName, $MdName) {
  $htmlPath = Join-Path $Out $HtmlName
  $mdPath = Join-Path $Out $MdName
  if (-not (Test-Path $htmlPath)) {
    Write-Warning "HTML fehlt, uebersprungen: $HtmlName"
    Register-BuildFailure $MdName -Export
    return
  }
  Write-Host "Konvertiere out/$HtmlName -> out/$MdName"
  & $Py (Join-Path $Root "scripts\html-to-md.py") $htmlPath $mdPath
  if ($LASTEXITCODE -ne 0 -or -not (Test-Path $mdPath)) {
    Write-Warning "Markdown-Konvertierung fehlgeschlagen: $HtmlName"
    Register-BuildFailure $MdName -Export
  } else {
    Register-BuildSuccess $MdName -Export
  }
}

function Invoke-GermanExports {
  Write-Host "--- HTML + CSS ---"
  $cssSrc = Join-Path $Root "assets\exam-html.css"
  $cssOut = Join-Path $Out "exam-html.css"
  if (Test-Path $cssSrc) {
    Copy-Item -Force $cssSrc $cssOut
    if (-not ($producedExport -contains "exam-html.css")) {
      $script:produced += "exam-html.css"
      $script:producedExport += "exam-html.css"
    }
  } else {
    Write-Warning "CSS fehlt: assets\exam-html.css"
  }

  Invoke-TypstCompileBatch @(
    @{ InputRel = "src\student.typ"; OutputName = "exam.html" },
    @{ InputRel = "src\solution.typ"; OutputName = "solution.html" }
  ) -Html

  Write-Host "--- Markdown ---"
  $exportPython = $null
  $venvPy = Join-Path $Root "tools\.venv\Scripts\python.exe"
  if (Test-Path $venvPy) { $exportPython = $venvPy }
  if (-not $exportPython) {
    $pyCmd = Get-Command python -ErrorAction SilentlyContinue
    if ($pyCmd) { $exportPython = $pyCmd.Source }
  }
  if (-not $exportPython) {
    Write-Warning "Python nicht gefunden - Markdown wird uebersprungen."
    Write-Warning "  pip install beautifulsoup4"
    Register-BuildFailure "exam.md" -Export
    Register-BuildFailure "solution.md" -Export
    return
  }

  & $exportPython -c "import bs4" 2>$null
  if ($LASTEXITCODE -ne 0) {
    Write-Host "[pip] beautifulsoup4 installieren ..."
    & $exportPython -m pip install beautifulsoup4 -q
  }
  if ($LASTEXITCODE -ne 0) {
    Write-Warning "pip install beautifulsoup4 fehlgeschlagen - Markdown uebersprungen."
    Register-BuildFailure "exam.md" -Export
    Register-BuildFailure "solution.md" -Export
    return
  }

  $script:Py = $exportPython
  Invoke-HtmlToMarkdown "exam.html" "exam.md"
  Invoke-HtmlToMarkdown "solution.html" "solution.md"
}

$buildDe = -not $EnOnly
$buildEn = -not $DeOnly

# --- 1. Deutsche PDFs zuerst (immer unabhaengig von der Uebersetzung) ---
if ($buildDe) {
  Write-Host ""
  Write-Host "=== ETAPPE 1/3: DEUTSCHE PDFs (exam + solution) ===" -ForegroundColor Cyan
  Invoke-TypstCompileBatch @(
    @{ InputRel = "student.typ"; OutputName = "exam.pdf" },
    @{ InputRel = "solution.typ"; OutputName = "solution.pdf" }
  )
}

# --- 2. Danach die geparsten deutschen Exporte: HTML, CSS und Markdown ---
if ($buildDe -and -not $PdfOnly) {
  Write-Host ""
  Write-Host "=== ETAPPE 2/3: EXPORT (HTML + CSS + MARKDOWN) ===" -ForegroundColor Cyan
  Invoke-GermanExports
}

# --- 3. Ganz am Ende: Uebersetzungen und deren PDFs. Ein Fehler ist pro
#         Sprache nicht fatal; deutsche Ergebnisse bleiben erhalten. ---
if ($buildEn) {
  Write-Host ""
  Write-Host "=== ETAPPE 3/3: UEBERSETZUNGEN + PDFS ===" -ForegroundColor Cyan
  foreach ($lang in $Languages) {
    $langReady = $true
    $runTranslate = -not $SkipTranslate
    if ($runTranslate -and -not $ForceTranslate -and (Test-TranslationUpToDate $lang)) {
      Write-Host "--- Uebersetzung uebersprungen ($lang aktuell; -ForceTranslate zum Neu-Uebersetzen) ---"
      $runTranslate = $false
    }

    if ($runTranslate) {
      Write-Host "--- Offline-Uebersetzung (DE -> $lang) ---"
      try {
        $translateArgs = @(
          "-Languages", $lang,
          "-Backend", $TranslationBackend,
          "-Model", $TranslationModel
        )
        if ($ForceTranslate) { $translateArgs += "-Force" }
        & (Join-Path $Root "translate.ps1") @translateArgs
        if ($LASTEXITCODE -ne 0) { throw "translate.ps1 exit code $LASTEXITCODE" }
      } catch {
        $langReady = $false
        Write-Warning "Uebersetzung nach '$lang' fehlgeschlagen: $($_.Exception.Message)"
        Write-Warning "PDFs fuer '$lang' werden uebersprungen. Deutsche PDFs und andere Sprachen sind davon NICHT betroffen."
      }
    }

    $contentLang = Join-Path $Src "content.$lang.typ"
    if (-not (Test-Path $contentLang)) {
      $langReady = $false
      Write-Warning "content.$lang.typ fehlt - PDFs fuer '$lang' werden uebersprungen."
      Write-Warning "Erst Uebersetzung laufen lassen:  .\build.ps1 -Languages $lang   (ohne -SkipTranslate)"
    }

    if ($langReady) {
      Ensure-EntryFile $lang $false
      Ensure-EntryFile $lang $true
      Write-Host "--- $lang (offline uebersetzt) ---"
      Invoke-TypstCompileBatch @(
        @{ InputRel = "student-$lang.typ"; OutputName = "exam-$lang.pdf" },
        @{ InputRel = "solution-$lang.typ"; OutputName = "solution-$lang.pdf" }
      )
    }
  }
}

# --- Zusammenfassung ---
Write-Host ""
Write-Host "Fertig. Ordner: $Out"
if ($producedPdf.Count -gt 0) {
  Write-Host "Erzeugte PDFs:" -ForegroundColor Green
  foreach ($p in $producedPdf) { Write-Host "  $p" -ForegroundColor Green }
}
if (-not $PdfOnly -and $producedExport.Count -gt 0) {
  Write-Host "Erzeugte Exporte (HTML/CSS/Markdown):" -ForegroundColor Green
  foreach ($p in $producedExport) { Write-Host "  $p" -ForegroundColor Green }
}
if ($failedPdf.Count -gt 0) {
  Write-Host "PDFs nicht erzeugt:" -ForegroundColor Yellow
  foreach ($f in $failedPdf) { Write-Host "  $f" -ForegroundColor Yellow }
}
if (-not $PdfOnly -and $failedExport.Count -gt 0) {
  Write-Host "HTML/Markdown nicht erzeugt:" -ForegroundColor Yellow
  foreach ($f in $failedExport) { Write-Host "  $f" -ForegroundColor Yellow }
}
if ($producedPdf.Count -eq 0) {
  Write-Host "Es wurde KEIN PDF erzeugt - siehe Warnungen oben." -ForegroundColor Red
  exit 1
}
if (-not $PdfOnly -and $failedExport.Count -gt 0) {
  exit 1
}
