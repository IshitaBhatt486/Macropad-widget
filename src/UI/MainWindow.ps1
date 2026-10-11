Set-StrictMode -Version Latest
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName System.Windows.Forms

function Set-MacroPadSleekButtonTemplate {
    param($Button, [int]$CornerRadius = 16)
    $template = @"
<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="{x:Type Button}">
  <Border x:Name="Card" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="$CornerRadius" SnapsToDevicePixels="True">
    <Border.Effect><DropShadowEffect ShadowDepth="3" Direction="270" Opacity="0.16" BlurRadius="14" Color="#7A4C70" /></Border.Effect>
    <ContentPresenter Content="{TemplateBinding Content}" ContentTemplate="{TemplateBinding ContentTemplate}" ContentStringFormat="{TemplateBinding ContentStringFormat}" HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="{TemplateBinding VerticalContentAlignment}" Margin="{TemplateBinding Padding}" />
  </Border>
  <ControlTemplate.Triggers>
    <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Card" Property="Opacity" Value="0.98" /></Trigger>
    <Trigger Property="IsPressed" Value="True"><Setter TargetName="Card" Property="Opacity" Value="0.88" /></Trigger>
    <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Card" Property="Opacity" Value="0.45" /></Trigger>
  </ControlTemplate.Triggers>
</ControlTemplate>
"@
    $Button.Template = [System.Windows.Markup.XamlReader]::Parse($template)
    $Button.UseLayoutRounding = $true
}

function New-MacroPadTextBox { param([string]$Text = '', [bool]$MultiLine = $false)
    $box = New-Object System.Windows.Controls.TextBox
    $box.Text = $Text; $box.Margin = '0,4,0,10'; $box.Padding = '8,6,8,6'; $box.Background = '#20242B'; $box.Foreground = '#F2F4F7'; $box.BorderBrush = '#454C57'
    if ($MultiLine) { $box.AcceptsReturn = $true; $box.Height = 70; $box.TextWrapping = 'Wrap'; $box.VerticalScrollBarVisibility = 'Auto' }
    $box
}

function Show-MacroPadSettings {
    param($Owner, $Configuration, [scriptblock]$OnSaved)
    $settings = $Configuration.appSettings; $dialog = New-Object System.Windows.Window; $dialog.Title = 'Settings'; $dialog.Owner = $Owner; $dialog.Width = 360; $dialog.Height = 270; $dialog.Background = '#17191D'; $dialog.Foreground = '#F2F4F7'; $dialog.WindowStartupLocation = 'CenterOwner'
    $panel = New-Object System.Windows.Controls.StackPanel; $panel.Margin = '22'
    $start = New-Object System.Windows.Controls.CheckBox; $start.Content = 'Start minimized to tray'; $start.IsChecked = [bool]$settings.startMinimized; $panel.Children.Add($start) | Out-Null
    $top = New-Object System.Windows.Controls.CheckBox; $top.Content = 'Keep MacroPad above other windows'; $top.IsChecked = [bool]$settings.alwaysOnTop; $top.Margin = '0,10,0,4'; $panel.Children.Add($top) | Out-Null
    $hotkey = New-MacroPadTextBox ([string]$settings.hotkey); Add-MacroPadEditorField $panel 'SHOW / HIDE SHORTCUT' $hotkey
    $save = New-Object System.Windows.Controls.Button; $save.Content = 'Save settings'; $save.Padding = '10,6,10,6'; $save.Background = '#3D72C4'; $save.Foreground = 'White'; $panel.Children.Add($save) | Out-Null
    $transfer = New-Object System.Windows.Controls.StackPanel; $transfer.Orientation = 'Horizontal'; $transfer.Margin = '0,10,0,0'; $export = New-Object System.Windows.Controls.Button; $export.Content = 'Export JSON'; $export.Margin = '0,0,6,0'; $import = New-Object System.Windows.Controls.Button; $import.Content = 'Import JSON'; $transfer.Children.Add($export) | Out-Null; $transfer.Children.Add($import) | Out-Null; $panel.Children.Add($transfer) | Out-Null
    $save.Add_Click(( { try { ConvertTo-MacroPadHotkey $hotkey.Text | Out-Null; $settings.startMinimized = [bool]$start.IsChecked; $settings.alwaysOnTop = [bool]$top.IsChecked; $settings.hotkey = $hotkey.Text; $Owner.Topmost = $settings.alwaysOnTop; & $OnSaved; $dialog.Close(); [System.Windows.MessageBox]::Show('Shortcut changes apply after restarting MacroPad.', 'Settings') | Out-Null } catch { [System.Windows.MessageBox]::Show($_.Exception.Message, 'Settings') | Out-Null } }).GetNewClosure())
    $export.Add_Click(( { $picker = New-Object System.Windows.Forms.SaveFileDialog; $picker.Filter = 'MacroPad JSON|*.json'; $picker.FileName = 'macropad-export.json'; if ($picker.ShowDialog() -eq 'OK') { try { Export-MacroPadConfiguration $Configuration $picker.FileName; [System.Windows.MessageBox]::Show('Configuration exported.', 'MacroPad') | Out-Null } catch { [System.Windows.MessageBox]::Show($_.Exception.Message, 'Export') | Out-Null } } }).GetNewClosure())
    $import.Add_Click(( { $picker = New-Object System.Windows.Forms.OpenFileDialog; $picker.Filter = 'MacroPad JSON|*.json'; if ($picker.ShowDialog() -eq 'OK') { try { $incoming = Import-MacroPadConfiguration $picker.FileName; Copy-MacroPadConfiguration $Configuration $incoming; & $OnSaved; [System.Windows.MessageBox]::Show('Configuration imported. Reopen the widget to refresh its layout.', 'MacroPad') | Out-Null } catch { [System.Windows.MessageBox]::Show($_.Exception.Message, 'Import') | Out-Null } } }).GetNewClosure())
    $dialog.Content = $panel; [void]$dialog.ShowDialog()
}

function Add-MacroPadEditorField { param($Panel, [string]$Label, $Control)
    $caption = New-Object System.Windows.Controls.TextBlock; $caption.Text = $Label; $caption.Foreground = '#B8C0CC'; $caption.FontSize = 12
    $Panel.Children.Add($caption) | Out-Null; $Panel.Children.Add($Control) | Out-Null
}

function Show-MacroPadButtonEditor {
    param($Owner, $Button, $Configuration, [scriptblock]$OnSaved)
    $dialog = New-Object System.Windows.Window
    $dialog.Title = "Configure $($Button.label)"; $dialog.Width = 480; $dialog.Height = 650; $dialog.MinHeight = 540
    $dialog.WindowStartupLocation = 'CenterOwner'; $dialog.Owner = $Owner; $dialog.Background = '#17191D'; $dialog.Foreground = '#F2F4F7'
    $scroll = New-Object System.Windows.Controls.ScrollViewer; $scroll.VerticalScrollBarVisibility = 'Auto'; $scroll.Margin = '22'
    $panel = New-Object System.Windows.Controls.StackPanel
    $label = New-MacroPadTextBox $Button.label; Add-MacroPadEditorField $panel 'LABEL' $label
    $tooltip = New-MacroPadTextBox $Button.tooltip; Add-MacroPadEditorField $panel 'TOOLTIP' $tooltip
    $type = New-Object System.Windows.Controls.ComboBox; $type.Margin = '0,4,0,10'; $type.Padding = '8,5,8,5'; $type.Background = '#20242B'; $type.Foreground = '#F2F4F7'
    @('application','website','file','folder','shell','macro') | ForEach-Object { [void]$type.Items.Add($_) }; $type.SelectedItem = $Button.actionType
    Add-MacroPadEditorField $panel 'ACTION TYPE' $type
    $target = New-MacroPadTextBox (Get-MacroPadActionTarget $Button) -MultiLine ($Button.actionType -eq 'shell'); Add-MacroPadEditorField $panel 'ACTION TARGET OR COMMAND' $target
    $existingArguments = if ($Button.actionConfiguration -is [hashtable]) { [string]$Button.actionConfiguration['arguments'] } elseif ($null -ne $Button.actionConfiguration.PSObject.Properties['arguments']) { [string]$Button.actionConfiguration.arguments } else { '' }
    $arguments = New-MacroPadTextBox $existingArguments; Add-MacroPadEditorField $panel 'APPLICATION ARGUMENTS (OPTIONAL)' $arguments
    $macroPicker = New-Object System.Windows.Controls.ComboBox; $macroPicker.Margin = '0,4,0,10'; $macroPicker.DisplayMemberPath = 'name'; $macroPicker.SelectedValuePath = 'id'; @($Configuration.macros) | ForEach-Object { [void]$macroPicker.Items.Add($_) }; $macroPicker.SelectedValue = if ($Button.actionType -eq 'macro') { Get-MacroPadActionTarget $Button } else { '' }
    $macroPicker.Add_SelectionChanged({ param($sender, $event) if ($sender.SelectedValue) { $target.Text = [string]$sender.SelectedValue } })
    Add-MacroPadEditorField $panel 'ASSIGN MACRO (FOR MACRO ACTION)' $macroPicker
    $variablesText = if ($Button.variables) { $Button.variables | ConvertTo-Json -Compress } else { '{}' }
    $variables = New-MacroPadTextBox $variablesText -MultiLine $true; Add-MacroPadEditorField $panel 'VARIABLES (JSON OBJECT)' $variables
    $enabled = New-Object System.Windows.Controls.CheckBox; $enabled.Content = 'Enabled'; $enabled.IsChecked = [bool]$Button.enabled; $enabled.Margin = '0,2,0,8'; $panel.Children.Add($enabled) | Out-Null
    $confirm = New-Object System.Windows.Controls.CheckBox; $confirm.Content = 'Ask before running'; $confirm.IsChecked = [bool]$Button.requiresConfirmation; $confirm.Margin = '0,2,0,12'; $panel.Children.Add($confirm) | Out-Null
    $imageRow = New-Object System.Windows.Controls.StackPanel; $imageRow.Orientation = 'Horizontal'; $imageRow.Margin = '0,0,0,16'
    $imageText = New-Object System.Windows.Controls.TextBlock; $imageText.Text = if ($Button.icon) { $Button.icon } else { 'No custom image selected' }; $imageText.Width = 310; $imageText.VerticalAlignment = 'Center'; $imageText.TextTrimming = 'CharacterEllipsis'; $imageText.Foreground = '#B8C0CC'
    $browse = New-Object System.Windows.Controls.Button; $browse.Content = 'Choose image'; $browse.Padding = '10,5,10,5'
    $browse.Add_Click({ $picker = New-Object System.Windows.Forms.OpenFileDialog; $picker.Filter = 'Images|*.png;*.jpg;*.jpeg;*.bmp;*.gif;*.ico'; if ($picker.ShowDialog() -eq 'OK') { try { $Button.TagPendingImage = Import-MacroPadButtonImage $picker.FileName; $imageText.Text = $Button.TagPendingImage } catch { [System.Windows.MessageBox]::Show($_.Exception.Message, 'MacroPad') | Out-Null } } })
    $imageRow.Children.Add($imageText) | Out-Null; $imageRow.Children.Add($browse) | Out-Null; Add-MacroPadEditorField $panel 'BUTTON IMAGE' $imageRow
    $buttonRow = New-Object System.Windows.Controls.StackPanel; $buttonRow.Orientation = 'Horizontal'; $buttonRow.HorizontalAlignment = 'Right'
    $reset = New-Object System.Windows.Controls.Button; $reset.Content = 'Reset'; $reset.Margin = '0,0,8,0'; $reset.Padding = '12,6,12,6'
    $cancel = New-Object System.Windows.Controls.Button; $cancel.Content = 'Cancel'; $cancel.Margin = '0,0,8,0'; $cancel.Padding = '12,6,12,6'
    $save = New-Object System.Windows.Controls.Button; $save.Content = 'Save'; $save.Padding = '14,6,14,6'; $save.Background = '#3D72C4'; $save.Foreground = 'White'
    $reset.Add_Click({ $Button.label = 'New Action'; $Button.icon = ''; $Button.actionType = 'application'; $Button.actionConfiguration = @{}; $Button.variables = @{}; $Button.enabled = $true; $Button.requiresConfirmation = $false; $Button.tooltip = ''; & $OnSaved; $dialog.Close() })
    $cancel.Add_Click({ $dialog.Close() })
    $save.Add_Click({
        try {
            if ([string]::IsNullOrWhiteSpace($label.Text)) { throw 'A label is required.' }
            $parsedVariables = $variables.Text | ConvertFrom-Json -ErrorAction Stop
            if ($parsedVariables -isnot [pscustomobject] -and $parsedVariables -isnot [hashtable]) { throw 'Variables must be a JSON object.' }
            $candidate = New-MacroPadButton -Id $Button.id -Label $label.Text.Trim() -Icon $(if ($Button.PSObject.Properties['TagPendingImage']) { $Button.TagPendingImage } else { $Button.icon }) -ActionType $type.SelectedItem -ActionConfiguration @{ target = $target.Text.Trim(); arguments = $arguments.Text } -Variables @{} -Enabled ([bool]$enabled.IsChecked) -RequiresConfirmation ([bool]$confirm.IsChecked) -Tooltip $tooltip.Text.Trim()
            $candidate.variables = $parsedVariables
            if ($candidate.enabled) { Test-MacroPadAction $candidate $Configuration }
            $Button.label = $candidate.label; $Button.icon = $candidate.icon; $Button.actionType = $candidate.actionType; $Button.actionConfiguration = $candidate.actionConfiguration; $Button.variables = $candidate.variables; $Button.enabled = $candidate.enabled; $Button.requiresConfirmation = $candidate.requiresConfirmation; $Button.tooltip = $candidate.tooltip
            if ($Button.PSObject.Properties['TagPendingImage']) { $Button.PSObject.Properties.Remove('TagPendingImage') }
            & $OnSaved; $dialog.Close()
        } catch { [System.Windows.MessageBox]::Show($_.Exception.Message, 'Invalid button configuration', 'OK', 'Error') | Out-Null }
    })
    @($reset, $cancel, $save) | ForEach-Object { $buttonRow.Children.Add($_) | Out-Null }; $panel.Children.Add($buttonRow) | Out-Null
    $scroll.Content = $panel; $dialog.Content = $scroll; [void]$dialog.ShowDialog()
}

function Show-MacroPadVariablesEditor {
    param($Owner, $Configuration, [scriptblock]$OnSaved)
    $dialog = New-Object System.Windows.Window; $dialog.Title = 'Variables'; $dialog.Owner = $Owner; $dialog.Width = 520; $dialog.Height = 420; $dialog.Background = '#17191D'; $dialog.Foreground = '#F2F4F7'; $dialog.WindowStartupLocation = 'CenterOwner'
    $grid = New-Object System.Windows.Controls.Grid; $grid.Margin = '20'; $grid.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition -Property @{ Width = '180' })); $grid.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition -Property @{ Width = '*' }))
    $list = New-Object System.Windows.Controls.ListBox; $list.DisplayMemberPath = 'name'; $list.Background = '#20242B'; $list.Foreground = '#F2F4F7'
    $right = New-Object System.Windows.Controls.StackPanel; [System.Windows.Controls.Grid]::SetColumn($right, 1); $right.Margin = '16,0,0,0'
    $name = New-MacroPadTextBox ''; Add-MacroPadEditorField $right 'NAME' $name; $value = New-MacroPadTextBox ''; Add-MacroPadEditorField $right 'VALUE' $value
    $usage = New-Object System.Windows.Controls.TextBlock; $usage.Text = 'Used by: none'; $usage.TextWrapping = 'Wrap'; $usage.Foreground = '#AEB8C6'; $usage.Margin = '0,4,0,12'; $right.Children.Add($usage) | Out-Null
    $row = New-Object System.Windows.Controls.StackPanel; $row.Orientation = 'Horizontal'; $add = New-Object System.Windows.Controls.Button; $add.Content = 'Add / Save'; $add.Margin = '0,0,6,0'; $delete = New-Object System.Windows.Controls.Button; $delete.Content = 'Delete'; @($add,$delete) | ForEach-Object { $row.Children.Add($_) | Out-Null }; $right.Children.Add($row) | Out-Null
    $refresh = { $list.Items.Clear(); @($Configuration.variables) | ForEach-Object { $list.Items.Add($_) | Out-Null } }.GetNewClosure()
    $list.Add_SelectionChanged(( { $item = $list.SelectedItem; if ($item) { $name.Text = $item.name; $value.Text = $item.value; $usage.Text = 'Used by: ' + ((Get-MacroPadVariableUsages $Configuration $item.name) -join '; ') } }).GetNewClosure())
    $add.Add_Click(( { try { Set-MacroPadVariable $Configuration $name.Text.Trim() $value.Text | Out-Null; & $OnSaved; & $refresh } catch { [System.Windows.MessageBox]::Show($_.Exception.Message, 'Variables') | Out-Null } }).GetNewClosure())
    $delete.Add_Click(( { if ($name.Text) { Remove-MacroPadVariable $Configuration $name.Text.Trim(); & $OnSaved; $name.Text = ''; $value.Text = ''; $usage.Text = 'Used by: none'; & $refresh } }).GetNewClosure())
    & $refresh; $grid.Children.Add($list) | Out-Null; $grid.Children.Add($right) | Out-Null; $dialog.Content = $grid; [void]$dialog.ShowDialog()
}

function Show-MacroPadEditor {
    param($Owner, $Configuration, [scriptblock]$OnSaved)
    if (-not @($Configuration.macros).Count) { $selectedMacro = Add-MacroPadMacro $Configuration 'New Macro' } else { $selectedMacro = @($Configuration.macros)[0] }
    $dialog = New-Object System.Windows.Window; $dialog.Title = 'Macro editor'; $dialog.Owner = $Owner; $dialog.Width = 620; $dialog.Height = 600; $dialog.Background = '#17191D'; $dialog.Foreground = '#F2F4F7'; $dialog.WindowStartupLocation = 'CenterOwner'
    $root = New-Object System.Windows.Controls.Grid; $root.Margin = '20'; $root.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition -Property @{ Width = '2*' })); $root.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition -Property @{ Width = '*' }))
    $left = New-Object System.Windows.Controls.StackPanel; $right = New-Object System.Windows.Controls.StackPanel; [System.Windows.Controls.Grid]::SetColumn($right, 1)
    $name = New-MacroPadTextBox $selectedMacro.name; Add-MacroPadEditorField $left 'MACRO NAME' $name
    $tip = New-Object System.Windows.Controls.TextBlock; $tip.Text = 'Need a longer sequence? Use a shell script or record a macro instead of trying to fit everything into one button.'; $tip.TextWrapping = 'Wrap'; $tip.Foreground = '#AEB8C6'; $tip.FontSize = 12; $tip.Margin = '0,0,0,10'; $left.Children.Add($tip) | Out-Null
    $steps = New-Object System.Windows.Controls.ListBox; $steps.Height = 270; $steps.Background = '#20242B'; $steps.Foreground = '#F2F4F7'; $left.Children.Add($steps) | Out-Null
    $actions = New-Object System.Windows.Controls.StackPanel; $actions.Orientation = 'Horizontal'; $actions.Margin = '0,10,0,0'
    $addAction = New-Object System.Windows.Controls.Button; $addAction.Content = 'Add action'; $addAction.Padding = '10,5,10,5'; $addAction.Margin = '0,0,6,0'
    $addDelay = New-Object System.Windows.Controls.Button; $addDelay.Content = 'Add Delay'; $addDelay.Padding = '10,5,10,5'; $addDelay.Margin = '0,0,6,0'; $addDelay.Background = '#3D72C4'; $addDelay.Foreground = 'White'
    $up = New-Object System.Windows.Controls.Button; $up.Content = 'Up'; $up.Margin = '0,0,4,0'; $down = New-Object System.Windows.Controls.Button; $down.Content = 'Down'; $down.Margin = '0,0,4,0'; $copy = New-Object System.Windows.Controls.Button; $copy.Content = 'Duplicate'; $copy.Margin = '0,0,4,0'; $remove = New-Object System.Windows.Controls.Button; $remove.Content = 'Remove'
    @($addAction,$addDelay,$up,$down,$copy,$remove) | ForEach-Object { $actions.Children.Add($_) | Out-Null }; $left.Children.Add($actions) | Out-Null
    $type = New-Object System.Windows.Controls.ComboBox; @('website','application','file','folder','shell') | ForEach-Object { [void]$type.Items.Add($_) }; $type.Margin = '0,4,0,10'; Add-MacroPadEditorField $right 'STEP ACTION TYPE' $type
    $target = New-MacroPadTextBox ''; Add-MacroPadEditorField $right 'TARGET / COMMAND' $target
    $delay = New-MacroPadTextBox '500'; Add-MacroPadEditorField $right 'DELAY (MS)' $delay
    $enabled = New-Object System.Windows.Controls.CheckBox; $enabled.Content = 'Step enabled'; $enabled.IsChecked = $true; $enabled.Margin = '0,4,0,12'; $right.Children.Add($enabled) | Out-Null
    $apply = New-Object System.Windows.Controls.Button; $apply.Content = 'Apply step edits'; $apply.Padding = '10,5,10,5'; $right.Children.Add($apply) | Out-Null
    $save = New-Object System.Windows.Controls.Button; $save.Content = 'Save macro'; $save.Margin = '0,18,0,6'; $save.Padding = '10,6,10,6'; $save.Background = '#3D72C4'; $save.Foreground = 'White'
    $deleteMacro = New-Object System.Windows.Controls.Button; $deleteMacro.Content = 'Delete macro'; $deleteMacro.Padding = '10,5,10,5'; $right.Children.Add($save) | Out-Null; $right.Children.Add($deleteMacro) | Out-Null
    $state = [pscustomobject]@{ Macro = $selectedMacro }
    $refresh = {
        $steps.Items.Clear(); foreach ($step in @($state.Macro.steps)) { $item = New-Object System.Windows.Controls.ListBoxItem; $item.Tag = $step; $item.Content = if ($step.type -eq 'delay') { "Delay: $($step.delayMilliseconds) ms" } else { "$(if ($step.enabled) { '[On]' } else { '[Off]' }) $($step.actionType): $($step.label)" }; $steps.Items.Add($item) | Out-Null }
    }.GetNewClosure()
    $macroPicker = New-Object System.Windows.Controls.ComboBox; $macroPicker.DisplayMemberPath = 'name'; $macroPicker.Margin = '0,0,0,8'; @($Configuration.macros) | ForEach-Object { [void]$macroPicker.Items.Add($_) }; $macroPicker.SelectedItem = $state.Macro; $left.Children.Insert(0, $macroPicker)
    $macroPicker.Add_SelectionChanged(({
        if ($macroPicker.SelectedItem) { $state.Macro = $macroPicker.SelectedItem; $name.Text = $state.Macro.name; & $refresh }
    }).GetNewClosure())
    $newMacro = New-Object System.Windows.Controls.Button; $newMacro.Content = 'New macro'; $newMacro.Margin = '0,0,0,6'; $newMacro.Padding = '10,5,10,5'; $right.Children.Insert(0, $newMacro)
    $newMacro.Add_Click(({
        $created = Add-MacroPadMacro $Configuration 'New Macro'; [void]$macroPicker.Items.Add($created); $macroPicker.SelectedItem = $created
    }).GetNewClosure())
    $steps.Add_SelectionChanged(({
        $step = $steps.SelectedItem.Tag; if (-not $step) { return }; $enabled.IsChecked = [bool]$step.enabled; if ($step.type -eq 'delay') { $delay.Text = $step.delayMilliseconds; $target.IsEnabled = $false; $type.IsEnabled = $false } else { $type.SelectedItem = $step.actionType; $target.Text = Get-MacroPadActionTarget $step; $target.IsEnabled = $true; $type.IsEnabled = $true }
    }).GetNewClosure())
    $addAction.Add_Click(( { Add-MacroPadMacroStep $state.Macro (New-MacroPadMacroStep -Type action -Label 'Open website' -ActionType website -ActionConfiguration @{ target = 'https://example.com' }) | Out-Null; & $refresh }).GetNewClosure())
    $addDelay.Add_Click(( { Add-MacroPadMacroStep $state.Macro (New-MacroPadMacroStep -Type delay -Label 'Delay' -DelayMilliseconds 500) | Out-Null; & $refresh }).GetNewClosure())
    $up.Add_Click(( { if ($steps.SelectedItem) { Move-MacroPadMacroStep $state.Macro $steps.SelectedItem.Tag.id -1; & $refresh } }).GetNewClosure())
    $down.Add_Click(( { if ($steps.SelectedItem) { Move-MacroPadMacroStep $state.Macro $steps.SelectedItem.Tag.id 1; & $refresh } }).GetNewClosure())
    $copy.Add_Click(( { if ($steps.SelectedItem) { Copy-MacroPadMacroStep $state.Macro $steps.SelectedItem.Tag.id | Out-Null; & $refresh } }).GetNewClosure())
    $remove.Add_Click(( { if ($steps.SelectedItem) { Remove-MacroPadMacroStep $state.Macro $steps.SelectedItem.Tag.id; & $refresh } }).GetNewClosure())
    $apply.Add_Click(( { try { $step = $steps.SelectedItem.Tag; if (-not $step) { throw 'Select a step first.' }; $step.enabled = [bool]$enabled.IsChecked; if ($step.type -eq 'delay') { $step.delayMilliseconds = Test-MacroPadDelay $delay.Text } else { $step.actionType = [string]$type.SelectedItem; $step.actionConfiguration = @{ target = $target.Text.Trim() }; $step.label = $step.actionType }; & $refresh } catch { [System.Windows.MessageBox]::Show($_.Exception.Message, 'Macro step') | Out-Null } }).GetNewClosure())
    $save.Add_Click(( { try { Rename-MacroPadMacro $Configuration $state.Macro.id $name.Text | Out-Null; Test-MacroPadConfiguration $Configuration | Out-Null; & $OnSaved; $dialog.Close() } catch { [System.Windows.MessageBox]::Show($_.Exception.Message, 'Macro') | Out-Null } }).GetNewClosure())
    $deleteMacro.Add_Click(( { Remove-MacroPadMacro $Configuration $state.Macro.id; & $OnSaved; $dialog.Close() }).GetNewClosure())
    & $refresh; $root.Children.Add($left) | Out-Null; $root.Children.Add($right) | Out-Null; $dialog.Content = $root; [void]$dialog.ShowDialog()
}

function Show-MacroPadProfileMenu {
    param($Owner, $Anchor, $Configuration, [scriptblock]$OnChanged, [scriptblock]$OnProfileChanged)
    $popup = New-Object System.Windows.Controls.Primitives.Popup
    $popup.PlacementTarget = $Anchor; $popup.Placement = 'Bottom'; $popup.StaysOpen = $false; $popup.AllowsTransparency = $true
    $surface = New-Object System.Windows.Controls.Border; $surface.Width = 330; $surface.Height = 390; $surface.Background = '#F0181B20'; $surface.BorderBrush = '#505A687A'; $surface.BorderThickness = '1'; $surface.CornerRadius = '10'; $surface.Padding = '12'
    $canvas = New-Object System.Windows.Controls.Canvas
    $profiles = @($Configuration.profiles); $active = Get-ActiveMacroPadProfile $Configuration
    $center = New-Object System.Windows.Controls.Border; $center.Width = 74; $center.Height = 74; $center.CornerRadius = '37'; $center.Background = '#3D72C4'; $center.BorderBrush = '#9BBBF0'; $center.BorderThickness = '2'
    $centerText = New-Object System.Windows.Controls.TextBlock; $centerText.Text = $active.name.Substring(0, [Math]::Min(2, $active.name.Length)).ToUpper(); $centerText.HorizontalAlignment = 'Center'; $centerText.VerticalAlignment = 'Center'; $centerText.FontWeight = 'Bold'; $centerText.Foreground = 'White'; $center.Child = $centerText
    [System.Windows.Controls.Canvas]::SetLeft($center, 116); [System.Windows.Controls.Canvas]::SetTop($center, 124); $canvas.Children.Add($center) | Out-Null
    for ($index = 0; $index -lt $profiles.Count; $index++) {
        $profile = $profiles[$index]; $angle = (2 * [Math]::PI * $index / [Math]::Max(1, $profiles.Count)) - ([Math]::PI / 2)
        $item = New-Object System.Windows.Controls.Button; $item.Width = 92; $item.Height = 54; $item.Tag = $profile.id; $item.ToolTip = $profile.name; $item.Padding = '5'; $item.Background = if ($profile.id -eq $active.id) { '#314C72' } else { '#262C35' }; $item.Foreground = '#F2F4F7'; $item.BorderBrush = if ($profile.id -eq $active.id) { '#91B5E9' } else { '#4A5564' }
        $itemContent = New-Object System.Windows.Controls.StackPanel; $itemContent.HorizontalAlignment = 'Center'
        $iconPath = Resolve-MacroPadImagePath $profile.icon
        if ($iconPath) { $image = New-Object System.Windows.Controls.Image; $image.Width = 20; $image.Height = 20; $image.Stretch = 'Uniform'; $bitmap = New-Object System.Windows.Media.Imaging.BitmapImage; $bitmap.BeginInit(); $bitmap.UriSource = [Uri]$iconPath; $bitmap.CacheOption = 'OnLoad'; $bitmap.EndInit(); $image.Source = $bitmap; $itemContent.Children.Add($image) | Out-Null }
        $caption = New-Object System.Windows.Controls.TextBlock; $caption.Text = $profile.name; $caption.FontSize = 12; $caption.TextAlignment = 'Center'; $caption.TextTrimming = 'CharacterEllipsis'; $caption.MaxWidth = 78; $itemContent.Children.Add($caption) | Out-Null; $item.Content = $itemContent
        $item.Add_MouseEnter({ param($sender, $event) $sender.Background = '#354151' }); $item.Add_MouseLeave({ param($sender, $event) if ($sender.Tag -ne $Configuration.activeProfileId) { $sender.Background = '#262C35' } })
        $item.Add_Click({ param($sender, $event) Set-ActiveMacroPadProfile $Configuration $sender.Tag | Out-Null; & $OnChanged; & $OnProfileChanged; $popup.IsOpen = $false })
        [System.Windows.Controls.Canvas]::SetLeft($item, [Math]::Round(116 + 105 * [Math]::Cos($angle) - 46)); [System.Windows.Controls.Canvas]::SetTop($item, [Math]::Round(130 + 92 * [Math]::Sin($angle) - 27)); $canvas.Children.Add($item) | Out-Null
    }
    $tools = New-Object System.Windows.Controls.StackPanel; $tools.Orientation = 'Horizontal'; $tools.HorizontalAlignment = 'Center'
    $name = New-Object System.Windows.Controls.TextBox; $name.Text = $active.name; $name.Width = 118; $name.Padding = '6,4,6,4'; $name.Margin = '0,0,5,0'; $name.Background = '#20242B'; $name.Foreground = '#F2F4F7'; $name.BorderBrush = '#4A5564'
    $add = New-Object System.Windows.Controls.Button; $add.Content = '+'; $add.ToolTip = 'Create profile'; $add.Margin = '2'; $add.Padding = '8,3,8,3'
    $rename = New-Object System.Windows.Controls.Button; $rename.Content = 'Rename'; $rename.Margin = '2'; $rename.Padding = '7,3,7,3'
    $duplicate = New-Object System.Windows.Controls.Button; $duplicate.Content = 'Copy'; $duplicate.ToolTip = 'Duplicate profile'; $duplicate.Margin = '2'; $duplicate.Padding = '7,3,7,3'
    $delete = New-Object System.Windows.Controls.Button; $delete.Content = 'Delete'; $delete.Margin = '2'; $delete.Padding = '7,3,7,3'
    $icon = New-Object System.Windows.Controls.Button; $icon.Content = 'Icon'; $icon.Margin = '2'; $icon.Padding = '7,3,7,3'
    $add.Add_Click({ try { Add-MacroPadProfile $Configuration $name.Text | Out-Null; & $OnChanged; & $OnProfileChanged; $popup.IsOpen = $false } catch { [System.Windows.MessageBox]::Show($_.Exception.Message, 'Profiles') | Out-Null } })
    $rename.Add_Click({ try { Rename-MacroPadProfile $Configuration $Configuration.activeProfileId $name.Text | Out-Null; & $OnChanged; & $OnProfileChanged; $popup.IsOpen = $false } catch { [System.Windows.MessageBox]::Show($_.Exception.Message, 'Profiles') | Out-Null } })
    $duplicate.Add_Click({ Copy-MacroPadProfile $Configuration $Configuration.activeProfileId | Out-Null; & $OnChanged; & $OnProfileChanged; $popup.IsOpen = $false })
    $delete.Add_Click({ try { Remove-MacroPadProfile $Configuration $Configuration.activeProfileId | Out-Null; & $OnChanged; & $OnProfileChanged; $popup.IsOpen = $false } catch { [System.Windows.MessageBox]::Show($_.Exception.Message, 'Profiles') | Out-Null } })
    $icon.Add_Click({ $picker = New-Object System.Windows.Forms.OpenFileDialog; $picker.Filter = 'Images|*.png;*.jpg;*.jpeg;*.bmp;*.gif;*.ico'; if ($picker.ShowDialog() -eq 'OK') { try { Set-MacroPadProfileIcon $Configuration $Configuration.activeProfileId (Import-MacroPadButtonImage $picker.FileName) | Out-Null; & $OnChanged; & $OnProfileChanged; $popup.IsOpen = $false } catch { [System.Windows.MessageBox]::Show($_.Exception.Message, 'Profiles') | Out-Null } } })
    @($name, $add, $rename, $duplicate, $delete, $icon) | ForEach-Object { $tools.Children.Add($_) | Out-Null }; [System.Windows.Controls.Canvas]::SetLeft($tools, 3); [System.Windows.Controls.Canvas]::SetTop($tools, 330); $canvas.Children.Add($tools) | Out-Null
    $surface.Add_PreviewKeyDown({ param($sender, $event) if ($event.Key -eq 'Escape') { $popup.IsOpen = $false; $event.Handled = $true } })
    $surface.Child = $canvas; $popup.Child = $surface; $popup.IsOpen = $true; $name.Focus() | Out-Null
    $popup
}

function New-MacroPadMonitorWidget {
    param($Window)
    $widget = New-Object System.Windows.Controls.TextBlock
    $widget.Text = 'CPU --%  RAM --%'; $widget.FontSize = 12; $widget.Foreground = '#AEB8C6'; $widget.VerticalAlignment = 'Center'; $widget.Margin = '0,0,10,0'; $widget.ToolTip = 'System usage, refreshed every two seconds'
    $monitor = New-MacroPadSystemMonitor
    $widget.Tag = $monitor
    $state = [pscustomobject]@{ LastSequence = -1L }
    $widget.Resources['MacroPadMonitorState'] = $state
    $refresh = New-Object System.Windows.Threading.DispatcherTimer
    $widget.Resources['MacroPadRefreshTimer'] = $refresh
    $refresh.Interval = [TimeSpan]::FromMilliseconds(350)
    $refresh.Add_Tick(({
        $snapshot = Get-MacroPadSystemStatus $widget.Tag
        if ($snapshot.Sequence -ne $widget.Resources['MacroPadMonitorState'].LastSequence) {
            $widget.Resources['MacroPadMonitorState'].LastSequence = $snapshot.Sequence
            $cpu = if ($snapshot.CpuPercent -ge 0) { "$($snapshot.CpuPercent)%" } else { 'n/a' }
            $ram = if ($snapshot.RamPercent -ge 0) { "$($snapshot.RamPercent)%" } else { 'n/a' }
            $widget.Text = "CPU $cpu  RAM $ram"
        }
    }).GetNewClosure())
    $refresh.Start()
    $Window.Add_Closed(({ $widget.Resources['MacroPadRefreshTimer'].Stop(); Stop-MacroPadSystemMonitor $widget.Tag }).GetNewClosure())
    $widget
}

function New-MacroPadWindow {
    param([Parameter(Mandatory)]$Configuration, [Parameter(Mandatory)][scriptblock]$OnConfigurationChanged)
    $Profile = Get-ActiveMacroPadProfile $Configuration
    $window = New-Object System.Windows.Window
    $window.Title = "MacroPad - $($Profile.name)"; $window.Width = 470; $window.Height = 550; $window.MinWidth = 400; $window.MinHeight = 470
    $window.WindowStartupLocation = 'CenterScreen'; $window.Background = '#FFF7FC'; $window.Foreground = '#3F3652'; $window.ResizeMode = 'CanResize'
    $root = New-Object System.Windows.Controls.DockPanel
    $headerRow = New-Object System.Windows.Controls.DockPanel; $headerRow.Margin = '24,20,24,5'
    $header = New-Object System.Windows.Controls.TextBlock; $header.Text = "MacroPad / $($Profile.name)"; $header.FontSize = 24; $header.FontWeight = 'SemiBold'; $header.Foreground = '#6E4B86'; $header.VerticalAlignment = 'Center'
    $hint = New-Object System.Windows.Controls.TextBlock; $hint.Text = 'Right-click a key to customize'; $hint.Foreground = '#A889A7'; $hint.FontSize = 12; $hint.VerticalAlignment = 'Center'
    $monitorWidget = New-MacroPadMonitorWidget $window
    $profileButton = New-Object System.Windows.Controls.Button; $profileButton.Content = 'P'; $profileButton.ToolTip = 'Profiles'; $profileButton.Width = 32; $profileButton.Height = 32; $profileButton.FontSize = 14; $profileButton.FontWeight = 'Bold'; $profileButton.Background = '#FCE5F2'; $profileButton.Foreground = '#A84F87'; $profileButton.BorderBrush = '#EAB5D2'; $profileButton.Margin = '10,0,0,0'; Set-MacroPadSleekButtonTemplate $profileButton 12
    $profileButton.Add_Click({ $window.Tag = Show-MacroPadProfileMenu $window $profileButton $Configuration $OnConfigurationChanged { Render-Grid } })
    $macroButton = New-Object System.Windows.Controls.Button; $macroButton.Content = 'Macros'; $macroButton.ToolTip = 'Create or edit sequential workflows'; $macroButton.Padding = '9,5,9,5'; $macroButton.Margin = '0,0,6,0'; $macroButton.Background = '#EEE6FF'; $macroButton.Foreground = '#6E4B86'; $macroButton.BorderBrush = '#D3C1F0'; Set-MacroPadSleekButtonTemplate $macroButton 12
    $macroButton.Add_Click({ Show-MacroPadEditor $window $Configuration { & $OnConfigurationChanged; Render-Grid } })
    $variablesButton = New-Object System.Windows.Controls.Button; $variablesButton.Content = 'Vars'; $variablesButton.ToolTip = 'Reusable local values'; $variablesButton.Padding = '9,5,9,5'; $variablesButton.Margin = '0,0,6,0'; $variablesButton.Background = '#E3F7F4'; $variablesButton.Foreground = '#347B78'; $variablesButton.BorderBrush = '#B7E4DF'; Set-MacroPadSleekButtonTemplate $variablesButton 12
    $variablesButton.Add_Click({ Show-MacroPadVariablesEditor $window $Configuration { & $OnConfigurationChanged } })
    [System.Windows.Controls.DockPanel]::SetDock($profileButton, 'Right'); [System.Windows.Controls.DockPanel]::SetDock($macroButton, 'Right'); [System.Windows.Controls.DockPanel]::SetDock($variablesButton, 'Right'); [System.Windows.Controls.DockPanel]::SetDock($hint, 'Right'); [System.Windows.Controls.DockPanel]::SetDock($monitorWidget, 'Right'); $headerRow.Children.Add($profileButton) | Out-Null; $headerRow.Children.Add($macroButton) | Out-Null; $headerRow.Children.Add($variablesButton) | Out-Null; $headerRow.Children.Add($hint) | Out-Null; $headerRow.Children.Add($monitorWidget) | Out-Null; $headerRow.Children.Add($header) | Out-Null
    [System.Windows.Controls.DockPanel]::SetDock($headerRow, 'Top'); $root.Children.Add($headerRow) | Out-Null
    $grid = New-Object System.Windows.Controls.Grid; $grid.Margin = '18,14,18,22'; $grid.Tag = $Profile
    1..3 | ForEach-Object { $grid.RowDefinitions.Add((New-Object System.Windows.Controls.RowDefinition)) }; 1..3 | ForEach-Object { $grid.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition)) }
    function Render-Grid {
        $Profile = Get-ActiveMacroPadProfile $Configuration
        $header.Text = "MacroPad / $($Profile.name)"
        $window.Title = "MacroPad - $($Profile.name)"
        $grid.Children.Clear()
        for ($index = 0; $index -lt 9; $index++) {
            $model = @($Profile.buttons)[$index]; $button = New-Object System.Windows.Controls.Button
            $button.Margin = '6'; $button.Background = '#FFFFFF'; $button.Foreground = '#59486C'; $button.BorderBrush = '#EDD3E3'; $button.BorderThickness = '1'; $button.Padding = '10'; $button.Tag = $model; $button.ToolTip = $model.tooltip; $button.IsEnabled = [bool]$model.enabled; Set-MacroPadSleekButtonTemplate $button
            $content = New-Object System.Windows.Controls.StackPanel; $content.VerticalAlignment = 'Center'; $content.HorizontalAlignment = 'Center'
            $path = Resolve-MacroPadImagePath $model.icon
            if ($path) { $image = New-Object System.Windows.Controls.Image; $image.Width = 38; $image.Height = 38; $image.Margin = '0,0,0,6'; $image.Stretch = 'Uniform'; $bitmap = New-Object System.Windows.Media.Imaging.BitmapImage; $bitmap.BeginInit(); $bitmap.UriSource = [Uri]$path; $bitmap.CacheOption = 'OnLoad'; $bitmap.EndInit(); $image.Source = $bitmap; $content.Children.Add($image) | Out-Null }
            $symbol = New-Object System.Windows.Controls.TextBlock; $symbol.Text = if ($model.actionType -eq 'application' -and $model.label -eq 'Firefox') { 'F' } else { '+' }; $symbol.FontSize = 23; $symbol.FontWeight = 'Bold'; $symbol.Foreground = '#C25C96'; $symbol.TextAlignment = 'Center'; $symbol.Margin = '0,0,0,4'; $content.Children.Add($symbol) | Out-Null
            $text = New-Object System.Windows.Controls.TextBlock; $text.Text = $model.label; $text.TextAlignment = 'Center'; $text.TextTrimming = 'CharacterEllipsis'; $text.FontSize = 14; $text.FontWeight = 'SemiBold'; $text.MaxWidth = 115; $content.Children.Add($text) | Out-Null; $button.Content = $content
            $button.Add_Click({ param($sender, $event) Invoke-MacroPadAction $sender.Tag $Configuration $window.Dispatcher })
            $button.Add_MouseEnter({ param($sender, $event) if ($sender.IsEnabled) { $sender.Background = '#FFF0F8'; $sender.BorderBrush = '#E6A9CC' } })
            $button.Add_MouseLeave({ param($sender, $event) if ($sender.IsEnabled) { $sender.Background = '#FFFFFF'; $sender.BorderBrush = '#EDD3E3' } })
            $button.Add_PreviewMouseLeftButtonDown({ param($sender, $event) if ($sender.IsEnabled) { $sender.Background = '#F7DCEC' } })
            $button.Add_PreviewMouseLeftButtonUp({ param($sender, $event) if ($sender.IsEnabled) { $sender.Background = '#FFF0F8' } })
            $button.Add_MouseRightButtonUp({ param($sender, $event) $event.Handled = $true; Show-MacroPadButtonEditor $window $sender.Tag $Configuration { & $OnConfigurationChanged; Render-Grid } })
            [System.Windows.Controls.Grid]::SetRow($button, [math]::Floor($index / 3)); [System.Windows.Controls.Grid]::SetColumn($button, $index % 3); $grid.Children.Add($button) | Out-Null
        }
    }
    Render-Grid; $root.Children.Add($grid) | Out-Null; $window.Content = $root; $window
}
