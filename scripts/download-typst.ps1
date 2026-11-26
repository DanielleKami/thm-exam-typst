param(
  [string]$Ver = "0.14.2",
  [string]$Dest = "tools\typst",
  [string]$Zip = "typst-x86_64-pc-windows-msvc.zip"
)

$ProgressPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$url = "https://github.com/typst/typst/releases/download/v$Ver/$Zip"
New-Item -ItemType Directory -Force -Path $Dest | Out-Null
Invoke-WebRequest -Uri $url -OutFile (Join-Path $Dest $Zip) -UseBasicParsing
