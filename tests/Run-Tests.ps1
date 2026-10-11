$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. "$root\src\Models\Models.ps1"
. "$root\src\Configuration\Configuration.ps1"
. "$root\src\Profiles\ProfileService.ps1"
. "$root\src\Persistence\JsonStore.ps1"
. "$root\src\System\SystemMonitor.ps1"
. "$root\src\Macros\MacroService.ps1"
. "$root\src\Variables\VariableService.ps1"
. "$root\src\System\HotkeyService.ps1"
. "$root\src\System\LogService.ps1"
. "$root\src\Actions\ActionDispatcher.ps1"

$failures = @()
function Assert-True([bool]$Condition, [string]$Message) { if (-not $Condition) { $script:failures += $Message } }

$configuration = New-DefaultConfiguration
Assert-True ($configuration.schemaVersion -eq 1) 'Default schema version should be 1.'
Assert-True (@($configuration.profiles).Count -eq 3) 'Default configuration should contain three profiles.'
Assert-True (@($configuration.profiles.name) -contains 'Robotics') 'Robotics should be a default profile.'
Assert-True (@($configuration.profiles.name) -contains 'Development') 'Development should be a default profile.'
Assert-True (@($configuration.profiles.name) -contains 'Media') 'Media should be a default profile.'
Assert-True (@($configuration.profiles[0].buttons).Count -eq 9) 'Default profile should contain nine buttons.'
Assert-True (@($configuration.profiles[0].buttons | Where-Object { $_.label -eq 'Firefox' }).Count -eq 9) 'Default buttons should open Firefox.'
Assert-True (@($configuration.profiles[0].buttons | Where-Object { $_.actionConfiguration.target -like '*firefox.exe' }).Count -eq 9) 'Default Firefox buttons should have a Firefox target.'
Assert-True (Test-MacroPadConfiguration $configuration) 'Default configuration should validate.'

$configuration.profiles[0].buttons = @($configuration.profiles[0].buttons | Select-Object -First 8)
try { Test-MacroPadConfiguration $configuration | Out-Null; $failures += 'Invalid button count should be rejected.' } catch { }

$profileConfiguration = New-DefaultConfiguration
$created = Add-MacroPadProfile $profileConfiguration -Name 'Writing'
Assert-True (@($profileConfiguration.profiles).Count -eq 4) 'Profile creation should add a profile.'
Assert-True (@($created.buttons).Count -eq 9) 'Created profiles should have independent 3x3 layouts.'
Rename-MacroPadProfile $profileConfiguration $created.id 'Focus' | Out-Null
Assert-True ($created.name -eq 'Focus') 'Profiles should be renameable.'
$duplicate = Copy-MacroPadProfile $profileConfiguration $created.id
Assert-True ($duplicate.id -ne $created.id) 'Duplicated profiles need a new ID.'
Assert-True ($duplicate.buttons[0].id -ne $created.buttons[0].id) 'Duplicated buttons need independent IDs.'
$duplicate.buttons[0].label = 'Changed Copy'
Assert-True ($created.buttons[0].label -ne 'Changed Copy') 'Duplicated profile layouts must be independent.'
Set-ActiveMacroPadProfile $profileConfiguration $created.id | Out-Null
Assert-True ($profileConfiguration.activeProfileId -eq $created.id) 'Profile switching should update the active ID.'
$temporaryConfigurationPath = Join-Path ([IO.Path]::GetTempPath()) ("macropad-profile-test-{0}.json" -f [guid]::NewGuid())
Save-MacroPadConfiguration $profileConfiguration -Path $temporaryConfigurationPath
$restarted = Get-MacroPadConfiguration -Path $temporaryConfigurationPath
Assert-True ($restarted.activeProfileId -eq $created.id) 'The active profile should survive restart.'
Remove-MacroPadProfile $restarted $created.id | Out-Null
Assert-True ($restarted.activeProfileId -ne $created.id) 'Deleting the active profile should recover a valid active profile.'
Save-MacroPadConfiguration $restarted -Path $temporaryConfigurationPath
$recovered = Get-MacroPadConfiguration -Path $temporaryConfigurationPath
Assert-True ($null -ne (Get-ActiveMacroPadProfile $recovered)) 'Active-profile recovery should survive restart.'
$monitor = New-MacroPadSystemMonitor
$snapshot = Get-MacroPadSystemStatus $monitor
Assert-True ($null -ne $snapshot) 'System monitor should provide a snapshot without blocking.'
Assert-True ($snapshot.RamPercent -ge -1 -and $snapshot.RamPercent -le 100) 'System monitor RAM metric should be in range or unavailable.'
Stop-MacroPadSystemMonitor $monitor

$macroConfiguration = New-DefaultConfiguration
$macro = Add-MacroPadMacro $macroConfiguration 'Morning setup'
$firstStep = New-MacroPadMacroStep -Type action -Label 'First' -ActionType shell -ActionConfiguration @{ target = 'Write-Output First' }
$delayStep = New-MacroPadMacroStep -Type delay -Label 'Delay' -DelayMilliseconds 500
$lastStep = New-MacroPadMacroStep -Type action -Label 'Last' -ActionType shell -ActionConfiguration @{ target = 'Write-Output Last' }
@($firstStep, $delayStep, $lastStep) | ForEach-Object { Add-MacroPadMacroStep $macro $_ | Out-Null }
Assert-True (Test-MacroPadConfiguration $macroConfiguration) 'Macro configuration should serialize as valid configuration.'
Move-MacroPadMacroStep $macro $lastStep.id -1
Assert-True ($macro.steps[1].id -eq $lastStep.id) 'Macro steps should reorder.'
Move-MacroPadMacroStep $macro $lastStep.id 1
Assert-True ($macro.steps[1].id -eq $delayStep.id) 'Macro step ordering should be restorable.'
Assert-True ((Test-MacroPadDelay 2000) -eq 2000) 'Delay should accept millisecond values.'
try { Test-MacroPadDelay -1 | Out-Null; $failures += 'Negative delay should be rejected.' } catch { }
try { Test-MacroPadDelay 'fast' | Out-Null; $failures += 'Non-numeric delay should be rejected.' } catch { }
$executed = @(); $run = Invoke-MacroPadMacroForTest $macro { param($step) $script:executed += $step.label }
Assert-True ($run.Completed -and $executed.Count -eq 2 -and $executed[0] -eq 'First') 'Macro execution should preserve action order and skip non-blocking delay simulation.'
$cancelled = Invoke-MacroPadMacroForTest $macro { param($step) } { param($run, $step) $run.Cancelled = $true }
Assert-True ($cancelled.Cancelled -and -not $cancelled.Completed) 'Macro execution should honor cancellation.'
$failed = Invoke-MacroPadMacroForTest $macro { param($step) throw 'step failed' }
Assert-True ($failed.Error -eq 'step failed' -and -not $failed.Completed) 'Macro execution should return action errors.'
$macroPath = Join-Path ([IO.Path]::GetTempPath()) ("macropad-macro-test-{0}.json" -f [guid]::NewGuid())
Save-MacroPadConfiguration $macroConfiguration -Path $macroPath
$macroRestarted = Get-MacroPadConfiguration -Path $macroPath
Assert-True (@($macroRestarted.macros).Count -eq 1 -and @($macroRestarted.macros[0].steps).Count -eq 3) 'Macros should persist and reload from JSON.'

$variableConfiguration = New-DefaultConfiguration
Set-MacroPadVariable $variableConfiguration 'PROJECT_DIR' 'C:\Projects\Robot & Tools' | Out-Null
Set-MacroPadVariable $variableConfiguration 'ROBOT_IP' '192.168.1.50' | Out-Null
Assert-True ((Resolve-MacroPadVariables $variableConfiguration 'cd ${PROJECT_DIR}') -eq 'cd C:\Projects\Robot & Tools') 'Literal substitution should preserve special characters.'
Assert-True ((Resolve-MacroPadVariables $variableConfiguration 'ping ${ROBOT_IP}' shell) -eq "ping '192.168.1.50'") 'Shell substitution should quote values as literals.'
Assert-True ((Resolve-MacroPadVariables $variableConfiguration "Write-Output `${PROJECT_DIR}" shell) -eq "Write-Output 'C:\Projects\Robot & Tools'") 'Shell values should not execute special characters as syntax.'
try { Resolve-MacroPadVariables $variableConfiguration '${MISSING}' | Out-Null; $failures += 'Undefined variables should be rejected.' } catch { }
try { Resolve-MacroPadVariables $variableConfiguration '${PROJECT_${ROBOT_IP}}' | Out-Null; $failures += 'Nested variable syntax should be rejected.' } catch { }
try { Resolve-MacroPadVariables $variableConfiguration '${PROJECT_DIR' | Out-Null; $failures += 'Unclosed variable syntax should be rejected.' } catch { }
Assert-True ((ConvertTo-MacroPadHotkey 'Ctrl+Alt+M').Modifiers -eq 3) 'Configurable global hotkeys should parse modifiers.'
try { ConvertTo-MacroPadHotkey 'Ctrl+Alt+F12' | Out-Null; $failures += 'Unsupported hotkey values should be rejected.' } catch { }

$resolvedPathAction = New-MacroPadButton -Label 'Variable path' -ActionType folder -ActionConfiguration @{ target = '${PROJECT_DIR}' }
try { Test-MacroPadAction $resolvedPathAction $variableConfiguration | Out-Null; $failures += 'Resolved nonexistent variable path should be rejected clearly.' } catch { Assert-True ($_.Exception.Message -match 'Folder not found') 'Resolved paths should validate after substitution.' }
$missingVariableAction = New-MacroPadButton -Label 'Missing variable' -ActionType shell -ActionConfiguration @{ target = 'Write-Output ${MISSING}' }
try { Test-MacroPadAction $missingVariableAction $variableConfiguration | Out-Null; $failures += 'Actions with undefined variables should be rejected.' } catch { Assert-True ($_.Exception.Message -match 'Undefined variable') 'Undefined action variables should be explicit.' }
$malformedPath = Join-Path ([IO.Path]::GetTempPath()) ("macropad-bad-{0}.json" -f [guid]::NewGuid())
'{ not valid json' | Set-Content -LiteralPath $malformedPath -Encoding UTF8
try { Get-MacroPadConfiguration -Path $malformedPath | Out-Null; $failures += 'Malformed configuration should be rejected.' } catch { Assert-True ($_.Exception.Message -match 'Configuration is invalid') 'Malformed configuration should have a clear error.' }
$exportPath = Join-Path ([IO.Path]::GetTempPath()) ("macropad-export-{0}.json" -f [guid]::NewGuid())
Export-MacroPadConfiguration $variableConfiguration $exportPath
$importedConfiguration = Import-MacroPadConfiguration $exportPath
Assert-True (@($importedConfiguration.variables).Count -eq 2) 'Exported JSON should import as validated configuration.'

$validFolder = New-MacroPadButton -Label 'Folder' -ActionType folder -ActionConfiguration @{ target = $root }
Assert-True (Test-MacroPadAction $validFolder) 'An existing folder should validate.'
$validFile = New-MacroPadButton -Label 'File' -ActionType file -ActionConfiguration @{ target = (Join-Path $root 'README.md') }
Assert-True (Test-MacroPadAction $validFile) 'An existing file should validate.'
$validApp = New-MacroPadButton -Label 'App' -ActionType application -ActionConfiguration @{ target = (Join-Path $PSHOME 'powershell.exe') }
Assert-True (Test-MacroPadAction $validApp) 'An installed executable should validate.'
$validWebsite = New-MacroPadButton -Label 'Website' -ActionType website -ActionConfiguration @{ target = 'https://example.com' }
Assert-True (Test-MacroPadAction $validWebsite) 'A valid HTTPS address should validate.'
$validShell = New-MacroPadButton -Label 'Shell' -ActionType shell -ActionConfiguration @{ target = 'Write-Output MacroPad' }
Assert-True (Test-MacroPadAction $validShell) 'A non-empty shell command should validate.'
$badWebsite = New-MacroPadButton -Label 'Bad Website' -ActionType website -ActionConfiguration @{ target = 'not a url' }
try { Test-MacroPadAction $badWebsite | Out-Null; $failures += 'Malformed website should be rejected.' } catch { }
$missingFile = New-MacroPadButton -Label 'Missing File' -ActionType file -ActionConfiguration @{ target = 'C:\missing-macropad-file' }
try { Test-MacroPadAction $missingFile | Out-Null; $failures += 'Missing files should be rejected.' } catch { }

if ($failures.Count) { $failures | ForEach-Object { Write-Error $_ }; exit 1 }
Write-Host 'All configuration/model tests passed.'
