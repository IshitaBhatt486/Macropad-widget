Set-StrictMode -Version Latest

function Get-MacroPadFirefoxPath {
    $candidates = @(
        (Join-Path $env:ProgramFiles 'Mozilla Firefox\firefox.exe'),
        (Join-Path ${env:ProgramFiles(x86)} 'Mozilla Firefox\firefox.exe'),
        (Join-Path $env:LOCALAPPDATA 'Mozilla Firefox\firefox.exe')
    ) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
    $installed = @($candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1)
    if ($installed.Count) { return $installed[0] }
    'firefox.exe'
}

function New-DefaultConfiguration {
    $firefox = Get-MacroPadFirefoxPath
    $profiles = @('Robotics', 'Development', 'Media') | ForEach-Object {
        $buttons = 1..9 | ForEach-Object { New-MacroPadButton -Label 'Firefox' -Tooltip 'Open Firefox - right-click to customize' -ActionConfiguration @{ target = $firefox } }
        New-MacroPadProfile -Name $_ -Buttons $buttons
    }
    New-MacroPadConfiguration -ActiveProfileId $profiles[0].id -Profiles $profiles
}

function Set-MacroPadFirefoxDefaults {
    param([Parameter(Mandatory)]$Configuration)
    $firefox = Get-MacroPadFirefoxPath
    $changed = $false
    foreach ($profile in @($Configuration.profiles)) {
        foreach ($button in @($profile.buttons)) {
            $target = if ($button.actionConfiguration -is [hashtable]) { [string]$button.actionConfiguration['target'] } elseif ($button.actionConfiguration.PSObject.Properties['target']) { [string]$button.actionConfiguration.target } else { '' }
            if ($button.label -match '^Action [1-9]$' -and [string]::IsNullOrWhiteSpace($target) -and $button.actionType -eq 'application') {
                $button.label = 'Firefox'; $button.tooltip = 'Open Firefox - right-click to customize'; $button.actionConfiguration = @{ target = $firefox }; $changed = $true
            }
            elseif ($button.label -eq 'Firefox' -and $button.tooltip -like 'Open Firefox*' -and $button.tooltip -ne 'Open Firefox - right-click to customize') {
                $button.tooltip = 'Open Firefox - right-click to customize'; $changed = $true
            }
        }
    }
    $changed
}

function Test-MacroPadConfiguration {
    param([Parameter(Mandatory)]$Configuration)
    if ($Configuration.schemaVersion -ne 1) { throw 'Unsupported configuration schema version.' }
    if (-not $Configuration.profiles -or @($Configuration.profiles).Count -eq 0) { throw 'Configuration needs at least one profile.' }
    $active = @($Configuration.profiles | Where-Object { $_.id -eq $Configuration.activeProfileId })
    if ($active.Count -ne 1) { throw 'The active profile does not exist.' }
    foreach ($profile in @($Configuration.profiles)) {
        if (@($profile.buttons).Count -ne 9) { throw "Profile '$($profile.name)' must contain exactly 9 buttons." }
        foreach ($button in @($profile.buttons)) {
            if ([string]::IsNullOrWhiteSpace($button.id) -or [string]::IsNullOrWhiteSpace($button.label)) { throw 'Buttons require an id and label.' }
            if ($button.actionType -notin @('application','website','file','folder','shell','macro','profileSwitch')) { throw "Unsupported action type '$($button.actionType)'." }
            if ($null -eq $button.enabled) { throw 'Buttons require an enabled state.' }
            if ($null -eq $button.actionConfiguration) { throw 'Buttons require action configuration.' }
        }
    }
    if ($null -eq $Configuration.macros) { throw 'Configuration requires a macro collection.' }
    if ($null -eq $Configuration.variables) { throw 'Configuration requires a variable collection.' }
    foreach ($variable in @($Configuration.variables)) { if ($variable.name -notmatch '^[A-Za-z_][A-Za-z0-9_]*$') { throw 'Invalid variable name.' } }
    foreach ($macro in @($Configuration.macros)) {
        if ([string]::IsNullOrWhiteSpace($macro.id) -or [string]::IsNullOrWhiteSpace($macro.name)) { throw 'Macros require an id and name.' }
        foreach ($step in @($macro.steps)) {
            if ($step.type -notin @('action', 'delay')) { throw 'Macro steps must be actions or delays.' }
            if ($null -eq $step.enabled) { throw 'Macro steps require an enabled state.' }
            if ($step.type -eq 'delay' -and ($step.delayMilliseconds -lt 0 -or $step.delayMilliseconds -gt 3600000)) { throw 'Delay must be between 0 and 3600000 milliseconds.' }
            if ($step.type -eq 'action' -and ($step.actionType -notin @('application','website','file','folder','shell'))) { throw 'Macro action steps use a supported action type.' }
            if ($step.type -eq 'action' -and $null -eq $step.actionConfiguration) { throw 'Macro action steps require action configuration.' }
        }
    }
    $true
}
