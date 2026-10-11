Set-StrictMode -Version Latest
$script:macroPadPersistenceRoot = $PSScriptRoot

function Get-MacroPadDataPath { Join-Path $script:macroPadPersistenceRoot '..\..\data\config.json' }
function Get-MacroPadImageDirectory { Join-Path $script:macroPadPersistenceRoot '..\..\data\images' }

function Import-MacroPadButtonImage {
    param([Parameter(Mandatory)][string]$SourcePath)
    if (-not (Test-Path -LiteralPath $SourcePath -PathType Leaf)) { throw 'The selected image no longer exists.' }
    $extension = [IO.Path]::GetExtension($SourcePath).ToLowerInvariant()
    if ($extension -notin @('.png', '.jpg', '.jpeg', '.bmp', '.gif', '.ico')) { throw 'Choose a PNG, JPG, BMP, GIF, or ICO image.' }
    $directory = Get-MacroPadImageDirectory
    New-Item -ItemType Directory -Force -Path $directory | Out-Null
    $fileName = "{0}{1}" -f ([guid]::NewGuid().ToString('N')), $extension
    Copy-Item -LiteralPath $SourcePath -Destination (Join-Path $directory $fileName)
    # Store a relative reference, making export/import portable and avoiding fragile absolute paths.
    "images/$fileName"
}

function Resolve-MacroPadImagePath {
    param([string]$Reference)
    if ([string]::IsNullOrWhiteSpace($Reference)) { return $null }
    $candidate = Join-Path (Split-Path -Parent (Get-MacroPadDataPath)) ($Reference -replace '/', '\\')
    if (Test-Path -LiteralPath $candidate -PathType Leaf) { $candidate } else { $null }
}

function Save-MacroPadConfiguration {
    param([Parameter(Mandatory)]$Configuration, [string]$Path = (Get-MacroPadDataPath))
    Test-MacroPadConfiguration $Configuration | Out-Null
    $directory = Split-Path -Parent $Path
    New-Item -ItemType Directory -Force -Path $directory | Out-Null
    $temporary = "$Path.tmp"
    try { $Configuration | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $temporary -Encoding UTF8; Move-Item -LiteralPath $temporary -Destination $Path -Force } catch { if (Get-Command Write-MacroPadLog -ErrorAction SilentlyContinue) { Write-MacroPadLog Error 'ConfigurationSaveFailed' $_.Exception.Message }; throw "Could not save configuration: $($_.Exception.Message)" }
}

function Export-MacroPadConfiguration {
    param([Parameter(Mandatory)]$Configuration, [Parameter(Mandatory)][string]$Path)
    Test-MacroPadConfiguration $Configuration | Out-Null
    try { $Configuration | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $Path -Encoding UTF8; Write-MacroPadLog Info 'ConfigurationExported' 'Configuration JSON exported.' } catch { throw "Could not export configuration: $($_.Exception.Message)" }
}

function Import-MacroPadConfiguration {
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw 'The selected import file no longer exists.' }
    try { $imported = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json -ErrorAction Stop; Test-MacroPadConfiguration $imported | Out-Null; $imported } catch { throw "Import rejected: $($_.Exception.Message)" }
}

function Copy-MacroPadConfiguration {
    param($Destination, $Source)
    foreach ($property in $Source.PSObject.Properties) { if ($Destination.PSObject.Properties[$property.Name]) { $Destination.$($property.Name) = $property.Value } else { $Destination | Add-Member -NotePropertyName $property.Name -NotePropertyValue $property.Value } }
}

function Get-MacroPadConfiguration {
    param([string]$Path = (Get-MacroPadDataPath))
    if (-not (Test-Path $Path)) { $configuration = New-DefaultConfiguration; Save-MacroPadConfiguration $configuration -Path $Path; return $configuration }
    try { $configuration = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json -ErrorAction Stop } catch {
        $backup = "$Path.corrupt.$([DateTime]::UtcNow.ToString('yyyyMMddHHmmss')).json"
        try { Copy-Item -LiteralPath $Path -Destination $backup -ErrorAction Stop } catch { }
        if (Get-Command Write-MacroPadLog -ErrorAction SilentlyContinue) { Write-MacroPadLog Error 'ConfigurationLoadFailed' $_.Exception.Message }
        throw "Configuration is invalid. A backup was saved as '$backup'. Repair or replace config.json before restarting."
    }
    $requiresSave = $false
    if ($null -eq $configuration.PSObject.Properties['macros']) { $configuration | Add-Member -NotePropertyName macros -NotePropertyValue @(); $requiresSave = $true }
    if ($null -eq $configuration.PSObject.Properties['variables']) { $configuration | Add-Member -NotePropertyName variables -NotePropertyValue @(); $requiresSave = $true }
    if ($null -eq $configuration.PSObject.Properties['appSettings']) { $configuration | Add-Member -NotePropertyName appSettings -NotePropertyValue @{ startMinimized = $false; alwaysOnTop = $false; hotkey = 'Ctrl+Alt+M'; windowLeft = $null; windowTop = $null; windowWidth = 440; windowHeight = 510 }; $requiresSave = $true }
    foreach ($profile in @($configuration.profiles)) {
        foreach ($button in @($profile.buttons)) {
            if ($null -eq $button.PSObject.Properties['enabled']) { $button | Add-Member -NotePropertyName enabled -NotePropertyValue $true; $requiresSave = $true }
        }
    }
    # Upgrade the original single-profile baseline without discarding the user's layout.
    if (@($configuration.profiles).Count -eq 1 -and $configuration.profiles[0].name -eq 'Default') { $configuration.profiles[0].name = 'Robotics'; $requiresSave = $true }
    foreach ($defaultName in @('Robotics', 'Development', 'Media')) {
        if (-not @($configuration.profiles | Where-Object { $_.name -ieq $defaultName }).Count) { Add-MacroPadProfile $configuration -Name $defaultName | Out-Null; $requiresSave = $true }
    }
    if (Set-MacroPadFirefoxDefaults $configuration) { $requiresSave = $true }
    if (-not (Get-ActiveMacroPadProfile $configuration)) { Repair-MacroPadActiveProfile $configuration | Out-Null; $requiresSave = $true }
    Test-MacroPadConfiguration $configuration | Out-Null
    if ($requiresSave) { Save-MacroPadConfiguration $configuration -Path $Path }
    $configuration
}
