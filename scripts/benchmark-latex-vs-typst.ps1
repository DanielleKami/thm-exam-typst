# Benchmark: LaTeX (Prof. Weigel) vs. Typst – IntSys WiSe 25/26
# Misst Kompilierzeit, Speicher sowie PDF- und Quellumfang.
#
# Aufruf (aus Implementierung-typst/):
#   powershell -File scripts/benchmark-latex-vs-typst.ps1
#   powershell -File scripts/benchmark-latex-vs-typst.ps1 -Runs 3

param(
    [int]$Runs = 3,
    [switch]$SkipLatex,
    [switch]$SkipTypst,
    # Offizielles Typst-Image, Version gepinnt (analog zum gepinnten
    # martinweigel/texlive:2025-12) - fuer reproduzierbare Ergebnisse und damit
    # nicht "latest" zwischen zwei Benchmark-Laeufen unbemerkt die Version wechselt.
    [string]$TypstImage = "ghcr.io/typst/typst:0.14.2",
    # Frueher lief Typst nativ und LaTeX im Container - das vermischte reine
    # Kompilierzeit mit Container-Overhead nur auf der LaTeX-Seite (siehe
    # Diskussion in Doc/PRUEFBERICHT.md). Mit -TypstNative laesst sich der
    # alte, native Modus fuer einen Zusatzvergleich wiederherstellen.
    [switch]$TypstNative
)

$ErrorActionPreference = "Stop"
$ExamRoot = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$TypstRoot = Join-Path $ExamRoot "Implementierung-typst"
$LatexRoot = Join-Path $ExamRoot "Klausuren\IntSys-WS25\Exam"
$LatexSrc = Join-Path $LatexRoot "src"
$TypstSrc = Join-Path $TypstRoot "src"
$OutDir = Join-Path $TypstRoot "out"
$ResultsFile = Join-Path $ExamRoot "Doc\benchmark-results.json"

function Format-Bytes($n) {
    if ($null -eq $n -or $n -eq 0) { return "0 B" }
    if ($n -lt 1KB) { return "$n B" }
    if ($n -lt 1MB) { return "{0:N1} KB" -f ($n / 1KB) }
    return "{0:N2} MB" -f ($n / 1MB)
}

function Get-DirStats($Path, $Include) {
    if (-not (Test-Path $Path)) { return @{ bytes = 0; files = 0 } }
    $files = Get-ChildItem -Path $Path -Recurse -File -Include $Include -ErrorAction SilentlyContinue
    @{
        bytes = [int64](($files | Measure-Object -Property Length -Sum).Sum)
        files = $files.Count
    }
}

function Get-LocStats {
    param(
        [Parameter(Mandatory)][string]$Path,
        [string[]]$Include = @("*"),
        [string]$NamePattern = "*"
    )
    if (-not (Test-Path $Path)) {
        return @{ files = 0; lines_total = 0; lines_code = 0; chars = 0 }
    }
    $files = Get-ChildItem -Path $Path -Recurse -File -Include $Include |
        Where-Object { $_.Name -like $NamePattern }
    $linesTotal = 0
    $linesCode = 0
    $chars = 0
    foreach ($f in $files) {
        $lines = Get-Content -LiteralPath $f.FullName -Encoding UTF8
        $linesTotal += $lines.Count
        $chars += (Get-Item $f.FullName).Length
        foreach ($line in $lines) {
            $t = $line.Trim()
            if ($t -eq "") { continue }
            if ($t.StartsWith("//") -or $t.StartsWith("%")) { continue }
            $linesCode++
        }
    }
    @{
        files = $files.Count
        lines_total = $linesTotal
        lines_code = $linesCode
        chars = $chars
    }
}

# Seitenzahl ohne Zusatzwerkzeug: den /Count-Wert des PDF-Seitenbaums (/Pages)
# per Text-Regex auslesen. (Bisher stand hier pages = $null, dadurch fehlte
# die Seitenzahl komplett - sie wird fuer den Vergleich "Inhaltsgroesse" aber
# gebraucht.)
#
# Zwei getrennte Bugs mussten dafuer behoben werden:
# 1. [System.Text.Encoding]::Latin1 existiert erst ab .NET 5 / PowerShell 7.
#    Unter Windows PowerShell 5.1 (.NET Framework, das Standard-`powershell.exe`
#    auf diesem Rechner) ist die Property $null - .GetString() darauf wirft
#    eine Exception, die der catch-Block lautlos verschluckt hat: "pages": null
#    fuer JEDES PDF, ohne jede Fehlermeldung. GetEncoding(28591) ist derselbe
#    Zeichensatz (ISO-8859-1/Latin1), funktioniert aber in beiden Runtimes.
# 2. Selbst mit funktionierender Kodierung bleibt das LaTeX-PDF null: pdflatex
#    komprimiert die Objektstruktur standardmaessig in /ObjStm-Streams, das
#    /Count-Feld des Seitenbaums liegt dann als Binaerdaten vor, nicht als
#    lesbarer Text - ein Regex auf rohe Bytes findet in dem Fall grundsaetzlich
#    nichts (Typst komprimiert nur die Inhaltsstroeme, nicht die Objektstruktur,
#    deshalb funktionierte der Regex dort "zufaellig"). Fallback: bei einem
#    unkomprimierten PDF (Typst) reicht der Regex; sonst pypdfium2 (echter
#    PDF-Parser, im Projekt bereits fuer die Praesentations-Screenshots
#    installiert) ueber einen kurzen Python-Aufruf.
function Get-PdfPageCount([string]$Path) {
    try {
        $bytes = [System.IO.File]::ReadAllBytes($Path)
        $text = [System.Text.Encoding]::GetEncoding(28591).GetString($bytes)
        $m = [regex]::Match($text, '/Type\s*/Pages\b[^>]*?/Count\s+(\d+)')
        if ($m.Success) { return [int]$m.Groups[1].Value }
    } catch { }

    try {
        $py = Get-Command python -ErrorAction SilentlyContinue
        if ($py) {
            $code = "import pypdfium2 as p,sys; print(len(p.PdfDocument(sys.argv[1])))"
            $out = & $py.Source -c $code $Path 2>$null
            if ($LASTEXITCODE -eq 0 -and $out -match '^\d+$') { return [int]$out }
        }
    } catch { }
    return $null
}

function Get-PdfStats($Dir, $Names) {
    $items = @()
    foreach ($name in $Names) {
        $path = Join-Path $Dir $name
        if (Test-Path $path) {
            $f = Get-Item $path
            $items += @{
                name = $name
                bytes = [int64]$f.Length
                pages = Get-PdfPageCount $path
            }
        }
    }
    $items
}

function Invoke-WithMemoryPoll {
    param(
        [string[]]$ProcessNames,
        [Parameter(Mandatory)][scriptblock]$Action
    )
    if ($ProcessNames.Count -eq 0) {
        & $Action
        return 0L
    }

    $peakFile = Join-Path $env:TEMP ("bench-mem-{0}.txt" -f [guid]::NewGuid().Guid)
    "0" | Set-Content $peakFile
    $poll = Start-Job -ArgumentList (,$ProcessNames), $peakFile -ScriptBlock {
        param($Names, $File)
        $peak = [int64]0
        while (Test-Path $File) {
            $sum = [int64]0
            foreach ($n in $Names) {
                Get-Process -Name $n -ErrorAction SilentlyContinue |
                    ForEach-Object { $sum += $_.WorkingSet64 }
            }
            if ($sum -gt $peak) {
                $peak = $sum
                Set-Content -Path $File -Value $peak -NoNewline
            }
            Start-Sleep -Milliseconds 15
        }
    }

    Start-Sleep -Milliseconds 150
    $peak = [int64]0
    try {
        & $Action
    } finally {
        # WICHTIG: Wert ZUERST lesen, dann die Datei loeschen. 
        if (Test-Path $peakFile) {
            $raw = (Get-Content $peakFile -Raw)
            if ($raw) { $peak = [int64]($raw.Trim()) }
        }
        Remove-Item $peakFile -Force -ErrorAction SilentlyContinue
        Stop-Job $poll -ErrorAction SilentlyContinue
        Remove-Job $poll -Force -ErrorAction SilentlyContinue
    }
    return $peak
}

function Measure-BuildTime {
    param(
        [Parameter(Mandatory)][string]$Label,
        [Parameter(Mandatory)][scriptblock]$ScriptBlock,
        [string[]]$MemoryProcessNames = @()
    )
    $times = @()
    $memPeaks = @()
    # Lauf 0 = Aufwaermlauf (Docker-Image-Cache, latexmk-.aux, Dateisystem-Cache).
    # Er wird gemessen, aber getrennt ausgewiesen, damit avg nicht Kalt- und
    # Warmlaeufe vermischt (bisher: 55 s / 27 s / 28 s -> avg 37 s ist irrefuehrend).
    $warmupSeconds = $null
    $swWarm = [System.Diagnostics.Stopwatch]::StartNew()
    Invoke-WithMemoryPoll -ProcessNames $MemoryProcessNames -Action {
        & $ScriptBlock
        if ($LASTEXITCODE -ne 0) { throw "$Label warmup failed (exit $LASTEXITCODE)" }
    } | Out-Null
    $swWarm.Stop()
    $warmupSeconds = $swWarm.Elapsed.TotalSeconds
    Write-Host ('  Aufwaermlauf: {0:N2} s (nicht im Mittelwert)' -f $warmupSeconds)

    for ($i = 1; $i -le $Runs; $i++) {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $mem = Invoke-WithMemoryPoll -ProcessNames $MemoryProcessNames -Action {
            & $ScriptBlock
            if ($LASTEXITCODE -ne 0) { throw "$Label build failed (exit $LASTEXITCODE)" }
        }
        $sw.Stop()
        $times += $sw.Elapsed.TotalSeconds
        if ($mem -gt 0) { $memPeaks += $mem }
        $memTxt = if ($mem -gt 0) { ", RAM peak {0}" -f (Format-Bytes $mem) } else { "" }
        Write-Host ('  Lauf {0}/{1}: {2:N2} s{3}' -f $i, $Runs, $sw.Elapsed.TotalSeconds, $memTxt)
    }
    @{
        label = $Label
        runs = $Runs
        warmup_seconds = $warmupSeconds
        seconds = $times
        avg_seconds = ($times | Measure-Object -Average).Average
        min_seconds = ($times | Measure-Object -Minimum).Minimum
        max_seconds = ($times | Measure-Object -Maximum).Maximum
        peak_memory_bytes = if ($memPeaks.Count -gt 0) { ($memPeaks | Measure-Object -Maximum).Maximum } else { $null }
        avg_memory_bytes = if ($memPeaks.Count -gt 0) { ($memPeaks | Measure-Object -Average).Average } else { $null }
    }
}

Write-Host "=== Benchmark LaTeX vs Typst (IntSys WiSe 25/26) ===" -ForegroundColor Cyan
Write-Host "Runs: $Runs"
Write-Host ""

# --- Quell- und Template-Umfang ---
$latexTasks = Get-LocStats $LatexSrc @("*.tex") "Q*.tex"
$latexTemplate = Get-LocStats $LatexSrc @("*.cls", "*.sty") "*"

$typstTasksDe = @{
    files = (Get-ChildItem (Join-Path $TypstSrc "aufgaben") -Filter "Q*.typ" | Where-Object { $_.Name -notmatch '\.en\.typ$' }).Count
    lines_total = (Get-ChildItem (Join-Path $TypstSrc "aufgaben") -Filter "Q*.typ" | Where-Object { $_.Name -notmatch '\.en\.typ$' } | ForEach-Object { (Get-Content $_.FullName).Count } | Measure-Object -Sum).Sum
    lines_code = 0
    chars = (Get-ChildItem (Join-Path $TypstSrc "aufgaben") -Filter "Q*.typ" | Where-Object { $_.Name -notmatch '\.en\.typ$' } | Measure-Object -Property Length -Sum).Sum
}
foreach ($f in (Get-ChildItem (Join-Path $TypstSrc "aufgaben") -Filter "Q*.typ" | Where-Object { $_.Name -notmatch '\.en\.typ$' })) {
    foreach ($line in (Get-Content $f.FullName)) {
        $t = $line.Trim()
        if ($t -ne "" -and -not $t.StartsWith("//")) { $typstTasksDe.lines_code++ }
    }
}

$typstTasksEn = Get-LocStats (Join-Path $TypstSrc "aufgaben") @("*.typ") "*.en.typ"
$typstTemplateFiles = @(
    "thm-exam.typ", "questions.typ", "aufgabentypen.typ", "grafiken.typ",
    "loesung.typ", "config.typ", "content.typ", "student.typ", "solution.typ",
    "student-en.typ", "solution-en.typ", "i18n.toml", "html-export.typ"
)
$typstTemplate = @{ files = 0; lines_total = 0; lines_code = 0; chars = 0 }
foreach ($name in $typstTemplateFiles) {
    $p = Join-Path $TypstSrc $name
    if (-not (Test-Path $p)) { continue }
    $typstTemplate.files++
    $lines = Get-Content $p
    $typstTemplate.lines_total += $lines.Count
    $typstTemplate.chars += (Get-Item $p).Length
    foreach ($line in $lines) {
        $t = $line.Trim()
        if ($t -ne "" -and -not $t.StartsWith("//")) { $typstTemplate.lines_code++ }
    }
}

$latexContentBytes = Get-DirStats $LatexSrc @("*.tex")
$latexTemplateBytes = Get-DirStats $LatexSrc @("*.cls", "*.sty")
$typstContentBytes = Get-DirStats (Join-Path $TypstSrc "aufgaben") @("*.typ")
$typstTemplateBytes = Get-DirStats $TypstSrc @("*.typ", "*.toml")
$typstImages = Get-DirStats (Join-Path $TypstSrc "images") @("*")
$typstBinary = Get-DirStats (Join-Path $TypstRoot "tools\typst") @("typst.exe", "typst-x86_64-pc-windows-msvc\typst.exe")

Write-Host '--- Quellcode (IntSys Q01-Q09) ---' -ForegroundColor Yellow
Write-Host ('LaTeX Aufgaben:  {0} Dateien, {1} Zeilen ({2} code), {3}' -f $latexTasks.files, $latexTasks.lines_total, $latexTasks.lines_code, (Format-Bytes $latexTasks.chars))
Write-Host ('Typst Aufgaben:  {0} Dateien, {1} Zeilen ({2} code), {3}' -f $typstTasksDe.files, $typstTasksDe.lines_total, $typstTasksDe.lines_code, (Format-Bytes $typstTasksDe.chars))
Write-Host ('Typst EN (gen.): {0} Dateien, {1} Zeilen' -f $typstTasksEn.files, $typstTasksEn.lines_total)
Write-Host ""
Write-Host '--- Template ---' -ForegroundColor Yellow
Write-Host ('LaTeX cls/sty:    {0} Dateien, {1} Zeilen ({2} code), {3}' -f $latexTemplate.files, $latexTemplate.lines_total, $latexTemplate.lines_code, (Format-Bytes $latexTemplateBytes.bytes))
Write-Host ('Typst Kern:      {0} Dateien, {1} Zeilen ({2} code), {3}' -f $typstTemplate.files, $typstTemplate.lines_total, $typstTemplate.lines_code, (Format-Bytes $typstTemplate.chars))
Write-Host ('Typst Binary:    {0}' -f (Format-Bytes $typstBinary.bytes))
Write-Host ('Bilder (Typst):  {0} Dateien, {1}' -f $typstImages.files, (Format-Bytes $typstImages.bytes))
Write-Host ""

$hostname = $env:COMPUTERNAME
$result = [ordered]@{
    timestamp = (Get-Date -Format "o")
    exam = "IntSys WiSe 25/26"
    course = "Interaktive Systeme"
    semester = "WiSe 25/26"
    points = 100
    tasks = 9
    host = $hostname
    runs = $Runs
    source = @{
        latex_tasks = $latexTasks
        latex_template = $latexTemplate
        typst_tasks_de = $typstTasksDe
        typst_tasks_en = $typstTasksEn
        typst_template = $typstTemplate
        latex_tasks_bytes = $latexContentBytes
        latex_template_bytes = $latexTemplateBytes
        typst_tasks_bytes = $typstContentBytes
        typst_template_bytes = $typstTemplateBytes
        typst_images = $typstImages
        typst_binary = $typstBinary
    }
    build = @{}
    pdf = @{}
}

# --- Container-Laufzeit einmal ermitteln, LaTeX UND Typst-PDF nutzen dieselbe ---
# (frueher wurde das nur fuer LaTeX gesucht; Typst lief nativ - genau die
# Asymmetrie, die -TypstNative jetzt bewusst macht statt sie zu verschweigen.)
$container = Get-Command podman -ErrorAction SilentlyContinue
if (-not $container) { $container = Get-Command docker -ErrorAction SilentlyContinue }
$dockerName = if ($container) { [System.IO.Path]::GetFileNameWithoutExtension($container.Source) } else { $null }
$containerMemNames = @($dockerName)
if ($dockerName -eq "docker") { $containerMemNames += "com.docker.backend", "vmmem" }
if ($dockerName -eq "podman") { $containerMemNames += "podman" }

# --- LaTeX Build ---
if (-not $SkipLatex) {
    $latexOut = Join-Path $LatexRoot "out"

    if (-not $container) {
        Write-Warning "Podman/Docker nicht gefunden - LaTeX-Build uebersprungen."
        if (Test-Path (Join-Path $latexOut "exam.pdf")) {
            $result.pdf.latex = Get-PdfStats $latexOut @("exam.pdf", "solution.pdf")
        }
    } else {
        Write-Host ('--- LaTeX Build ({0}, latexmk, exam + solution) ---' -f $container.Name) -ForegroundColor Yellow
        Push-Location $LatexRoot
        try {
            $result.build.latex = Measure-BuildTime -Label "LaTeX" -MemoryProcessNames $containerMemNames -ScriptBlock {
                $sh = 'mkdir -p out && cd src && latexmk -pdflatex -output-directory=../out exam.tex && latexmk -pdflatex -output-directory=../out solution.tex'
                & $container.Source run --rm --network=none -v "${LatexRoot}:/workspace" --workdir /workspace `
                    docker.io/martinweigel/texlive:2025-12 sh -c $sh | Out-Null
            }
            $result.build.latex.mode = "docker"
            $result.pdf.latex = Get-PdfStats $latexOut @("exam.pdf", "solution.pdf")
        } catch {
            Write-Warning "LaTeX-Build fehlgeschlagen: $($_.Exception.Message)"
            if (Test-Path (Join-Path $latexOut "exam.pdf")) {
                $result.pdf.latex = Get-PdfStats $latexOut @("exam.pdf", "solution.pdf")
            }
        } finally {
            Pop-Location
        }
    }
}

# --- Typst Builds ---
if (-not $SkipTypst) {
    if ($TypstNative) {
        # Alter Modus: Typst nativ, nur zum Gegenpruefen ("wie viel kostet der
        # Container-Overhead wirklich?"), NICHT die faire Vergleichszahl.
        Write-Host '--- Typst Build PDF only (DE, exam + solution, NATIV - nicht fair mit LaTeX vergleichbar) ---' -ForegroundColor Yellow
        $result.build.typst_pdf = Measure-BuildTime -Label "Typst-PDF" -MemoryProcessNames @("typst") -ScriptBlock {
            & (Join-Path $TypstRoot "build.ps1") -DeOnly -SkipTranslate -PdfOnly | Out-Null
        }
        $result.build.typst_pdf.mode = "native"
    } elseif (-not $container) {
        Write-Warning "Podman/Docker nicht gefunden - Typst-PDF-Vergleich (Docker) uebersprungen. -TypstNative fuer nativen Fallback."
    } else {
        # Gleiches Muster wie beim LaTeX-Build: --network=none, Volume-Mount,
        # zwei Aufrufe (exam + solution) in einem sh -c verkettet. Das
        # offizielle Typst-Image hat "typst" selbst als Entrypoint, deshalb
        # --entrypoint sh, um stattdessen die Shell-Kette auszufuehren.
        Write-Host ('--- Typst Build PDF only ({0}, exam + solution) ---' -f $container.Name) -ForegroundColor Yellow
        Push-Location $TypstRoot
        try {
            $result.build.typst_pdf = Measure-BuildTime -Label "Typst-PDF" -MemoryProcessNames $containerMemNames -ScriptBlock {
                $sh = 'typst compile --font-path fonts --root . --features html src/student.typ out/exam.pdf && ' +
                      'typst compile --font-path fonts --root . --features html src/solution.typ out/solution.pdf'
                & $container.Source run --rm --network=none -v "${TypstRoot}:/workspace" --workdir /workspace --entrypoint sh `
                    $TypstImage -c $sh | Out-Null
            }
            $result.build.typst_pdf.mode = "docker"
            $result.build.typst_pdf.image = $TypstImage
        } finally {
            Pop-Location
        }
    }
    # Full-Build bleibt bewusst nativ: er braucht Python (Uebersetzungs-Cache-
    # Check, html-to-md.py) zusaetzlich zu Typst, das offizielle Typst-Image
    # bringt kein Python mit. Er hat ausserdem kein LaTeX-Gegenstueck in
    # diesem Vergleich (LaTeX baut hier nur 2 PDF, kein EN/HTML/MD) - die
    # Docker-vs-nativ-Fairness betrifft daher nur "Typst-PDF" oben.
    Write-Host '--- Typst Build full (4 PDF + HTML + MD, EN cached, nativ) ---' -ForegroundColor Yellow
    $result.build.typst_full = Measure-BuildTime -Label "Typst-Full" -MemoryProcessNames @("typst", "python") -ScriptBlock {
        & (Join-Path $TypstRoot "build.ps1") -SkipTranslate | Out-Null
    }
    $result.build.typst_full.mode = "native"

    $result.pdf.typst = Get-PdfStats $OutDir @("exam.pdf", "solution.pdf", "exam-en.pdf", "solution-en.pdf")
}

Write-Host ""
Write-Host '--- PDF-Groessen ---' -ForegroundColor Yellow
if ($result.pdf.latex) {
    foreach ($p in $result.pdf.latex) {
        Write-Host ('LaTeX  {0,-16} {1}' -f $p.name, (Format-Bytes $p.bytes))
    }
}
if ($result.pdf.typst) {
    foreach ($p in $result.pdf.typst) {
        Write-Host ('Typst  {0,-16} {1}' -f $p.name, (Format-Bytes $p.bytes))
    }
}

if ($result.pdf.latex -and $result.pdf.typst) {
    $lExam = ($result.pdf.latex | Where-Object { $_.name -eq "exam.pdf" }).bytes
    $tExam = ($result.pdf.typst | Where-Object { $_.name -eq "exam.pdf" }).bytes
    if ($lExam -gt 0 -and $tExam -gt 0) {
        $pct = [math]::Round(($tExam / $lExam) * 100, 1)
        Write-Host ('exam.pdf: Typst = {0}% von LaTeX' -f $pct)
    }
}

Write-Host ""
Write-Host '--- Kompilierzeit und Speicher ---' -ForegroundColor Yellow
foreach ($key in @("latex", "typst_pdf", "typst_full")) {
    $b = $result.build[$key]
    if (-not $b) { continue }
    $mem = if ($b.peak_memory_bytes) { Format-Bytes $b.peak_memory_bytes } else { "n/a" }
    $mode = if ($b.mode) { " [$($b.mode)]" } else { "" }
    Write-Host ('{0,-12}{1,-9} avg {2:N2} s | min {3:N2} | max {4:N2} | RAM peak {5}' -f `
        $b.label, $mode, $b.avg_seconds, $b.min_seconds, $b.max_seconds, $mem)
}

if ($result.build.latex -and $result.build.typst_pdf) {
    $speedup = $result.build.latex.avg_seconds / $result.build.typst_pdf.avg_seconds
    Write-Host ('Faktor PDF: Typst {0:N1}x schneller als LaTeX' -f $speedup)
}

$result | ConvertTo-Json -Depth 8 | Set-Content -Encoding UTF8 $ResultsFile
Write-Host ""
Write-Host "Ergebnisse: $ResultsFile" -ForegroundColor Green
