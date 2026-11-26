# Offline translation DE->EN/FR (R070.5) - task content only.
# Standard: OPUS-MT direct DE->EN/FR via CTranslate2 INT8, fully local.
# No remote URL and no cloud fallback are used at translation runtime.

param(
    [switch]$Force,
    [string[]]$Languages = @("en"),
    [ValidateSet("opus", "translategemma", "argos")]
    [string]$Backend = "opus",
    [string]$Model = "translategemma:4b"
)

$ErrorActionPreference = "Stop"
$Root = $PSScriptRoot
$Tools = Join-Path $Root "tools"
$VenvPython = Join-Path $Tools ".venv\Scripts\python.exe"
$TranslateScript = Join-Path $Tools "translate.py"
$PythonPrefix = @()

if (Test-Path $VenvPython) {
  $Python = $VenvPython
} elseif (Get-Command py -ErrorAction SilentlyContinue) {
  $Python = (Get-Command py).Source
  $PythonPrefix = @("-3")
} elseif (Get-Command python -ErrorAction SilentlyContinue) {
  $Python = (Get-Command python).Source
} else {
  throw "Python 3 wurde nicht gefunden."
}

if (-not (Test-Path $TranslateScript)) {
  throw "translate.py not found: $TranslateScript"
}

foreach ($lang in $Languages) {
  & $Python @PythonPrefix $TranslateScript --check-model --lang $lang --backend $Backend --model $Model
  if ($LASTEXITCODE -ne 0) {
    if ($Backend -eq "opus") {
      throw @"
Das lokale OPUS-MT-Modell fuer de->$lang ist nicht bereit.
Einmaliges Setup mit Internet:  .\install-opus.cmd
Danach arbeitet die Uebersetzung vollstaendig offline.
"@
    }
    if ($Backend -eq "translategemma") {
      throw @"
Das lokale Modell '$Model' ist nicht bereit.
Einmaliges Setup mit Internet:  .\install-translategemma.cmd
Danach kann die Uebersetzung mit getrenntem Netzwerk vollstaendig offline laufen.
"@
    }
    throw "Legacy-Argos-Modell de->$lang fehlt. Setup: .\install-translate.cmd $lang"
  }

  $backendLabel = if ($Backend -eq "opus") { "OPUS-MT / CTranslate2 INT8" } else { "$Backend / $Model" }
  Write-Host "Offline translation ($backendLabel) -> *.$lang.typ + content.$lang.typ"
  $translateArgs = @(
    $TranslateScript,
    "--batch",
    "--lang", $lang,
    "--backend", $Backend,
    "--model", $Model,
    "--src-root", (Join-Path $Root "src")
  )
  if ($Force) { $translateArgs += "--force" }
  & $Python @PythonPrefix @translateArgs
  if ($LASTEXITCODE -ne 0) {
    throw "Translation nach '$lang' failed."
  }
}
Write-Host "Translation done ($($Languages -join ', ')); runtime stayed local."
