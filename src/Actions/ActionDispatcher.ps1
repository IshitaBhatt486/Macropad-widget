Set-StrictMode -Version Latest

function Get-MacroPadActionTarget {
    param($Button)
    $configuration = $Button.actionConfiguration
    if ($configuration -is [hashtable]) { return [string]$configuration['target'] }
    if ($null -ne $configuration.PSObject.Properties['target']) { return [string]$configuration.target }
    ''
}

function Test-MacroPadAction {
    param([Parameter(Mandatory)]$Button, $Configuration)
    if (-not $Button.enabled) { return }
    $mode = if ($Button.actionType -eq 'shell') { 'shell' } else { 'literal' }
    $target = if ($Configuration) { Resolve-MacroPadVariables $Configuration (Get-MacroPadActionTarget $Button) $mode } else { Get-MacroPadActionTarget $Button }
    if ([string]::IsNullOrWhiteSpace($target)) { throw "'$($Button.label)' needs an action target." }
    switch ($Button.actionType) {
        'application' { if (-not (Test-Path -LiteralPath $target -PathType Leaf)) { throw "Application not found: $target" } }
        'file' { if (-not (Test-Path -LiteralPath $target -PathType Leaf)) { throw "File not found: $target" } }
        'folder' { if (-not (Test-Path -LiteralPath $target -PathType Container)) { throw "Folder not found: $target" } }
        'website' { $uri = $null; if (-not [Uri]::TryCreate($target, [UriKind]::Absolute, [ref]$uri) -or $uri.Scheme -notin @('http', 'https')) { throw 'Website addresses must be a valid http:// or https:// URL.' } }
        'shell' { if ([string]::IsNullOrWhiteSpace($target)) { throw 'Shell commands cannot be empty.' } }
        'macro' { if ([string]::IsNullOrWhiteSpace($target)) { throw 'Select a macro to run.' } }
        default { throw "Action type '$($Button.actionType)' is not available." }
    }
    $true
}

function Show-MacroPadActionError { param([string]$Message) [System.Windows.MessageBox]::Show($Message, 'MacroPad action', 'OK', 'Error') | Out-Null }

function Invoke-MacroPadActionCore {
    param([Parameter(Mandatory)]$Button, $Configuration)
    $mode = if ($Button.actionType -eq 'shell') { 'shell' } else { 'literal' }
    $target = Resolve-MacroPadVariables $Configuration (Get-MacroPadActionTarget $Button) $mode
    $arguments = ''
    if ($Button.actionConfiguration -is [hashtable]) { $arguments = [string]$Button.actionConfiguration['arguments'] } elseif ($null -ne $Button.actionConfiguration.PSObject.Properties['arguments']) { $arguments = [string]$Button.actionConfiguration.arguments }
    if ($arguments) { $arguments = Resolve-MacroPadVariables $Configuration $arguments $mode }
    switch ($Button.actionType) {
        'application' { if ($arguments) { Start-Process -FilePath $target -ArgumentList $arguments | Out-Null } else { Start-Process -FilePath $target | Out-Null } }
        'website' { Start-Process -FilePath $target | Out-Null }
        'file' { Start-Process -FilePath $target | Out-Null }
        'folder' { Start-Process -FilePath 'explorer.exe' -ArgumentList @($target) | Out-Null }
        'shell' { Start-Process -FilePath 'powershell.exe' -ArgumentList @('-NoProfile', '-Command', $target) | Out-Null }
        default { throw "Action type '$($Button.actionType)' cannot be executed directly." }
    }
}

function Invoke-MacroPadAction {
    param([Parameter(Mandatory)]$Button, $Configuration, [System.Windows.Threading.Dispatcher]$Dispatcher)
    if (-not $Button.enabled) { return }
    try {
        Test-MacroPadAction $Button $Configuration
        if ($Button.requiresConfirmation) {
            $choice = [System.Windows.MessageBox]::Show("Run '$($Button.label)'?", 'Confirm action', 'YesNo', 'Question')
            if ($choice -ne 'Yes') { return }
        }
        if ($Button.actionType -eq 'macro') {
            $macro = Get-MacroPadMacro $Configuration (Get-MacroPadActionTarget $Button)
            if (-not $macro) { throw 'The assigned macro no longer exists.' }
            Start-MacroPadExecution $macro $Dispatcher { param($step) $stepButton = New-MacroPadButton -Label $step.label -ActionType $step.actionType -ActionConfiguration $step.actionConfiguration -Enabled $step.enabled; Test-MacroPadAction $stepButton $Configuration | Out-Null; Invoke-MacroPadActionCore $stepButton $Configuration } { param($run) if ($run.Error) { Show-MacroPadActionError "Macro stopped: $($run.Error)"; Write-MacroPadLog Error 'MacroFailed' $run.Error } } | Out-Null
        } else { Invoke-MacroPadActionCore $Button $Configuration }
        Write-MacroPadLog Info 'ActionStarted' "$($Button.actionType): $($Button.label)"
    } catch { Write-MacroPadLog Error 'ActionFailed' "$($Button.actionType): $($_.Exception.Message)"; Show-MacroPadActionError $_.Exception.Message }
}
