Set-StrictMode -Version Latest
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

function New-MacroPadTrayIcon {
    param([scriptblock]$OnShow, [scriptblock]$OnHide, [scriptblock]$OnSettings, [scriptblock]$OnExit, [scriptblock]$GetActiveProfile)
    $menu = New-Object System.Windows.Forms.ContextMenuStrip
    $show = $menu.Items.Add('Show MacroPad'); $show.Add_Click(({ & $OnShow }).GetNewClosure())
    $hide = $menu.Items.Add('Hide MacroPad'); $hide.Add_Click(({ & $OnHide }).GetNewClosure())
    $profile = $menu.Items.Add('Active profile: loading'); $profile.Enabled = $false
    $settings = $menu.Items.Add('Settings'); $settings.Add_Click(({ & $OnSettings }).GetNewClosure())
    $null = $menu.Items.Add('-')
    $exit = $menu.Items.Add('Exit'); $exit.Add_Click(({ & $OnExit }).GetNewClosure())
    $tray = New-Object System.Windows.Forms.NotifyIcon
    $tray.Text = 'MacroPad'
    $tray.Icon = [System.Drawing.SystemIcons]::Application
    $tray.ContextMenuStrip = $menu
    $tray.Visible = $true
    $tray.Add_DoubleClick(({ & $OnShow }).GetNewClosure())
    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = 1500
    $timer.Add_Tick(({
        $profile.Text = 'Active profile: ' + (& $GetActiveProfile)
    }).GetNewClosure())
    $timer.Start()
    $tray.Tag = $timer
    $tray
}
