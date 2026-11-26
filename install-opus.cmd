@echo off
setlocal
cd /d "%~dp0"

set "VENV=tools\.venv"
set "PY=%VENV%\Scripts\python.exe"

echo [OPUS-MT] Direct DE-to-EN and DE-to-FR, CTranslate2 INT8

if not exist "%PY%" (
  where py >nul 2>&1 && py -3 -m venv "%VENV%"
)
if not exist "%PY%" (
  python -m venv "%VENV%"
)
if not exist "%PY%" (
  echo ERROR: Python 3 not found.
  exit /b 1
)

echo Installing the small local runtime ...
"%PY%" -m pip install -r tools\requirements.txt
if errorlevel 1 exit /b 1

echo Installing direct German-to-English model ...
"%PY%" tools\translate.py --setup-direct-model en
if errorlevel 1 exit /b 1

echo Installing direct German-to-French model ...
"%PY%" tools\translate.py --setup-direct-model fr
if errorlevel 1 exit /b 1

"%PY%" tools\translate.py --check-model --backend opus --lang en
if errorlevel 1 exit /b 1
"%PY%" tools\translate.py --check-model --backend opus --lang fr
if errorlevel 1 exit /b 1

echo.
echo READY: OPUS-MT CTranslate2 INT8 is installed for EN and FR.
echo Runtime translation is fully offline.
exit /b 0
