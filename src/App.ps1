Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$createdNew = $false
$singleInstance = New-Object System.Threading.Mutex($true, 'Local\MacroPad.Windows.Utility', [ref]$createdNew)
if (-not $createdNew) { [System.Windows.MessageBox]::Show('MacroPad is already running.', 'MacroPad') | Out-Null; exit 0 }
$moduleRoot = $PSScriptRoot
. "$moduleRoot\Models\Models.ps1"
. "$moduleRoot\System\LogService.ps1"
. "$moduleRoot\Configuration\Configuration.ps1"
. "$moduleRoot\Persistence\JsonStore.ps1"
. "$moduleRoot\Profiles\ProfileService.ps1"
. "$moduleRoot\Variables\VariableService.ps1"
. "$moduleRoot\Actions\ActionDispatcher.ps1"
. "$moduleRoot\Macros\MacroService.ps1"
. "$moduleRoot\System\TrayService.ps1"
. "$moduleRoot\System\SystemMonitor.ps1"
. "$moduleRoot\System\HotkeyService.ps1"
. "$moduleRoot\UI\MainWindow.ps1"

try { $configuration = Get-MacroPadConfiguration } catch { Write-MacroPadLog Error 'StartupConfigurationFailure' $_.Exception.Message; [System.Windows.MessageBox]::Show($_.Exception.Message, 'MacroPad startup') | Out-Null; $singleInstance.ReleaseMutex(); $singleInstance.Dispose(); exit 1 }
$saveConfiguration = { Save-MacroPadConfiguration $configuration }
$window = New-MacroPadWindow $configuration $saveConfiguration
$settings = $configuration.appSettings
if ($settings.windowWidth -ge 360) { $window.Width = $settings.windowWidth }; if ($settings.windowHeight -ge 400) { $window.Height = $settings.windowHeight }
if ($null -ne $settings.windowLeft -and $null -ne $settings.windowTop) { $window.Left = $settings.windowLeft; $window.Top = $settings.windowTop }
$window.Topmost = [bool]$settings.alwaysOnTop
$script:isExiting = $false
$script:hotkeyRegistration = $null
$showWindow = { $window.Show(); $window.WindowState = 'Normal'; $window.Activate() }
$hideWindow = { $window.Hide() }
$toggleWindow = { if ($window.IsVisible) { $window.Hide() } else { & $showWindow } }
$openSettings = { Show-MacroPadSettings $window $configuration $saveConfiguration }
$exitApplication = { $script:isExiting = $true; $tray.Tag.Stop(); $tray.Visible = $false; $tray.Dispose(); $window.Close() }
$tray = New-MacroPadTrayIcon -OnShow $showWindow -OnHide $hideWindow -OnSettings $openSettings -OnExit $exitApplication -GetActiveProfile { (Get-ActiveMacroPadProfile $configuration).name }
$window.Add_SourceInitialized(({ try { $script:hotkeyRegistration = Register-MacroPadHotkey $window $settings.hotkey $toggleWindow } catch { $tray.ShowBalloonTip(3000, 'MacroPad shortcut', $_.Exception.Message, 'Warning') } }).GetNewClosure())
$window.Add_Loaded(({ if ($settings.startMinimized) { $window.Hide() } }).GetNewClosure())
$window.Add_LocationChanged(({ if ($window.WindowState -eq 'Normal') { $area = [System.Windows.SystemParameters]::WorkArea; if ([Math]::Abs($window.Left - $area.Left) -lt 12) { $window.Left = $area.Left }; if ([Math]::Abs($window.Top - $area.Top) -lt 12) { $window.Top = $area.Top }; if ([Math]::Abs(($window.Left + $window.Width) - ($area.Left + $area.Width)) -lt 12) { $window.Left = $area.Left + $area.Width - $window.Width } } }).GetNewClosure())
$window.Add_Closing(({ param($sender, $event) $settings.windowLeft = $window.Left; $settings.windowTop = $window.Top; $settings.windowWidth = $window.Width; $settings.windowHeight = $window.Height; Save-MacroPadConfiguration $configuration; if (-not $script:isExiting) { $event.Cancel = $true; $window.Hide() } }).GetNewClosure())
$window.Add_Closed(({ Unregister-MacroPadHotkey $script:hotkeyRegistration; $tray.Tag.Stop(); $tray.Visible = $false; $tray.Dispose(); $singleInstance.ReleaseMutex(); $singleInstance.Dispose() }).GetNewClosure())
[void]$window.ShowDialog()
