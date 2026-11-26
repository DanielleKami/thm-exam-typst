@echo off
REM Behebt oft "error from registry: denied" bei ghcr.io
echo Alte ghcr.io-Anmeldedaten entfernen...
docker logout ghcr.io
echo.
echo Image laden (einmalig, braucht Internet)...
docker pull ghcr.io/typst/typst:0.14.2
if errorlevel 1 (
  echo.
  echo Pull fehlgeschlagen. Alternative: install-typst.cmd
  exit /b 1
)
echo.
echo OK. Jetzt: build-pdf.cmd oder build-html.cmd
exit /b 0
