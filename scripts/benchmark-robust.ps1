# Reproducible benchmark: Typst vs. LaTeX, German exam + German solution.
#
# Four configurations are measured:
#   1. Typst native (Windows)
#   2. LaTeX native (Windows / MiKTeX)
#   3. Typst in Docker
#   4. LaTeX in Docker (TeX Live)
#
# Every measured run starts with an empty output directory. One warm-up build
# is excluded from the statistics; at least three clean, warm-cache builds are
# then measured. Each build produces BOTH exam.pdf and solution.pdf.

[CmdletBinding()]
param(
    [ValidateRange(3, 100)]
    [int]$Runs = 3,

    [ValidateSet("All", "Native", "Docker")]
    [string]$Mode = "All",

    [string]$TypstImage = "ghcr.io/typst/typst:0.14.2",

    [string]$LatexImage = "docker.io/martinweigel/texlive:2025-12",

    [string]$ResultsRoot = ""
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$TypstRoot = Split-Path $PSScriptRoot -Parent
$ExamRoot = Split-Path $TypstRoot -Parent
$LatexRoot = Join-Path $ExamRoot "Klausuren\IntSys-WS25\Exam"
$TypstSrc = Join-Path $TypstRoot "src"
$LatexSrc = Join-Path $LatexRoot "src"

if (-not $ResultsRoot) {
    $ResultsRoot = Join-Path $ExamRoot "Doc\benchmark-robust"
}

$SessionId = "run-{0}" -f (Get-Date -Format "yyyyMMdd-HHmmss")
$SessionDir = Join-Path $ResultsRoot $SessionId
$WorkDir = Join-Path $SessionDir "work"
$ArtifactDir = Join-Path $SessionDir "artifacts"
New-Item -ItemType Directory -Force -Path $WorkDir, $ArtifactDir | Out-Null

function Get-FirstLine {
    param([scriptblock]$Action)
    try {
        $value = & $Action 2>$null | Select-Object -First 1
        if ($null -eq $value) { return $null }
        return "$value".Trim()
    } catch {
        return $null
    }
}

function Get-Stats {
    param([double[]]$Values)
    if (-not $Values -or $Values.Count -eq 0) { return $null }

    $sorted = @($Values | Sort-Object)
    $mean = ($Values | Measure-Object -Average).Average
    if (($sorted.Count % 2) -eq 1) {
        $median = $sorted[[int][math]::Floor($sorted.Count / 2)]
    } else {
        $upper = $sorted.Count / 2
        $median = ($sorted[$upper - 1] + $sorted[$upper]) / 2.0
    }

    $sumSquares = 0.0
    foreach ($value in $Values) {
        $sumSquares += [math]::Pow($value - $mean, 2)
    }
    $stddev = if ($Values.Count -gt 1) {
        [math]::Sqrt($sumSquares / ($Values.Count - 1))
    } else { 0.0 }

    return [ordered]@{
        n = $Values.Count
        mean_seconds = [math]::Round($mean, 6)
        median_seconds = [math]::Round($median, 6)
        stddev_seconds = [math]::Round($stddev, 6)
        cv_percent = if ($mean -gt 0) { [math]::Round(100.0 * $stddev / $mean, 2) } else { 0.0 }
        min_seconds = [math]::Round(($Values | Measure-Object -Minimum).Minimum, 6)
        max_seconds = [math]::Round(($Values | Measure-Object -Maximum).Maximum, 6)
    }
}

function Get-SourceMetrics {
    param(
        [Parameter(Mandatory)][string[]]$Files,
        [Parameter(Mandatory)][ValidateSet("typst", "latex")][string]$Language
    )

    $total = 0
    $blank = 0
    $comments = 0
    $code = 0
    $bytes = [int64]0
    $normalizedCodeLines = New-Object System.Collections.Generic.List[string]

    foreach ($file in $Files) {
        if (-not (Test-Path -LiteralPath $file)) {
            throw "Source file missing: $file"
        }
        $bytes += (Get-Item -LiteralPath $file).Length
        foreach ($line in [System.IO.File]::ReadAllLines($file)) {
            $total++
            $trimmed = $line.Trim()
            if ($trimmed.Length -eq 0) {
                $blank++
                continue
            }
            $isComment = if ($Language -eq "latex") {
                $trimmed.StartsWith("%")
            } else {
                $trimmed.StartsWith("//")
            }
            if ($isComment) {
                $comments++
                continue
            }
            $code++
            $normalized = [regex]::Replace($trimmed, '\s+', ' ')
            if ($normalized.Length -ge 12) {
                $normalizedCodeLines.Add($normalized)
            }
        }
    }

    $duplicateOccurrences = 0
    foreach ($group in ($normalizedCodeLines | Group-Object)) {
        if ($group.Count -gt 1) {
            $duplicateOccurrences += ($group.Count - 1)
        }
    }

    return [ordered]@{
        files = $Files.Count
        bytes = $bytes
        lines_total = $total
        lines_code = $code
        lines_comment_only = $comments
        lines_blank = $blank
        duplicate_line_occurrences = $duplicateOccurrences
        duplicate_line_proxy_percent = if ($code -gt 0) {
            [math]::Round(100.0 * $duplicateOccurrences / $code, 2)
        } else { 0.0 }
        note = "Comment-only lines are recognized by % (LaTeX) or // (Typst); duplicate proxy uses normalized code lines with >=12 characters."
    }
}

function Get-PdfPageCount {
    param([Parameter(Mandatory)][string]$Path)
    $python = Get-Command python -ErrorAction SilentlyContinue
    if ($python) {
        try {
            $code = "import pypdfium2 as p,sys; print(len(p.PdfDocument(sys.argv[1])))"
            $count = & $python.Source -c $code $Path 2>$null
            if ($LASTEXITCODE -eq 0 -and "$count" -match '^\d+$') {
                return [int]$count
            }
        } catch { }
    }

    try {
        $bytes = [System.IO.File]::ReadAllBytes($Path)
        $text = [System.Text.Encoding]::GetEncoding(28591).GetString($bytes)
        $match = [regex]::Match($text, '/Type\s*/Pages\b[^>]*?/Count\s+(\d+)')
        if ($match.Success) { return [int]$match.Groups[1].Value }
    } catch { }
    return $null
}

function Get-PdfMetrics {
    param([Parameter(Mandatory)][string]$Directory)
    $items = @()
    foreach ($name in @("exam.pdf", "solution.pdf")) {
        $path = Join-Path $Directory $name
        if (-not (Test-Path -LiteralPath $path)) {
            throw "Expected PDF missing: $path"
        }
        $file = Get-Item -LiteralPath $path
        $pages = Get-PdfPageCount -Path $path
        $items += [ordered]@{
            name = $name
            bytes = [int64]$file.Length
            pages = $pages
            bytes_per_page = if ($pages -and $pages -gt 0) {
                [math]::Round($file.Length / [double]$pages, 2)
            } else { $null }
            sha256 = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
        }
    }
    return $items
}

function Get-BuildDiagnostics {
    param([Parameter(Mandatory)][string]$Path)
    $text = ""
    if (Test-Path -LiteralPath $Path) {
        $raw = Get-Content -LiteralPath $Path -Raw
        if ($null -ne $raw) { $text = $raw }
    }
    return [ordered]@{
        log_bytes = if (Test-Path -LiteralPath $Path) { (Get-Item -LiteralPath $Path).Length } else { 0 }
        warning_occurrences = ([regex]::Matches($text, '(?im)\bwarning\b')).Count
        overfull_occurrences = ([regex]::Matches($text, '(?im)\boverfull\b')).Count
        underfull_occurrences = ([regex]::Matches($text, '(?im)\bunderfull\b')).Count
        critical_issue_occurrences = ([regex]::Matches($text, '(?im)critical issue')).Count
        note = "Occurrences are raw compiler-log counts and may repeat across LaTeX passes; they are not a defect score."
    }
}

function Get-DependencyMetrics {
    $latexDependencies = New-Object System.Collections.Generic.List[string]
    foreach ($file in @((Join-Path $LatexSrc "thm-exam.cls"), (Join-Path $LatexSrc "thm-colors.sty"))) {
        $raw = Get-Content -LiteralPath $file -Raw
        foreach ($match in [regex]::Matches($raw, '(?s)\\RequirePackage(?:\[[^\]]*\])?\{([^}]+)\}')) {
            foreach ($name in ($match.Groups[1].Value -split ',')) {
                $trimmed = $name.Trim()
                if ($trimmed -and $trimmed -ne "thm-colors") { $latexDependencies.Add($trimmed) }
            }
        }
        foreach ($match in [regex]::Matches($raw, '\\LoadClass(?:\[[^\]]*\])?\{([^}]+)\}')) {
            $latexDependencies.Add($match.Groups[1].Value.Trim())
        }
    }
    $latexUnique = @($latexDependencies | Sort-Object -Unique)

    $typstExternal = New-Object System.Collections.Generic.List[string]
    foreach ($file in $TypstProjectFiles) {
        $raw = Get-Content -LiteralPath $file -Raw
        foreach ($match in [regex]::Matches($raw, '@(?:preview|local|[A-Za-z0-9_-]+)/[A-Za-z0-9_.-]+(?::[A-Za-z0-9_.-]+)?')) {
            $typstExternal.Add($match.Value)
        }
    }
    $typstUnique = @($typstExternal | Sort-Object -Unique)
    return [ordered]@{
        latex_external_class_and_packages = $latexUnique
        latex_external_dependency_count = $latexUnique.Count
        typst_external_packages = $typstUnique
        typst_external_package_count = $typstUnique.Count
        note = "Counts explicit local declarations only; transitive dependencies and the engines' standard libraries are excluded."
    }
}

function Assert-Pdfs {
    param([string]$Directory, [string]$Label)
    foreach ($name in @("exam.pdf", "solution.pdf")) {
        $path = Join-Path $Directory $name
        if (-not (Test-Path -LiteralPath $path)) {
            throw "$Label did not produce $name"
        }
        if ((Get-Item -LiteralPath $path).Length -le 0) {
            throw "$Label produced an empty $name"
        }
    }
}

function Invoke-WithNativeMemoryProbe {
    param(
        [string[]]$ProcessNames,
        [Parameter(Mandatory)][scriptblock]$Action
    )
    if (-not $ProcessNames -or $ProcessNames.Count -eq 0) {
        & $Action
        return $null
    }

    $marker = Join-Path $env:TEMP ("typst-latex-benchmark-{0}.txt" -f [guid]::NewGuid().Guid)
    "0" | Set-Content -LiteralPath $marker -Encoding Ascii
    $job = Start-Job -ArgumentList (,$ProcessNames), $marker -ScriptBlock {
        param($Names, $Marker)
        $peak = [int64]0
        while (Test-Path -LiteralPath $Marker) {
            $sum = [int64]0
            foreach ($name in $Names) {
                foreach ($process in (Get-Process -Name $name -ErrorAction SilentlyContinue)) {
                    $sum += $process.WorkingSet64
                }
            }
            if ($sum -gt $peak) {
                $peak = $sum
                Set-Content -LiteralPath $Marker -Value $peak -NoNewline -Encoding Ascii
            }
            Start-Sleep -Milliseconds 10
        }
    }

    Start-Sleep -Milliseconds 100
    try {
        & $Action
        $raw = Get-Content -LiteralPath $marker -Raw
        if ($raw -and $raw.Trim() -match '^\d+$') { return [int64]$raw.Trim() }
        return $null
    } finally {
        Remove-Item -LiteralPath $marker -Force -ErrorAction SilentlyContinue
        Stop-Job $job -ErrorAction SilentlyContinue
        Remove-Job $job -Force -ErrorAction SilentlyContinue
    }
}

function Get-CgroupPeakFromLog {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    $match = Select-String -LiteralPath $Path -Pattern 'BENCH_CGROUP_PEAK=(\d+)' | Select-Object -Last 1
    if ($match -and $match.Matches.Count -gt 0) {
        return [int64]$match.Matches[0].Groups[1].Value
    }
    return $null
}

$RunRows = New-Object System.Collections.Generic.List[object]

function Measure-Configuration {
    param([Parameter(Mandatory)]$Configuration)

    Write-Host ""
    Write-Host ("--- {0} ---" -f $Configuration.label) -ForegroundColor Yellow
    $configWork = Join-Path $WorkDir $Configuration.id
    New-Item -ItemType Directory -Force -Path $configWork | Out-Null

    $warmDir = Join-Path $configWork "warmup"
    $warmLog = Join-Path $warmDir "build.log"
    New-Item -ItemType Directory -Force -Path $warmDir | Out-Null

    $warmStopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    $peakMemory = if ($Configuration.method -eq "native") {
        Invoke-WithNativeMemoryProbe -ProcessNames $Configuration.memory_processes -Action {
            & $Configuration.build $warmDir $warmLog
        }
    } else {
        & $Configuration.build $warmDir $warmLog
        Get-CgroupPeakFromLog -Path $warmLog
    }
    $warmStopwatch.Stop()
    Assert-Pdfs -Directory $warmDir -Label $Configuration.label
    Write-Host ("Warm-up: {0:N3} s (excluded)" -f $warmStopwatch.Elapsed.TotalSeconds)

    $RunRows.Add([pscustomobject]@{
        configuration = $Configuration.id
        engine = $Configuration.engine
        method = $Configuration.method
        phase = "warmup"
        run = 0
        seconds = [math]::Round($warmStopwatch.Elapsed.TotalSeconds, 6)
        included_in_average = $false
    })

    $times = @()
    $lastOutput = $null
    $lastLog = $null
    for ($index = 1; $index -le $Runs; $index++) {
        $output = Join-Path $configWork ("run-{0:D2}" -f $index)
        $log = Join-Path $output "build.log"
        New-Item -ItemType Directory -Force -Path $output | Out-Null
        $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
        & $Configuration.build $output $log
        $stopwatch.Stop()
        Assert-Pdfs -Directory $output -Label $Configuration.label
        $seconds = $stopwatch.Elapsed.TotalSeconds
        $times += $seconds
        $lastOutput = $output
        $lastLog = $log
        $RunRows.Add([pscustomobject]@{
            configuration = $Configuration.id
            engine = $Configuration.engine
            method = $Configuration.method
            phase = "measured"
            run = $index
            seconds = [math]::Round($seconds, 6)
            included_in_average = $true
        })
        Write-Host ("Run {0}/{1}: {2:N3} s" -f $index, $Runs, $seconds)
    }

    $stats = Get-Stats -Values $times
    $stats.warmup_seconds = [math]::Round($warmStopwatch.Elapsed.TotalSeconds, 6)
    $stats.peak_memory_bytes = $peakMemory

    $finalArtifacts = Join-Path $ArtifactDir $Configuration.id
    New-Item -ItemType Directory -Force -Path $finalArtifacts | Out-Null
    Copy-Item -LiteralPath (Join-Path $lastOutput "exam.pdf") -Destination (Join-Path $finalArtifacts "exam.pdf") -Force
    Copy-Item -LiteralPath (Join-Path $lastOutput "solution.pdf") -Destination (Join-Path $finalArtifacts "solution.pdf") -Force

    return [ordered]@{
        id = $Configuration.id
        label = $Configuration.label
        engine = $Configuration.engine
        method = $Configuration.method
        toolchain = $Configuration.toolchain
        image = $Configuration.image
        build_scope = "German exam.pdf + German solution.pdf, sequential, fresh output directory"
        statistics = $stats
        pdf = Get-PdfMetrics -Directory $finalArtifacts
        diagnostics = Get-BuildDiagnostics -Path $lastLog
        artifacts = $finalArtifacts
    }
}

$TypstExeCandidates = @(
    (Join-Path $TypstRoot "tools\typst\typst-x86_64-pc-windows-msvc\typst.exe"),
    (Join-Path $TypstRoot "tools\typst\typst.exe")
)
$TypstExe = $TypstExeCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1

$MiKTeXBin = Join-Path $env:LOCALAPPDATA "Programs\MiKTeX\miktex\bin\x64"
$LatexmkExe = Join-Path $MiKTeXBin "latexmk.exe"
$PdfLatexExe = Join-Path $MiKTeXBin "pdflatex.exe"
$DockerExe = (Get-Command docker -ErrorAction SilentlyContinue).Source

$Configurations = @()

if ($Mode -in @("All", "Native")) {
    if (-not $TypstExe) { throw "Native Typst executable not found." }
    if (-not (Test-Path -LiteralPath $LatexmkExe)) { throw "Native latexmk not found at $LatexmkExe" }
    if (-not (Test-Path -LiteralPath $PdfLatexExe)) { throw "Native pdflatex not found at $PdfLatexExe" }

    $Configurations += [pscustomobject]@{
        id = "native-typst"
        label = "Typst native (Windows)"
        engine = "typst"
        method = "native"
        toolchain = Get-FirstLine { & $TypstExe --version }
        image = $null
        memory_processes = @("typst")
        build = {
            param($Output, $Log)
            $oldNativeErrorPreference = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            Push-Location $TypstRoot
            try {
                & $TypstExe compile --features html --root $TypstRoot --font-path (Join-Path $TypstRoot "fonts") (Join-Path $TypstSrc "student.typ") (Join-Path $Output "exam.pdf") *> $Log
                if ($LASTEXITCODE -ne 0) { throw "Native Typst exam build failed (exit $LASTEXITCODE). See $Log" }
                & $TypstExe compile --features html --root $TypstRoot --font-path (Join-Path $TypstRoot "fonts") (Join-Path $TypstSrc "solution.typ") (Join-Path $Output "solution.pdf") *>> $Log
                if ($LASTEXITCODE -ne 0) { throw "Native Typst solution build failed (exit $LASTEXITCODE). See $Log" }
            } finally {
                Pop-Location
                $ErrorActionPreference = $oldNativeErrorPreference
            }
        }.GetNewClosure()
    }

    $Configurations += [pscustomobject]@{
        id = "native-latex"
        label = "LaTeX native (Windows / MiKTeX)"
        engine = "latex"
        method = "native"
        toolchain = "{0}; {1}" -f (Get-FirstLine { & $PdfLatexExe --version }), (Get-FirstLine { & $LatexmkExe -version })
        image = $null
        memory_processes = @("latexmk", "pdflatex")
        build = {
            param($Output, $Log)
            $oldPath = $env:Path
            $oldNativeErrorPreference = $ErrorActionPreference
            $env:Path = "$MiKTeXBin;$oldPath"
            $ErrorActionPreference = "Continue"
            Push-Location $LatexSrc
            try {
                & $LatexmkExe -pdf -interaction=nonstopmode -halt-on-error "-outdir=$Output" exam.tex *> $Log
                $examExit = $LASTEXITCODE
                $examPdf = Join-Path $Output "exam.pdf"
                $examConfirmed = (Test-Path -LiteralPath $examPdf) -and
                    (Select-String -LiteralPath $Log -Pattern 'Latexmk: All targets .*exam\.pdf.*up-to-date' -Quiet)
                if ($examExit -ne 0 -and -not $examConfirmed) {
                    throw "Native LaTeX exam build failed (exit $examExit). See $Log"
                }
                & $LatexmkExe -pdf -interaction=nonstopmode -halt-on-error "-outdir=$Output" solution.tex *>> $Log
                $solutionExit = $LASTEXITCODE
                $solutionPdf = Join-Path $Output "solution.pdf"
                $solutionConfirmed = (Test-Path -LiteralPath $solutionPdf) -and
                    (Select-String -LiteralPath $Log -Pattern 'Latexmk: All targets .*solution\.pdf.*up-to-date' -Quiet)
                if ($solutionExit -ne 0 -and -not $solutionConfirmed) {
                    throw "Native LaTeX solution build failed (exit $solutionExit). See $Log"
                }
            } finally {
                Pop-Location
                $env:Path = $oldPath
                $ErrorActionPreference = $oldNativeErrorPreference
            }
        }.GetNewClosure()
    }
}

if ($Mode -in @("All", "Docker")) {
    if (-not $DockerExe) { throw "Docker CLI not found." }
    & $DockerExe info *> $null
    if ($LASTEXITCODE -ne 0) { throw "Docker Desktop is not ready." }

    foreach ($image in @($TypstImage, $LatexImage)) {
        & $DockerExe image inspect $image *> $null
        if ($LASTEXITCODE -ne 0) {
            throw "Docker image is not installed: $image (benchmark never pulls implicitly)."
        }
    }

    $Configurations += [pscustomobject]@{
        id = "docker-typst"
        label = "Typst in Docker"
        engine = "typst"
        method = "docker"
        toolchain = $TypstImage
        image = $TypstImage
        memory_processes = @()
        build = {
            param($Output, $Log)
            $oldNativeErrorPreference = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            $shell = @'
set -e
typst compile --features html --root /workspace --font-path /workspace/fonts /workspace/src/student.typ /bench-out/exam.pdf
typst compile --features html --root /workspace --font-path /workspace/fonts /workspace/src/solution.typ /bench-out/solution.pdf
if [ -r /sys/fs/cgroup/memory.peak ]; then echo BENCH_CGROUP_PEAK=$(cat /sys/fs/cgroup/memory.peak); elif [ -r /sys/fs/cgroup/memory/memory.max_usage_in_bytes ]; then echo BENCH_CGROUP_PEAK=$(cat /sys/fs/cgroup/memory/memory.max_usage_in_bytes); fi
'@
            try {
                & $DockerExe run --rm --network=none --mount "type=bind,source=$TypstRoot,target=/workspace,readonly" --mount "type=bind,source=$Output,target=/bench-out" --workdir /workspace --entrypoint sh $TypstImage -c $shell *> $Log
                if ($LASTEXITCODE -ne 0) { throw "Docker Typst build failed (exit $LASTEXITCODE). See $Log" }
            } finally {
                $ErrorActionPreference = $oldNativeErrorPreference
            }
        }.GetNewClosure()
    }

    $Configurations += [pscustomobject]@{
        id = "docker-latex"
        label = "LaTeX in Docker (TeX Live)"
        engine = "latex"
        method = "docker"
        toolchain = $LatexImage
        image = $LatexImage
        memory_processes = @()
        build = {
            param($Output, $Log)
            $oldNativeErrorPreference = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            $shell = @'
set -e
cd /workspace/src
latexmk -pdf -interaction=nonstopmode -halt-on-error -outdir=/bench-out exam.tex
latexmk -pdf -interaction=nonstopmode -halt-on-error -outdir=/bench-out solution.tex
if [ -r /sys/fs/cgroup/memory.peak ]; then echo BENCH_CGROUP_PEAK=$(cat /sys/fs/cgroup/memory.peak); elif [ -r /sys/fs/cgroup/memory/memory.max_usage_in_bytes ]; then echo BENCH_CGROUP_PEAK=$(cat /sys/fs/cgroup/memory/memory.max_usage_in_bytes); fi
'@
            try {
                & $DockerExe run --rm --network=none --mount "type=bind,source=$LatexRoot,target=/workspace,readonly" --mount "type=bind,source=$Output,target=/bench-out" --workdir /workspace --entrypoint sh $LatexImage -c $shell *> $Log
                if ($LASTEXITCODE -ne 0) { throw "Docker LaTeX build failed (exit $LASTEXITCODE). See $Log" }
            } finally {
                $ErrorActionPreference = $oldNativeErrorPreference
            }
        }.GetNewClosure()
    }
}

$LatexTaskFiles = @(1..9 | ForEach-Object { Join-Path $LatexSrc ("Q{0:D2}.tex" -f $_) })
$LatexProjectFiles = @(
    (Join-Path $LatexSrc "exam.tex"),
    (Join-Path $LatexSrc "solution.tex"),
    (Join-Path $LatexSrc "content.tex"),
    (Join-Path $LatexSrc "config.tex"),
    (Join-Path $LatexSrc "thm-exam.cls"),
    (Join-Path $LatexSrc "thm-colors.sty")
) + $LatexTaskFiles

$TypstTaskFiles = @(1..9 | ForEach-Object { Join-Path $TypstSrc ("aufgaben\Q{0:D2}.typ" -f $_) })
$TypstProjectFiles = @(
    (Join-Path $TypstSrc "student.typ"),
    (Join-Path $TypstSrc "solution.typ"),
    (Join-Path $TypstSrc "content.typ"),
    (Join-Path $TypstSrc "thm-exam.typ"),
    (Join-Path $TypstSrc "config.typ"),
    (Join-Path $TypstSrc "questions.typ"),
    (Join-Path $TypstSrc "aufgabentypen.typ"),
    (Join-Path $TypstSrc "grafiken.typ"),
    (Join-Path $TypstSrc "loesung.typ"),
    (Join-Path $TypstSrc "html-export.typ"),
    (Join-Path $TypstSrc "i18n.toml")
) + $TypstTaskFiles

$HostInfo = [ordered]@{
    computer_name = $env:COMPUTERNAME
    operating_system = $null
    cpu = $null
    physical_cores = $null
    logical_processors = $null
    memory_bytes = $null
    powershell = $PSVersionTable.PSVersion.ToString()
    docker = if ($DockerExe) { Get-FirstLine { & $DockerExe version --format '{{.Server.Version}}' } } else { $null }
}
try {
    $processor = Get-CimInstance Win32_Processor | Select-Object -First 1
    $computer = Get-CimInstance Win32_ComputerSystem
    $os = Get-CimInstance Win32_OperatingSystem
    $HostInfo.cpu = $processor.Name.Trim()
    $HostInfo.physical_cores = $processor.NumberOfCores
    $HostInfo.logical_processors = $processor.NumberOfLogicalProcessors
    $HostInfo.memory_bytes = [int64]$computer.TotalPhysicalMemory
    $HostInfo.operating_system = "{0} {1}" -f $os.Caption, $os.Version
} catch {
    $HostInfo.hardware_note = "CIM hardware query unavailable: $($_.Exception.Message)"
}

Write-Host "=== Robust Typst vs. LaTeX benchmark ===" -ForegroundColor Cyan
Write-Host ("Scope: German exam.pdf + solution.pdf | measured runs: {0} | mode: {1}" -f $Runs, $Mode)
Write-Host "Protocol: fresh outputs, one excluded warm-up, network disabled in Docker"

$BuildResults = @()
foreach ($configuration in $Configurations) {
    $BuildResults += Measure-Configuration -Configuration $configuration
}

$Comparisons = [ordered]@{}
foreach ($method in @("native", "docker")) {
    $typst = $BuildResults | Where-Object { $_.method -eq $method -and $_.engine -eq "typst" } | Select-Object -First 1
    $latex = $BuildResults | Where-Object { $_.method -eq $method -and $_.engine -eq "latex" } | Select-Object -First 1
    if ($typst -and $latex) {
        $Comparisons[$method] = [ordered]@{
            typst_speedup = [math]::Round($latex.statistics.mean_seconds / $typst.statistics.mean_seconds, 3)
            typst_time_reduction_percent = [math]::Round(100.0 * (1.0 - $typst.statistics.mean_seconds / $latex.statistics.mean_seconds), 2)
            note = "Within-method comparison of complete exam and solution builds."
        }
    }
}

$Result = [ordered]@{
    schema_version = 2
    timestamp = (Get-Date).ToString("o")
    session_id = $SessionId
    exam = "IntSys WiSe 25/26"
    language = "de"
    scope = "German student exam and German solution, compiled sequentially"
    protocol = [ordered]@{
        measured_runs = $Runs
        warmup_runs = 1
        warmup_excluded = $true
        output_policy = "fresh empty output directory for every build"
        cache_policy = "OS, font and Docker image caches warmed; document auxiliary files are never reused"
        docker_network = "none"
        docker_lifecycle = "one ephemeral container per exam+solution pair"
        concurrency = "sequential; no parallel compilations"
        timing = "wall clock via System.Diagnostics.Stopwatch"
    }
    host = $HostInfo
    source = [ordered]@{
        scope_note = "Local source files needed by the two German PDF entry points; generated translations, HTML-only entry points, tests and extra.tex are excluded."
        latex_tasks = Get-SourceMetrics -Files $LatexTaskFiles -Language latex
        typst_tasks = Get-SourceMetrics -Files $TypstTaskFiles -Language typst
        latex_project = Get-SourceMetrics -Files $LatexProjectFiles -Language latex
        typst_project = Get-SourceMetrics -Files $TypstProjectFiles -Language typst
        dependencies = Get-DependencyMetrics
    }
    builds = $BuildResults
    comparisons = $Comparisons
    validity = [ordered]@{
        same_semantic_content = "Same German Q01-Q09, exam and solution variants"
        known_layout_difference = "Typst and LaTeX paginate independently; compare total bytes and bytes/page, and report page counts."
        native_toolchain_confound = "Native LaTeX uses MiKTeX while Docker LaTeX uses TeX Live; compare engines within each method, not native-vs-Docker as if only containerization changed."
        native_miktex_warning = "MiKTeX 24.1 emits an unsupported-Windows critical warning on this Windows build and may return -1 after a successful PDF. Native LaTeX is accepted only when both PDFs exist and latexmk explicitly reports each target up-to-date."
        repeatability_warning = "Three runs satisfy the requested minimum but give a wide uncertainty estimate; use -Runs 10 for publication-grade reruns."
    }
}

$JsonPath = Join-Path $SessionDir "benchmark-results.json"
$CsvPath = Join-Path $SessionDir "runs.csv"
$SourceCsvPath = Join-Path $SessionDir "source-metrics.csv"
$LatestPath = Join-Path $ResultsRoot "latest.json"

$Result | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $JsonPath -Encoding UTF8
$RunRows | Export-Csv -LiteralPath $CsvPath -NoTypeInformation -Encoding UTF8

$sourceRows = @(
    [pscustomobject]@{ engine="latex"; scope="tasks"; files=$Result.source.latex_tasks.files; bytes=$Result.source.latex_tasks.bytes; lines_total=$Result.source.latex_tasks.lines_total; lines_code=$Result.source.latex_tasks.lines_code; lines_comment_only=$Result.source.latex_tasks.lines_comment_only; lines_blank=$Result.source.latex_tasks.lines_blank; duplicate_line_proxy_percent=$Result.source.latex_tasks.duplicate_line_proxy_percent },
    [pscustomobject]@{ engine="typst"; scope="tasks"; files=$Result.source.typst_tasks.files; bytes=$Result.source.typst_tasks.bytes; lines_total=$Result.source.typst_tasks.lines_total; lines_code=$Result.source.typst_tasks.lines_code; lines_comment_only=$Result.source.typst_tasks.lines_comment_only; lines_blank=$Result.source.typst_tasks.lines_blank; duplicate_line_proxy_percent=$Result.source.typst_tasks.duplicate_line_proxy_percent },
    [pscustomobject]@{ engine="latex"; scope="project"; files=$Result.source.latex_project.files; bytes=$Result.source.latex_project.bytes; lines_total=$Result.source.latex_project.lines_total; lines_code=$Result.source.latex_project.lines_code; lines_comment_only=$Result.source.latex_project.lines_comment_only; lines_blank=$Result.source.latex_project.lines_blank; duplicate_line_proxy_percent=$Result.source.latex_project.duplicate_line_proxy_percent },
    [pscustomobject]@{ engine="typst"; scope="project"; files=$Result.source.typst_project.files; bytes=$Result.source.typst_project.bytes; lines_total=$Result.source.typst_project.lines_total; lines_code=$Result.source.typst_project.lines_code; lines_comment_only=$Result.source.typst_project.lines_comment_only; lines_blank=$Result.source.typst_project.lines_blank; duplicate_line_proxy_percent=$Result.source.typst_project.duplicate_line_proxy_percent }
)
$sourceRows | Export-Csv -LiteralPath $SourceCsvPath -NoTypeInformation -Encoding UTF8
Copy-Item -LiteralPath $JsonPath -Destination $LatestPath -Force

Write-Host ""
Write-Host "=== Summary ===" -ForegroundColor Cyan
foreach ($build in $BuildResults) {
    Write-Host ("{0,-34} mean {1,8:N3} s | median {2,8:N3} | sd {3,7:N3} | CV {4,6:N2}%" -f $build.label, $build.statistics.mean_seconds, $build.statistics.median_seconds, $build.statistics.stddev_seconds, $build.statistics.cv_percent)
}
foreach ($method in $Comparisons.Keys) {
    Write-Host ("{0}: Typst speed-up = {1:N2}x" -f $method, $Comparisons[$method].typst_speedup)
}
Write-Host ""
Write-Host ("Results: {0}" -f $JsonPath) -ForegroundColor Green
Write-Host ("Raw runs: {0}" -f $CsvPath) -ForegroundColor Green
Write-Host ("PDF artifacts: {0}" -f $ArtifactDir) -ForegroundColor Green
