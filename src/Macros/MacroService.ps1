Set-StrictMode -Version Latest

function Get-MacroPadMacro { param($Configuration, [string]$MacroId) $matches = @($Configuration.macros | Where-Object { $_.id -eq $MacroId }); if ($matches.Count) { $matches[0] } else { $null } }
function Add-MacroPadMacro { param($Configuration, [string]$Name = 'New Macro') if ([string]::IsNullOrWhiteSpace($Name)) { throw 'A macro name is required.' }; $macro = New-MacroPadMacro -Name $Name.Trim(); $Configuration.macros = @($Configuration.macros) + $macro; $macro }
function Remove-MacroPadMacro { param($Configuration, [string]$MacroId) $macro = Get-MacroPadMacro $Configuration $MacroId; if (-not $macro) { throw 'Macro not found.' }; $Configuration.macros = @($Configuration.macros | Where-Object { $_.id -ne $MacroId }) }
function Rename-MacroPadMacro { param($Configuration, [string]$MacroId, [string]$Name) $macro = Get-MacroPadMacro $Configuration $MacroId; if (-not $macro) { throw 'Macro not found.' }; if ([string]::IsNullOrWhiteSpace($Name)) { throw 'A macro name is required.' }; $macro.name = $Name.Trim(); $macro }
function Add-MacroPadMacroStep { param($Macro, $Step) $Macro.steps = @($Macro.steps) + $Step; $Step }
function Remove-MacroPadMacroStep { param($Macro, [string]$StepId) $Macro.steps = @($Macro.steps | Where-Object { $_.id -ne $StepId }) }
function Move-MacroPadMacroStep { param($Macro, [string]$StepId, [int]$Direction) $steps = @($Macro.steps); $index = [array]::IndexOf([object[]]$steps, @($steps | Where-Object { $_.id -eq $StepId })[0]); $destination = $index + $Direction; if ($index -lt 0 -or $destination -lt 0 -or $destination -ge $steps.Count) { return }; $swap = $steps[$index]; $steps[$index] = $steps[$destination]; $steps[$destination] = $swap; $Macro.steps = $steps }
function Copy-MacroPadMacroStep { param($Macro, [string]$StepId) $source = @($Macro.steps | Where-Object { $_.id -eq $StepId })[0]; if (-not $source) { throw 'Step not found.' }; $clone = $source | ConvertTo-Json -Depth 6 | ConvertFrom-Json; $clone.id = [guid]::NewGuid().ToString(); $Macro.steps = @($Macro.steps) + $clone; $clone }
function Test-MacroPadDelay { param([object]$Milliseconds) $number = 0; if (-not [int]::TryParse([string]$Milliseconds, [ref]$number) -or $number -lt 0 -or $number -gt 3600000) { throw 'Delay must be a whole number from 0 to 3600000 ms.' }; $number }

function Start-MacroPadExecution {
    param($Macro, [System.Windows.Threading.Dispatcher]$Dispatcher, [scriptblock]$ActionRunner, [scriptblock]$OnFinished = {})
    if (-not $Macro) { throw 'Macro not found.' }
    $run = [pscustomobject]@{ Cancelled = $false; Error = ''; Completed = $false; Timer = $null; Dispatcher = $Dispatcher }
    $state = [pscustomobject]@{ Index = 0; Run = $run; Macro = $Macro }
    $timer = New-Object System.Windows.Threading.DispatcherTimer
    $run.Timer = $timer
    $timer.Interval = [TimeSpan]::FromMilliseconds(1)
    $timer.Add_Tick(({
        try {
            if ($state.Run.Cancelled -or $state.Index -ge @($state.Macro.steps).Count) { $timer.Stop(); $state.Run.Completed = -not $state.Run.Cancelled; & $OnFinished $state.Run; return }
            $step = @($state.Macro.steps)[$state.Index]; $state.Index++
            if (-not $step.enabled) { return }
            if ($step.type -eq 'delay') { $timer.Interval = [TimeSpan]::FromMilliseconds((Test-MacroPadDelay $step.delayMilliseconds)); return }
            $timer.Interval = [TimeSpan]::FromMilliseconds(1)
            & $ActionRunner $step
        } catch { $state.Run.Error = $_.Exception.Message; $timer.Stop(); & $OnFinished $state.Run }
    }).GetNewClosure())
    $Dispatcher.Invoke([action]{ $timer.Start() })
    $run
}

function Stop-MacroPadExecution { param($Run) if ($Run) { $Run.Cancelled = $true; if ($Run.Timer) { $Run.Dispatcher.BeginInvoke([action]{ $Run.Timer.Stop() }) | Out-Null }; Write-MacroPadLog Info 'MacroCancelled' 'Macro scheduling stopped; already launched processes remain under user control.' } }

# Deterministic local execution harness used by tests; the production runner above schedules delays without blocking.
function Invoke-MacroPadMacroForTest {
    param($Macro, [scriptblock]$ActionRunner, [scriptblock]$BeforeStep = {})
    $run = [pscustomobject]@{ Cancelled = $false; Error = ''; Completed = $false }
    foreach ($step in @($Macro.steps)) {
        & $BeforeStep $run $step
        if ($run.Cancelled) { return $run }
        try {
            if (-not $step.enabled) { continue }
            if ($step.type -eq 'delay') { Test-MacroPadDelay $step.delayMilliseconds | Out-Null } else { & $ActionRunner $step }
        } catch { $run.Error = $_.Exception.Message; return $run }
    }
    $run.Completed = $true; $run
}
