Set-StrictMode -Version Latest

function New-MacroPadVariable { param([string]$Name, [string]$Value) if ($Name -notmatch '^[A-Za-z_][A-Za-z0-9_]*$') { throw 'Variable names use letters, numbers, and underscores, and cannot start with a number.' }; [pscustomobject]@{ name = $Name; value = $Value } }
function Get-MacroPadVariable { param($Configuration, [string]$Name) $matches = @($Configuration.variables | Where-Object { $_.name -ceq $Name }); if ($matches.Count) { $matches[0] } else { $null } }
function Set-MacroPadVariable { param($Configuration, [string]$Name, [string]$Value) $existing = Get-MacroPadVariable $Configuration $Name; if ($existing) { $existing.value = $Value; return $existing }; $item = New-MacroPadVariable $Name $Value; $Configuration.variables = @($Configuration.variables) + $item; $item }
function Remove-MacroPadVariable { param($Configuration, [string]$Name) $Configuration.variables = @($Configuration.variables | Where-Object { $_.name -cne $Name }) }
function ConvertTo-MacroPadShellLiteral { param([string]$Value) "'" + ($Value -replace "'", "''") + "'" }
function Resolve-MacroPadVariables {
    param($Configuration, [string]$Text, [ValidateSet('literal','shell')][string]$Mode = 'literal')
    if ($null -eq $Text) { return '' }
    if ($Text -match '\$\{[^}]*\$\{') { throw 'Nested variable syntax is not supported.' }
    $result = [regex]::Replace($Text, '\$\{([^}]+)\}', {
        param($match)
        $name = $match.Groups[1].Value
        if ($name -notmatch '^[A-Za-z_][A-Za-z0-9_]*$') { throw "Invalid variable syntax: `${$name}" }
        $variable = Get-MacroPadVariable $Configuration $name
        if (-not $variable) { throw "Undefined variable: $name" }
        if ($Mode -eq 'shell') { ConvertTo-MacroPadShellLiteral ([string]$variable.value) } else { [string]$variable.value }
    })
    if ($result -match '\$\{') { throw 'Unclosed variable syntax.' }
    $result
}
function Get-MacroPadVariableUsages { param($Configuration, [string]$Name) $token = '${' + $Name + '}'; $uses = @(); foreach ($profile in @($Configuration.profiles)) { foreach ($button in @($profile.buttons)) { if (($button | ConvertTo-Json -Depth 8) -like "*$token*") { $uses += "Button: $($profile.name) / $($button.label)" } } }; foreach ($macro in @($Configuration.macros)) { if (($macro | ConvertTo-Json -Depth 8) -like "*$token*") { $uses += "Macro: $($macro.name)" } }; $uses }
