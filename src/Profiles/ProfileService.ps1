Set-StrictMode -Version Latest

function New-MacroPadProfileButtons {
    1..9 | ForEach-Object { New-MacroPadButton -Label "Action $_" -Tooltip "Right-click to configure Action $_" }
}

function Get-ActiveMacroPadProfile {
    param($Configuration)
    @($Configuration.profiles | Where-Object { $_.id -eq $Configuration.activeProfileId })[0]
}

function Set-ActiveMacroPadProfile {
    param($Configuration, [string]$ProfileId)
    if (-not (@($Configuration.profiles | Where-Object { $_.id -eq $ProfileId }))) { throw 'Profile not found.' }
    $Configuration.activeProfileId = $ProfileId
    Get-ActiveMacroPadProfile $Configuration
}

function Add-MacroPadProfile {
    param($Configuration, [Parameter(Mandatory)][string]$Name, [string]$Icon = '')
    if ([string]::IsNullOrWhiteSpace($Name)) { throw 'A profile name is required.' }
    if (@($Configuration.profiles | Where-Object { $_.name -ieq $Name.Trim() }).Count) { throw 'Profile names must be unique.' }
    $profile = New-MacroPadProfile -Name $Name.Trim() -Icon $Icon -Buttons (New-MacroPadProfileButtons)
    $Configuration.profiles = @($Configuration.profiles) + $profile
    $profile
}

function Rename-MacroPadProfile {
    param($Configuration, [string]$ProfileId, [Parameter(Mandatory)][string]$Name)
    $profile = @($Configuration.profiles | Where-Object { $_.id -eq $ProfileId })[0]
    if (-not $profile) { throw 'Profile not found.' }
    if ([string]::IsNullOrWhiteSpace($Name)) { throw 'A profile name is required.' }
    if (@($Configuration.profiles | Where-Object { $_.id -ne $ProfileId -and $_.name -ieq $Name.Trim() }).Count) { throw 'Profile names must be unique.' }
    $profile.name = $Name.Trim(); $profile
}

function Copy-MacroPadProfile {
    param($Configuration, [string]$ProfileId, [string]$Name = '')
    $source = @($Configuration.profiles | Where-Object { $_.id -eq $ProfileId })[0]
    if (-not $source) { throw 'Profile not found.' }
    if ([string]::IsNullOrWhiteSpace($Name)) { $Name = "$($source.name) Copy" }
    $base = $Name.Trim(); $candidate = $base; $number = 2
    while (@($Configuration.profiles | Where-Object { $_.name -ieq $candidate }).Count) { $candidate = "$base $number"; $number++ }
    $buttons = @($source.buttons | ForEach-Object { $clone = $_ | ConvertTo-Json -Depth 8 | ConvertFrom-Json; $clone.id = [guid]::NewGuid().ToString(); $clone })
    $copy = New-MacroPadProfile -Name $candidate -Icon $source.icon -Buttons $buttons -Settings @{}
    $Configuration.profiles = @($Configuration.profiles) + $copy; $copy
}

function Remove-MacroPadProfile {
    param($Configuration, [string]$ProfileId)
    if (@($Configuration.profiles).Count -le 1) { throw 'At least one profile must remain.' }
    $profile = @($Configuration.profiles | Where-Object { $_.id -eq $ProfileId })[0]
    if (-not $profile) { throw 'Profile not found.' }
    $Configuration.profiles = @($Configuration.profiles | Where-Object { $_.id -ne $ProfileId })
    if ($Configuration.activeProfileId -eq $ProfileId) { $Configuration.activeProfileId = $Configuration.profiles[0].id }
    Get-ActiveMacroPadProfile $Configuration
}

function Set-MacroPadProfileIcon {
    param($Configuration, [string]$ProfileId, [string]$Icon)
    $profile = @($Configuration.profiles | Where-Object { $_.id -eq $ProfileId })[0]
    if (-not $profile) { throw 'Profile not found.' }
    $profile.icon = $Icon; $profile
}

function Repair-MacroPadActiveProfile {
    param($Configuration)
    if (-not (Get-ActiveMacroPadProfile $Configuration)) { $Configuration.activeProfileId = @($Configuration.profiles)[0].id }
    Get-ActiveMacroPadProfile $Configuration
}
