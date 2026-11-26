@echo off
REM Markdown-Export (R070.2) – HTML (R070.1) + Konvertierung
cd /d "%~dp0"

if not exist out mkdir out

REM 1. HTML bauen (semantische Struktur)
call build-html.cmd
if errorlevel 1 exit /b 1

REM 2. Python fuer Konvertierung
set PY=
if exist tools\.venv\Scripts\python.exe set PY=tools\.venv\Scripts\python.exe
if not defined PY where python >nul 2>&1 && set PY=python
if not defined PY (
  echo FEHLER: Python nicht gefunden.
  echo   pip install beautifulsoup4
  exit /b 1
)

REM beautifulsoup4 sicherstellen
%PY% -c "import bs4" >nul 2>&1
if errorlevel 1 (
  echo [pip] beautifulsoup4 installieren ...
  %PY% -m pip install beautifulsoup4 -q
  if errorlevel 1 (
    echo FEHLER: pip install beautifulsoup4 fehlgeschlagen.
    exit /b 1
  )
)

echo [Markdown-Konvertierung]
%PY% scripts\html-to-md.py out\exam.html out\exam.md
if errorlevel 1 exit /b 1
%PY% scripts\html-to-md.py out\solution.html out\solution.md
if errorlevel 1 exit /b 1

echo OK: out\exam.md und out\solution.md
exit /b 0
