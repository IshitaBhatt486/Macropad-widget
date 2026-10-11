Set-StrictMode -Version Latest
$script:macroPadLogRoot = Join-Path $PSScriptRoot '..\..\data\logs'
function Write-MacroPadLog {
    param([ValidateSet('Info','Warning','Error')][string]$Level = 'Info', [string]$Event, [string]$Message = '')
    try { New-Item -ItemType Directory -Force -Path $script:macroPadLogRoot | Out-Null; $line = '{0:o} [{1}] {2} {3}' -f [DateTime]::UtcNow,$Level,$Event,($Message -replace "[\r\n]+",' '); Add-Content -LiteralPath (Join-Path $script:macroPadLogRoot 'macropad.log') -Value $line -Encoding UTF8 } catch { }
}
