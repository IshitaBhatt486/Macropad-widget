$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. "$root\src\Models\Models.ps1"; . "$root\src\Configuration\Configuration.ps1"; . "$root\src\Profiles\ProfileService.ps1"; . "$root\src\Persistence\JsonStore.ps1"; . "$root\src\Variables\VariableService.ps1"; . "$root\src\Actions\ActionDispatcher.ps1"; . "$root\src\Macros\MacroService.ps1"; Add-Type -AssemblyName PresentationFramework; . "$root\src\System\LogService.ps1"
$configuration = Get-MacroPadConfiguration
function Measure-Path { param([string]$Name, [scriptblock]$Work) $watch = [Diagnostics.Stopwatch]::StartNew(); & $Work; $watch.Stop(); [pscustomobject]@{ Path = $Name; Milliseconds = [Math]::Round($watch.Elapsed.TotalMilliseconds, 2) } }
$results = @()
$results += Measure-Path 'Configuration load' { Get-MacroPadConfiguration | Out-Null }
$results += Measure-Path 'Profile switch' { Set-ActiveMacroPadProfile $configuration $configuration.profiles[1].id | Out-Null; Set-ActiveMacroPadProfile $configuration $configuration.profiles[0].id | Out-Null }
$basic = New-MacroPadButton -Label 'Basic shell' -ActionType shell -ActionConfiguration @{ target = 'Write-Output MacroPad' }
$results += Measure-Path 'Basic action dispatch' { Invoke-MacroPadActionCore $basic $configuration }
$macro = New-MacroPadMacro -Name 'Benchmark' -Steps @((New-MacroPadMacroStep -Type action -ActionType shell -ActionConfiguration @{ target = 'Write-Output MacroPad' }))
$results += Measure-Path 'Macro scheduling' { Start-MacroPadExecution $macro ([System.Windows.Threading.Dispatcher]::CurrentDispatcher) { param($step) } | Out-Null }
$results | Format-Table -AutoSize
