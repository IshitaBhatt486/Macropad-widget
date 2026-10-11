$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force -Path $dist | Out-Null
$archive = Join-Path $dist 'MacroPad-source.zip'
if (Test-Path $archive) { Remove-Item $archive -Force }
Compress-Archive -Path (Join-Path $root 'src'), (Join-Path $root 'README.md'), (Join-Path $root 'ARCHITECTURE.md') -DestinationPath $archive
Write-Host "Created $archive"
