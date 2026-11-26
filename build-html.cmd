@echo off
REM HTML-Export (R070.1) – braucht Typst 0.14+ mit --features html
cd /d "%~dp0"

if not exist out mkdir out
copy /Y assets\exam-html.css out\exam-html.css >nul

if exist tools\typst\typst.exe set PATH=%cd%\tools\typst;%PATH%
if exist tools\typst\typst-x86_64-pc-windows-msvc\typst.exe set PATH=%cd%\tools\typst\typst-x86_64-pc-windows-msvc;%PATH%

where typst >nul 2>&1
if %ERRORLEVEL%==0 (
  echo [typst lokal]
  set TYPST_FEATURES=html
  typst compile --root . --features html --font-path fonts src\student.typ out\exam.html
  if errorlevel 1 exit /b 1
  typst compile --root . --features html --font-path fonts src\solution.typ out\solution.html
  if errorlevel 1 exit /b 1
  echo OK: out\exam.html und out\solution.html
  exit /b 0
)

where docker >nul 2>&1
if %ERRORLEVEL%==0 (
  echo [Docker]
  docker run --rm -v "%cd%:/workspace" -w /workspace --entrypoint="" ghcr.io/typst/typst:0.14.2 sh -c "mkdir -p out && cp -f assets/exam-html.css out/exam-html.css && TYPST_FEATURES=html typst compile --root . --features html --font-path fonts src/student.typ out/exam.html && TYPST_FEATURES=html typst compile --root . --features html --font-path fonts src/solution.typ out/solution.html"
  if errorlevel 1 (
    echo.
    echo FEHLER: Zuerst fix-docker-ghcr.cmd ausfuehren
    exit /b 1
  )
  echo OK: out\exam.html und out\solution.html
  exit /b 0
)

echo FEHLER: Weder typst noch docker gefunden.
exit /b 1
