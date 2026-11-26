@echo off
REM Alle PDFs nach out/ (DE + EN, inkl. Offline-Uebersetzung)
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build.ps1"
exit /b %ERRORLEVEL%
