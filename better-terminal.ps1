$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'core.ps1')

$Root = Get-LainRoot
$e = [char]27

if([Console]::IsInputRedirected -or [Console]::IsOutputRedirected){
    Write-Host 'The Better Terminal selector needs an interactive terminal. Use: better-terminal -h or better-terminal <command>.'
    return
}

function Get-HubWezTermExe {
    $cmd = Get-Command wezterm.exe -ErrorAction SilentlyContinue
    if($cmd -and (Test-Path -LiteralPath $cmd.Source)){ return $cmd.Source }
    $candidates = @(
        'C:\Program Files\WezTerm\wezterm.exe',
        (Join-Path $env:LOCALAPPDATA 'Programs\WezTerm\wezterm.exe'),
        (Join-Path ${env:ProgramFiles(x86)} 'WezTerm\wezterm.exe')
    )
    foreach($candidate in $candidates){
        if($candidate -and (Test-Path -LiteralPath $candidate)){ return $candidate }
    }
    return $null
}

function Get-HubItems {
    param($Config, $Theme, [string]$WezExe)
    $artValue = 'Not set'
    if($Config.shell.welcomeArtFile){ $artValue = 'Set: ' + [IO.Path]::GetFileName([string]$Config.shell.welcomeArtFile) }
    $wallValue = 'Default cherry grove'
    if($Config.terminal.wallpaperPath){ $wallValue = 'Custom: ' + [IO.Path]::GetFileName([string]$Config.terminal.wallpaperPath) }
    if(!$Config.terminal.wallpaper){ $wallValue = 'Disabled' }
    $wezValue = 'Not installed - winget install wez.wezterm'
    if($WezExe){ $wezValue = 'Launch WezTerm' }
    return @(
        [pscustomobject]@{ Key='theme'; Label='Theme picker'; Value=('Current: ' + [string]$Theme.name) },
        [pscustomobject]@{ Key='customize'; Label='Personalize everything'; Value='Fonts, window, opacity, wallpaper, prompt, widgets' },
        [pscustomobject]@{ Key='art'; Label='Custom welcome ASCII/ANSI art'; Value=$artValue },
        [pscustomobject]@{ Key='wallpaper'; Label='Custom background image'; Value=$wallValue },
        [pscustomobject]@{ Key='show'; Label='Show current config'; Value='JSON' },
        [pscustomobject]@{ Key='wezterm'; Label='WezTerm'; Value=$wezValue },
        [pscustomobject]@{ Key='update'; Label='Install / Update Better Terminal'; Value='Keeps your config' },
        [pscustomobject]@{ Key='reset'; Label='Reset to defaults'; Value='Restore default settings' },
        [pscustomobject]@{ Key='doctor'; Label='Doctor / paths'; Value='Install and config locations' },
        [pscustomobject]@{ Key='exit'; Label='Exit'; Value='' }
    )
}

function Show-HubMenu {
    $config = Get-LainConfig $Root
    $theme = Find-LainTheme $Root $config.theme
    if(!$theme){
        $themes = @(Get-LainThemes $Root)
        if($themes.Count -gt 0){ $theme = $themes[0] }
    }
    $accent = ConvertTo-LainRgbString $theme.prompt.user
    $fg = ConvertTo-LainRgbString $theme.scheme.foreground
    $wez = Get-HubWezTermExe
    $script:HubItems = @(Get-HubItems $config $theme $wez)
    if($script:HubSelected -ge $script:HubItems.Count){ $script:HubSelected = 0 }

    [Console]::Clear()
    Write-Host ''
    Write-Host ('  ' + $e + '[1mBetter Terminal' + $e + '[0m  ' + $e + '[2mControl center' + $e + '[0m')
    $summary = 'Theme: ' + [string]$theme.name + '  |  Launch: ' + [string]$config.terminal.launchMode + '  |  Opacity: ' + [string]$config.terminal.opacity + '%'
    Write-Host ('  ' + $e + '[2m' + $summary + $e + '[0m')
    Write-Host ''

    for($i = 0; $i -lt $script:HubItems.Count; $i++){
        $item = $script:HubItems[$i]
        $isSelected = ($i -eq $script:HubSelected)
        $label = ([string]$item.Label).PadRight(36)
        $value = [string]$item.Value
        if($isSelected){
            Write-Host ('  ' + $e + '[1;38;2;' + $accent + 'm> ' + $label + $e + '[0;38;2;' + $accent + 'm' + $value + $e + '[0m')
        } else {
            Write-Host ('    ' + $e + '[2m' + $label + $e + '[0m' + $e + '[38;2;' + $fg + 'm' + $value + $e + '[0m')
        }
    }

    Write-Host ''
    Write-Host ('  ' + $e + '[2mUp/Down move   Enter select   Esc exit' + $e + '[0m')
    $msg = [string]$script:HubMessage
    Write-Host ('  ' + $e + '[38;2;' + $accent + 'm' + $msg + $e + '[0m')
}

function Wait-HubKey {
    param([string]$Text = 'Press any key to return to the menu...')
    Write-Host ''
    Write-Host ('  ' + $e + '[2m' + $Text + $e + '[0m')
    try { $null = [Console]::ReadKey($true) } catch {}
}

function Confirm-Hub {
    param([string]$Question)
    $prev = $true
    try { $prev = [Console]::CursorVisible; [Console]::CursorVisible = $true } catch {}
    Write-Host ''
    $answer = Read-Host ('  ' + $Question + ' [y/N]')
    try { [Console]::CursorVisible = $prev } catch {}
    return ($answer -match '^(?i)y(es)?$')
}

function Read-HubPath {
    param([string]$Title, [string]$Hint, [string]$Current)
    try { [Console]::CursorVisible = $true } catch {}
    [Console]::Clear()
    Write-Host ''
    Write-Host ('  ' + $e + '[1m' + $Title + $e + '[0m')
    Write-Host ('  ' + $e + '[2m' + $Hint + $e + '[0m')
    if($Current){ Write-Host ('  ' + $e + '[2mCurrent: ' + $Current + $e + '[0m') }
    $value = Read-Host '  Path'
    try { [Console]::CursorVisible = $false } catch {}
    $value = ([string]$value).Trim().Trim('"')
    if(!$value){ return '' }
    $value = [Environment]::ExpandEnvironmentVariables($value)
    if(![IO.Path]::IsPathRooted($value)){ $value = Join-Path (Get-Location).Path $value }
    return $value
}

function Show-HubDoctor {
    $wt = Get-LainTerminalSettingsPath
    $wezConfig = Join-Path $env:USERPROFILE '.config\wezterm\wezterm.lua'
    $wezTheme = Join-Path $Root 'wezterm-theme.lua'
    $rows = @(
        @('Install folder', $Root),
        @('Config file', (Join-Path $Root 'config.json')),
        @('WezTerm theme', $wezTheme),
        @('WezTerm config', $wezConfig),
        @('Windows Terminal settings', $wt)
    )
    Write-Host ''
    Write-Host ('  ' + $e + '[1mBetter Terminal ' + $e + '[2m' + $PSScriptRoot + $e + '[0m')
    foreach($row in $rows){
        $path = [string]$row[1]
        $status = 'missing'
        if($path -and (Test-Path -LiteralPath $path)){ $status = 'ok' }
        Write-Host ('  ' + ([string]$row[0]).PadRight(27) + $path + '  [' + $status + ']')
    }
    Write-Host ''
    Write-Host ('  ' + $e + '[2mPowerShell ' + $PSVersionTable.PSVersion.ToString() + ' on ' + [Environment]::OSVersion.VersionString + $e + '[0m')
    Wait-HubKey
}

$script:HubSelected = 0
$script:HubItems = @()
$script:HubMessage = ''
$savedCursor = $true
$quit = $false

try {
    try { $savedCursor = [Console]::CursorVisible; [Console]::CursorVisible = $false } catch {}

    while(!$quit){
        Show-HubMenu
        $key = [Console]::ReadKey($true)
        $k = [string]$key.Key
        $count = $script:HubItems.Count
        if($count -lt 1){ $quit = $true; break }

        if($k -eq 'UpArrow'){
            $script:HubSelected = ($script:HubSelected - 1 + $count) % $count
            $script:HubMessage = ''
            continue
        }
        if($k -eq 'DownArrow'){
            $script:HubSelected = ($script:HubSelected + 1) % $count
            $script:HubMessage = ''
            continue
        }
        if($k -eq 'Escape'){
            $quit = $true
            break
        }
        if($k -ne 'Enter'){ continue }

        $item = $script:HubItems[$script:HubSelected]
        $script:HubMessage = ''
        switch($item.Key){
            'theme' {
                $picked = Invoke-LainThemePicker $Root
                if($picked){ $script:HubMessage = 'Theme applied: ' + [string]$picked.name }
                else { $script:HubMessage = 'Theme unchanged.' }
            }
            'customize' {
                & (Join-Path $Root 'customize.ps1')
                $script:HubMessage = 'Settings saved.'
            }
            'art' {
                $current = [string](Get-LainConfig $Root).shell.welcomeArtFile
                $value = Read-HubPath 'Custom welcome ASCII/ANSI art' 'Enter an ASCII, ANSI or text file. Relative paths are allowed.' $current
                if($value){
                    if(Test-Path -LiteralPath $value){
                        & (Join-Path $Root 'customize.ps1') -ArtFile $value
                        $script:HubMessage = 'Custom welcome art set.'
                    } else {
                        $script:HubMessage = 'File not found: ' + $value
                    }
                }
            }
            'wallpaper' {
                $current = [string](Get-LainConfig $Root).terminal.wallpaperPath
                $value = Read-HubPath 'Custom background image' 'Enter a PNG or JPG path. Relative paths are allowed.' $current
                if($value){
                    if(Test-Path -LiteralPath $value){
                        & (Join-Path $Root 'customize.ps1') -WallpaperFile $value
                        $script:HubMessage = 'Custom background image set.'
                    } else {
                        $script:HubMessage = 'File not found: ' + $value
                    }
                }
            }
            'show' {
                & (Join-Path $Root 'customize.ps1') -Show
                Wait-HubKey
            }
            'wezterm' {
                $wez = Get-HubWezTermExe
                if($wez){
                    Start-Process -FilePath $wez -ArgumentList 'start'
                    $script:HubMessage = 'WezTerm launched.'
                } else {
                    $script:HubMessage = 'WezTerm is not installed. Run: winget install wez.wezterm'
                    Wait-HubKey
                }
            }
            'update' {
                try {
                    & (Join-Path $Root 'install.ps1')
                    Wait-HubKey 'Update finished. Press any key to return to the menu...'
                    $script:HubMessage = 'Update complete.'
                } catch {
                    $script:HubMessage = 'Update failed: ' + $_.Exception.Message
                }
            }
            'reset' {
                if(Confirm-Hub 'Reset all settings to defaults?'){
                    & (Join-Path $Root 'customize.ps1') -Reset
                    $script:HubMessage = 'Settings reset to defaults.'
                } else {
                    $script:HubMessage = 'Reset cancelled.'
                }
            }
            'doctor' {
                Show-HubDoctor
            }
            'exit' {
                $quit = $true
            }
        }
    }
} finally {
    try { [Console]::CursorVisible = $savedCursor } catch {}
    [Console]::Clear()
}

Write-Host ''
Write-Host '  Better Terminal closed.'
