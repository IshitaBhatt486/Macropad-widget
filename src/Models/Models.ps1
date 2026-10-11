Set-StrictMode -Version Latest

function New-MacroPadButton {
    param(
        [string]$Id = ([guid]::NewGuid().ToString()),
        [string]$Label = 'New Action',
        [string]$Icon = '',
        [ValidateSet('application', 'website', 'file', 'folder', 'shell', 'macro', 'profileSwitch')]
        [string]$ActionType = 'application',
        [object]$ActionConfiguration = @{},
        [hashtable]$Variables = @{},
        [bool]$Enabled = $true,
        [bool]$RequiresConfirmation = $false,
        [string]$Tooltip = ''
    )
    [pscustomobject]@{
        id = $Id; label = $Label; icon = $Icon; actionType = $ActionType
        actionConfiguration = $ActionConfiguration; variables = $Variables; enabled = $Enabled
        requiresConfirmation = $RequiresConfirmation; tooltip = $Tooltip
    }
}

function New-MacroPadProfile {
    param([string]$Id = ([guid]::NewGuid().ToString()), [string]$Name = 'Default', [string]$Icon = '', [object[]]$Buttons = @(), [hashtable]$Settings = @{})
    [pscustomobject]@{ id = $Id; name = $Name; icon = $Icon; buttons = @($Buttons); settings = $Settings }
}

function New-MacroPadConfiguration {
    param([string]$ActiveProfileId, [object[]]$Profiles, [object[]]$Macros = @(), [object[]]$Variables = @())
    [pscustomobject]@{ schemaVersion = 1; activeProfileId = $ActiveProfileId; profiles = @($Profiles); macros = @($Macros); variables = @($Variables); appSettings = @{ startMinimized = $false; alwaysOnTop = $false; hotkey = 'Ctrl+Alt+M'; windowLeft = $null; windowTop = $null; windowWidth = 440; windowHeight = 510 } }
}

function New-MacroPadMacroStep {
    param([string]$Id = ([guid]::NewGuid().ToString()), [ValidateSet('action','delay')][string]$Type = 'action', [string]$Label = 'Action', [string]$ActionType = 'website', [hashtable]$ActionConfiguration = @{ target = 'https://example.com' }, [int]$DelayMilliseconds = 500, [bool]$Enabled = $true)
    [pscustomobject]@{ id = $Id; type = $Type; label = $Label; actionType = $ActionType; actionConfiguration = $ActionConfiguration; delayMilliseconds = $DelayMilliseconds; enabled = $Enabled }
}

function New-MacroPadMacro {
    param([string]$Id = ([guid]::NewGuid().ToString()), [string]$Name = 'New Macro', [object[]]$Steps = @())
    [pscustomobject]@{ id = $Id; name = $Name; steps = @($Steps) }
}
