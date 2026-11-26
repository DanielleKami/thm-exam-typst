@echo off
setlocal
cd /d "%~dp0"

echo Translating all exercises offline: German to English and French ...
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "& '%~dp0translate.ps1' -Languages @('en','fr') -Force"
set "RESULT=%ERRORLEVEL%"

if not "%RESULT%"=="0" (
  echo Translation failed with exit code %RESULT%.
) else (
  echo Translation completed successfully.
)
exit /b %RESULT%
