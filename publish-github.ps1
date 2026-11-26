<#
.SYNOPSIS
    Veroeffentlicht dieses Verzeichnis als GitHub-Repository.

.DESCRIPTION
    Legt ein Git-Repository an (falls noch keines da ist), prueft VOR dem
    Commit, dass keine Klausurinhalte, Werkzeuge oder Build-Ausgaben
    mitgehen, und schiebt alles zu GitHub.

    Ohne -Apply laeuft nur die Vorschau: es wird nichts committet und nichts
    hochgeladen.

.PARAMETER Name
    Name des Repositorys auf GitHub. Standard: thm-exam-typst

.PARAMETER Private
    Repository privat anlegen statt oeffentlich.

.PARAMETER Apply
    Tatsaechlich committen und pushen.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\publish-github.ps1
    powershell -ExecutionPolicy Bypass -File .\publish-github.ps1 -Apply
#>

param(
    [string]$Name = "thm-exam-typst",
    [switch]$Private,
    [switch]$Apply
)

$ErrorActionPreference = "Stop"
$Root = $PSScriptRoot
Set-Location $Root

function Fail($msg) { Write-Host "FEHLER: $msg" -ForegroundColor Red; exit 1 }
function Step($msg) { Write-Host ""; Write-Host "== $msg" -ForegroundColor Cyan }

# ── 1. Voraussetzungen ───────────────────────────────────────────────────────
Step "Voraussetzungen"
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Fail "git nicht gefunden. Installieren: https://git-scm.com/download/win"
}
Write-Host ("  git  : " + (git --version))

$gh = Get-Command gh -ErrorAction SilentlyContinue
if ($gh) {
    Write-Host ("  gh   : " + ((gh --version) -split "`n")[0])
} else {
    Write-Host "  gh   : nicht gefunden (Repository wird dann von Hand angelegt)" -ForegroundColor Yellow
}

if (-not (Test-Path (Join-Path $Root ".gitignore"))) {
    Fail "Keine .gitignore gefunden. Ohne sie wuerden Klausuren und ~450 MB Werkzeuge hochgeladen."
}

# ── 2. Repository vorbereiten ────────────────────────────────────────────────
Step "Git-Repository"
# git init legt nur .git an - es wird dabei nichts committet und nichts
# hochgeladen. Deshalb auch in der Vorschau, sonst kann git die Dateiliste
# gar nicht gegen die .gitignore pruefen.
if (-not (Test-Path (Join-Path $Root ".git"))) {
    Write-Host "  lege neues Repository an (nur lokal)"
    git init -q -b main
} else {
    Write-Host "  vorhandenes Repository wird benutzt"
}

if ($Apply) {
    if (-not (git config user.name))  { git config user.name  "Danielle Noelle Kami Teni" }
    if (-not (git config user.email)) {
        Write-Host "  Hinweis: git config user.email ist nicht gesetzt." -ForegroundColor Yellow
        $mail = Read-Host "  E-Mail fuer die Commits"
        git config user.email $mail
    }
}

# ── 3. Was wuerde hochgeladen? ───────────────────────────────────────────────
Step "Inhalt pruefen"
# Ohne Commit ermitteln, welche Dateien die .gitignore durchlaesst.
$tracked = @(git -c core.quotepath=false ls-files --cached --others --exclude-standard)
if ($tracked.Count -eq 0) { Fail "Keine Dateien gefunden." }

Write-Host ("  {0} Dateien werden veroeffentlicht" -f $tracked.Count)

# Sicherheitsnetz: nichts davon darf durchrutschen.
$verboten = @(
    @{ Muster = '^src/aufgaben/';        Grund = "echte Klausuraufgaben" },
    @{ Muster = '^src/(content|student|solution|main)';  Grund = "Einstiegsdateien der echten Klausur" },
    @{ Muster = '^src/images/(?!demo-|README)';          Grund = "fremde Bilder (Vorlesung/Screenshots)" },
    @{ Muster = '^tools/(?!README|requirements)';        Grund = "Werkzeuge, mehrere hundert MB" },
    @{ Muster = '^(out|dist|tmp)/';      Grund = "Build-Ausgaben" },
    @{ Muster = '\.venv/';               Grund = "Python-Umgebung" },
    @{ Muster = '__pycache__/';          Grund = "Python-Bytecode" }
)
$treffer = @()
foreach ($f in $tracked) {
    foreach ($v in $verboten) {
        if ($f -cmatch $v.Muster) { $treffer += [pscustomobject]@{ Datei = $f; Grund = $v.Grund } }
    }
}
if ($treffer.Count -gt 0) {
    Write-Host ""
    Write-Host "  Diese Dateien duerfen NICHT veroeffentlicht werden:" -ForegroundColor Red
    $treffer | ForEach-Object { Write-Host ("    {0}   ({1})" -f $_.Datei, $_.Grund) -ForegroundColor Red }
    Fail "Bitte .gitignore pruefen. Es wurde nichts committet."
}
Write-Host "  Sicherheitspruefung bestanden: keine Klausurinhalte, keine Werkzeuge." -ForegroundColor Green

# Grosse Dateien melden (GitHub warnt ab 50 MB, blockt ab 100 MB).
$gross = $tracked |
    Where-Object { Test-Path -LiteralPath $_ } |
    ForEach-Object { Get-Item -LiteralPath $_ } |
    Where-Object { $_.Length -gt 10MB }
if ($gross) {
    Write-Host "  Grosse Dateien:" -ForegroundColor Yellow
    $gross | ForEach-Object { Write-Host ("    {0,8:N1} MB  {1}" -f ($_.Length / 1MB), $_.Name) -ForegroundColor Yellow }
}

$gesamt = ($tracked | Where-Object { Test-Path -LiteralPath $_ } |
           ForEach-Object { (Get-Item -LiteralPath $_).Length } |
           Measure-Object -Sum).Sum
Write-Host ("  Gesamtgroesse: {0:N1} MB" -f ($gesamt / 1MB))

Write-Host ""
Write-Host "  Dateiliste:" -ForegroundColor DarkGray
$tracked | Sort-Object | ForEach-Object { Write-Host ("    " + $_) -ForegroundColor DarkGray }

# ── 4. Vorschau-Ende ─────────────────────────────────────────────────────────
if (-not $Apply) {
    Write-Host ""
    Write-Host "VORSCHAU - es wurde nichts committet und nichts hochgeladen." -ForegroundColor Green
    Write-Host "Wenn die Liste stimmt, erneut starten mit:" -ForegroundColor Green
    Write-Host "  powershell -ExecutionPolicy Bypass -File .\publish-github.ps1 -Apply"
    exit 0
}

# ── 5. Commit ────────────────────────────────────────────────────────────────
Step "Commit"
git add -A
if (git diff --cached --quiet) {
    Write-Host "  nichts Neues zu committen"
} else {
    git commit -q -m "Typst-Klausur-Template: Nachbau des LaTeX-exam-Templates

Automatische Punkteauswertung, Multiple-Choice, Lueckentexte, Musterloesung
per Schalter, DE/EN/FR-Deckblaetter sowie HTML- und Markdown-Export.
Enthaelt eine neutrale Beispielklausur und einen Selbsttest ueber alle Module."
    Write-Host "  committet" -ForegroundColor Green
}
git branch -M main

# ── 6. GitHub ────────────────────────────────────────────────────────────────
Step "GitHub"
$sichtbarkeit = if ($Private) { "--private" } else { "--public" }

if (git remote get-url origin 2>$null) {
    Write-Host ("  origin existiert bereits: " + (git remote get-url origin))
    git push -u origin main
} elseif ($gh) {
    gh auth status 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  Noch nicht angemeldet - starte 'gh auth login'" -ForegroundColor Yellow
        gh auth login
    }
    Write-Host ("  lege Repository '{0}' an ({1})" -f $Name, $sichtbarkeit.TrimStart('-'))
    gh repo create $Name $sichtbarkeit --source=. --remote=origin --push
} else {
    Write-Host ""
    Write-Host "  gh ist nicht installiert. Zwei Schritte von Hand:" -ForegroundColor Yellow
    Write-Host ("    1. Auf https://github.com/new ein leeres Repository '{0}' anlegen" -f $Name)
    Write-Host "       (ohne README, ohne .gitignore, ohne Lizenz)"
    Write-Host "    2. Dann hier:"
    Write-Host ("       git remote add origin https://github.com/<DEIN-ACCOUNT>/{0}.git" -f $Name)
    Write-Host "       git push -u origin main"
    exit 0
}

Step "Fertig"
$url = git remote get-url origin
Write-Host ("  " + $url) -ForegroundColor Green
Write-Host "  Der GitHub-Actions-Build startet automatisch und legt die PDFs als Artefakt ab."
