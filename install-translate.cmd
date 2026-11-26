@echo off
setlocal enabledelayedexpansion
REM R070.5 - Einmalige Einrichtung: Python venv, Argos, DE->Zielsprache Modell(e)
REM   install-translate.cmd          -> nur DE->EN (Standard, abwaertskompatibel)
REM   install-translate.cmd fr       -> DE->EN (Pivot-Basis) + EN->FR zusaetzlich
REM
REM Argos hat kein direktes DE-><lang>-Modell fuer alle Sprachen (z. B. kein
REM DE->FR). Fuer solche Sprachen pivotiert Argos automatisch ueber Englisch,
REM WENN sowohl DE->EN als auch EN-><lang> installiert sind - deshalb installiert
REM dieses Skript bei jeder Nicht-EN-Zielsprache zusaetzlich DE->EN mit.
cd /d "%~dp0"

set LANG=%1
if "%LANG%"=="" set LANG=en

set VENV=tools\.venv
set PY=%VENV%\Scripts\python.exe
set PIP=%VENV%\Scripts\pip.exe
set MODEL_DIR=tools\models
set DE_EN_MODEL=%MODEL_DIR%\translate-de_en-1_9.argosmodel
set DE_EN_URL=https://data.argosopentech.com/argospm/v1/translate-de_en-1_9.argosmodel

echo [R070.5] Offline-Uebersetzung einrichten (Ziel: %LANG%) ...

if not exist "%PY%" (
  echo Python venv anlegen ...
  where py >nul 2>&1 && (
    py -3.14 -m venv "%VENV%" 2>nul ^
      || py -3.13 -m venv "%VENV%" 2>nul ^
      || py -3.12 -m venv "%VENV%" 2>nul ^
      || py -3.11 -m venv "%VENV%" 2>nul ^
      || py -3 -m venv "%VENV%"
  )
  if not exist "%PY%" (
    python -m venv "%VENV%"
  )
)

if not exist "%PY%" (
  echo FEHLER: Kein Python gefunden. Python 3.11+ installieren.
  echo Tipp: In PowerShell oder cmd ausfuehren ^(nicht Git Bash^).
  echo   py --list
  exit /b 1
)

echo pip install -r tools\requirements.txt
"%PIP%" install -r tools\requirements.txt -q
if errorlevel 1 exit /b 1

if not exist "%MODEL_DIR%" mkdir "%MODEL_DIR%"

REM DE->EN wird IMMER gebraucht - direkt fuer EN, als Pivot-Basis fuer alles
REM andere (Argos: DE->EN-><lang>, wenn kein direktes DE-><lang> existiert).
if not exist "%DE_EN_MODEL%" (
  echo Sprachpaket DE-^>EN herunterladen ^(einmalig, ~272 MB^) ...
  powershell -NoProfile -Command ^
    "Invoke-WebRequest -Uri '%DE_EN_URL%' -OutFile '%DE_EN_MODEL%'"
  if errorlevel 1 (
    echo FEHLER: Download fehlgeschlagen. Modell manuell nach %DE_EN_MODEL% legen.
    exit /b 1
  )
)
echo Modell DE-^>EN installieren ...
"%PY%" tools\translate.py --install-model "%DE_EN_MODEL%"
if errorlevel 1 exit /b 1

if not "%LANG%"=="en" (
  REM Sprachen mit direktem (nicht pivotiertem) Modell: siehe translate.py,
  REM _DIRECT_CT2_MODELS. Grund: Argos hat kein direktes DE-><lang>-Modell fuer
  REM diese Sprachen - der Pivot ueber Englisch (DE->EN-><lang>) verstaerkt
  REM Fehler aus dem ersten Hop bis zur kompletten Sinnentstellung (siehe
  REM Doc/PRUEFBERICHT.md). Fuer "fr" wird stattdessen das Original-OPUS-MT-
  REM Modell (Helsinki-NLP, Apache-2.0) einmalig nach CTranslate2 konvertiert.
  set "HAS_DIRECT_MODEL="
  if /I "!LANG!"=="fr" set "HAS_DIRECT_MODEL=1"

  if defined HAS_DIRECT_MODEL (
    echo Direktes DE-^>!LANG!-Modell einrichten ^(kein Pivot ueber Englisch^) ...
    "%PY%" tools\translate.py --setup-direct-model !LANG!
    if errorlevel 1 exit /b 1
  ) else (
    REM Fallback fuer Sprachen OHNE direktes Modell: Argos-Pivot ueber
    REM Englisch. Neue Sprache mit Pivot ergaenzen: hier einen weiteren
    REM "if /I "!LANG!"=="xx"" Block mit URL aus dem Argos-Index
    REM (https://raw.githubusercontent.com/argosopentech/argospm-index/main/index.json)
    REM hinzufuegen - oder, falls verfuegbar, besser ein direktes Modell wie
    REM oben in translate.py._DIRECT_CT2_MODELS eintragen (bessere Qualitaet).
    set "EN_LANG_URL="

    if "!EN_LANG_URL!"=="" (
      echo FEHLER: Keine bekannte Modell-Quelle fuer Zielsprache "!LANG!".
      echo Manuell ergaenzen in install-translate.cmd oder Modell manuell installieren:
      echo   tools\.venv\Scripts\python.exe tools\translate.py --install-model DATEI.argosmodel
      exit /b 1
    )

    set "EN_LANG_MODEL=%MODEL_DIR%\translate-en_!LANG!-1_9.argosmodel"
    if not exist "!EN_LANG_MODEL!" (
      echo Sprachpaket EN-^>!LANG! herunterladen ^(einmalig, ~60-300 MB^) ...
      powershell -NoProfile -Command ^
        "Invoke-WebRequest -Uri '!EN_LANG_URL!' -OutFile '!EN_LANG_MODEL!'"
      if errorlevel 1 (
        echo FEHLER: Download fehlgeschlagen. Modell manuell nach !EN_LANG_MODEL! legen.
        exit /b 1
      )
    )
    echo Modell EN-^>!LANG! installieren ...
    "%PY%" tools\translate.py --install-model "!EN_LANG_MODEL!"
    if errorlevel 1 exit /b 1
  )
)

echo.
echo OK. Offline-Uebersetzung bereit ^(Ziel: !LANG!^).
echo   just translate                     - Standard (EN)
echo   .\translate.ps1 -Languages !LANG!   - gezielt diese Sprache
echo   .\build.ps1 -Languages en,!LANG!    - DE + diese Sprache(n) als PDF
exit /b 0
