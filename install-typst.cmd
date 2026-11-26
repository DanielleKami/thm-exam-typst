@echo off
REM Typst 0.14.2 portable nach tools\typst\ (ohne Docker)
cd /d "%~dp0"
set VER=0.14.2
set ZIP=typst-x86_64-pc-windows-msvc.zip
set URL=https://github.com/typst/typst/releases/download/v%VER%/%ZIP%
set DEST=tools\typst
set SUB=%DEST%\typst-x86_64-pc-windows-msvc

echo Download Typst %VER% ...
if not exist "%DEST%" mkdir "%DEST%"

where curl >nul 2>&1
if %ERRORLEVEL%==0 (
  curl -fsSL -o "%DEST%\%ZIP%" "%URL%"
) else (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\download-typst.ps1" -Ver %VER% -Dest "%DEST%" -Zip %ZIP%
)

if not exist "%DEST%\%ZIP%" (
  echo FEHLER: Download fehlgeschlagen. Internet pruefen.
  exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -Path '%DEST%\%ZIP%' -DestinationPath '%DEST%' -Force"
del "%DEST%\%ZIP%"

if exist "%SUB%\typst.exe" (
  copy /Y "%SUB%\typst.exe" "%DEST%\typst.exe" >nul
  echo OK: %DEST%\typst.exe
  exit /b 0
)

if exist "%DEST%\typst.exe" (
  echo OK: %DEST%\typst.exe
  exit /b 0
)

echo FEHLER: typst.exe nicht gefunden nach Entpacken.
exit /b 1
