@echo off
setlocal
REM Einmaliges Online-Setup. Die spaetere Uebersetzung ist vollstaendig lokal.
REM Modell: Google TranslateGemma 4B, Ollama Q4_K_M, ca. 3.3 GB.
cd /d "%~dp0"

where ollama >nul 2>&1
if errorlevel 1 (
  echo FEHLER: Ollama ist nicht installiert.
  echo Installation: https://ollama.com/download/windows
  echo Danach dieses Skript erneut starten.
  exit /b 1
)

echo [R070.5] Lade TranslateGemma 4B einmalig lokal herunter ^(~3.3 GB^) ...
ollama pull translategemma:4b
if errorlevel 1 exit /b 1

echo.
echo OK. Modell ist lokal gespeichert.
echo Offline-Test: Netzwerk trennen, dann:
echo   translate.ps1 -Languages en,fr -Force
exit /b 0
