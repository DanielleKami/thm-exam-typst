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

.PARAMETER RepoUrl
    Vollstaendige URL eines bereits angelegten, leeren GitHub-Repositorys.
    Noetig, wenn die GitHub CLI (gh) nicht installiert ist.

.PARAMETER Private
    Repository privat anlegen statt oeffentlich.

.PARAMETER Apply
    Tatsaechlich committen und pushen.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\publish-github.ps1
    powershell -ExecutionPolicy Bypass -File .\publish-github.ps1 -Apply
    powershell -ExecutionPolicy Bypass -File .\publish-github.ps1 -Apply -RepoUrl https://github.com/ich/thm-exam-typst.git
#>

param(
    [string]$Name = "thm-exam-typst",
    [string]$RepoUrl = "",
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

# git schreibt Hinweise und "No such remote" nach stderr. Unter
# $ErrorActionPreference = "Stop" wuerde PowerShell daraus einen Abbruch machen,
# deshalb ab hier auf Continue und selbst ueber $LASTEXITCODE pruefen.
$ErrorActionPreference = "Continue"

$remotes = @(git remote)
$hatOrigin = $remotes -contains "origin"

if (-not $hatOrigin -and $RepoUrl) {
    Write-Host ("  setze origin auf " + $RepoUrl)
    git remote add origin $RepoUrl
    $hatOrigin = $true
}

if ($hatOrigin) {
    Write-Host ("  origin: " + (git remote get-url origin))
    Write-Host "  pushe nach main ..."
    git push -u origin main
    if ($LASTEXITCODE -ne 0) { Fail "push fehlgeschlagen - siehe Meldung oben." }
} elseif ($gh) {
    gh auth status 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  Noch nicht angemeldet - starte 'gh auth login'" -ForegroundColor Yellow
        gh auth login
        if ($LASTEXITCODE -ne 0) { Fail "Anmeldung abgebrochen." }
    }
    $sichtbarkeit = if ($Private) { "--private" } else { "--public" }
    Write-Host ("  lege Repository '{0}' an ({1})" -f $Name, $sichtbarkeit.TrimStart('-'))
    gh repo create $Name $sichtbarkeit --source=. --remote=origin --push
    if ($LASTEXITCODE -ne 0) { Fail "gh repo create fehlgeschlagen." }
} else {
    Write-Host ""
    Write-Host "  Alles ist lokal committet - es fehlt nur noch das Ziel auf GitHub." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  Variante A - ohne Zusatzwerkzeug:" -ForegroundColor Cyan
    Write-Host ("    1. https://github.com/new oeffnen, Repository '{0}' anlegen," -f $Name)
    Write-Host "       OHNE README, OHNE .gitignore, OHNE Lizenz (sonst gibt es einen Konflikt)."
    Write-Host "    2. Dann hier, mit deinem Benutzernamen:"
    Write-Host ("       .\publish-github.ps1 -Apply -RepoUrl https://github.com/DEIN-NAME/{0}.git" -f $Name)
    Write-Host ""
    Write-Host "  Variante B - GitHub CLI installieren, dann macht das Skript alles:" -ForegroundColor Cyan
    Write-Host "    winget install --id GitHub.cli -e"
    Write-Host "    (neues PowerShell-Fenster oeffnen)"
    Write-Host "    .\publish-github.ps1 -Apply"
    exit 0
}

Step "Fertig"
Write-Host ("  " + (git remote get-url origin)) -ForegroundColor Green
Write-Host "  Der GitHub-Actions-Build startet automatisch und legt die PDFs als Artefakt ab."
