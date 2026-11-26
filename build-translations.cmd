@echo off
setlocal
cd /d "%~dp0"

echo Building English and French exam and solution PDFs ...
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "& '%~dp0build.ps1' -Languages @('en','fr') -SkipTranslate -EnOnly -PdfOnly"
set "RESULT=%ERRORLEVEL%"

if not "%RESULT%"=="0" (
  echo PDF build failed with exit code %RESULT%.
) else (
  echo PDF build completed successfully. Files are in out\.
)
exit /b %RESULT%
