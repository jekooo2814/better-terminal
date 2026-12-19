param([string]$Name, [switch]$List)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
. (Join-Path $PSScriptRoot 'tui.ps1')
$Root = Get-LainRoot
$themes = @(Get-LainThemes $Root)

if($List){
    $config = Get-LainConfig $Root
    Write-Host 'Available themes:'
    foreach($theme in $themes){
        $mark = if($theme.name -eq $config.theme){ '*' } else { ' ' }
        Write-Host ('  ' + $mark + ' ' + $theme.name + '  ' + [string]$theme.description)
    }
    return
}

if($Name){
    $theme = $themes | Where-Object { $_.name -eq $Name } | Select-Object -First 1
    if(!$theme){
        Write-Host ('Theme not found: ' + $Name)
        Write-Host ('Available: ' + (($themes | ForEach-Object { $_.name }) -join ', '))
        return
    }
    $config = Get-LainConfig $Root
    $config.theme = [string]$theme.name
    Invoke-LainApply $Root $config $theme -SaveConfig -Card
    Write-Host ('Theme set to ' + $theme.name + '.')
    return
}

Invoke-LainThemePicker $Root | Out-Null
