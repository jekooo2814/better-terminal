$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
. (Join-Path $PSScriptRoot 'tui.ps1')

$Root = Get-LainRoot
$e = [char]27

if([Console]::IsInputRedirected -or [Console]::IsOutputRedirected){
    Write-Host 'The Better Terminal selector needs an interactive terminal. Use: better-terminal -h or better-terminal <command>.'
    return
}

function Get-HubItems {
    param($Config, $Theme)
    $artValue = 'Not set'
    if($Config.shell.welcomeArtFile){ $artValue = 'Custom: ' + [IO.Path]::GetFileName([string]$Config.shell.welcomeArtFile) }
    elseif($Config.shell.PSObject.Properties.Name -contains 'welcomeText' -and $Config.shell.welcomeText){ $artValue = 'Inline ASCII text' }
    if($Config.shell.welcomeText -and ([string]$Config.shell.welcomeText).Length -gt 0){ $artValue = 'Inline ASCII text' }
    $wallValue = 'Default cherry grove'
    if($Config.terminal.wallpaperPath){ $wallValue = 'Custom: ' + [IO.Path]::GetFileName([string]$Config.terminal.wallpaperPath) }
    if(!$Config.terminal.wallpaper){ $wallValue = 'Disabled' }
    $statsValue = 'Auto'
    if(Test-Path -LiteralPath (Join-Path $Root 'stats.txt')){
        $statCount = @(Get-Content -LiteralPath (Join-Path $Root 'stats.txt') -ErrorAction SilentlyContinue | Where-Object { $_ -and $_.Trim() -and !$_.Trim().StartsWith('#') }).Count
        $statsValue = 'Custom stats.txt (' + $statCount + ' lines)'
    }
    return @(
        [pscustomobject]@{ Key='theme'; Label='Theme picker'; Value=('Current: ' + [string]$Theme.name) },
        [pscustomobject]@{ Key='customize'; Label='Personalize everything'; Value='Fonts, window, opacity, wallpaper, prompt, widgets' },
        [pscustomobject]@{ Key='font'; Label='Custom font (file / URL)'; Value=('Current: ' + [string]$Config.terminal.fontFamily) },
        [pscustomobject]@{ Key='art'; Label='Welcome media (ASCII, URL, image)'; Value=$artValue },
        [pscustomobject]@{ Key='welcomeStats'; Label='Welcome stats (edit lines)'; Value=$statsValue },
        [pscustomobject]@{ Key='widgets'; Label='Widgets (weather, custom command)'; Value='Dynamic welcome widget lines' },
        [pscustomobject]@{ Key='omp'; Label='Oh My Posh settings'; Value='Segments, time/date, engine' },
        [pscustomobject]@{ Key='wallpaper'; Label='Background image / GIF / video'; Value=$wallValue },
        [pscustomobject]@{ Key='show'; Label='Show current config'; Value='JSON' },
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
    $script:HubItems = @(Get-HubItems $config $theme)
    if($script:HubSelected -ge $script:HubItems.Count){ $script:HubSelected = 0 }
    $size = Get-BtTuiSize
    $contentHeight = [Math]::Max(5, $size[1] - 8)
    $count = $script:HubItems.Count
    $script:HubTop = Get-BtTuiScrollTop $script:HubSelected $count $contentHeight $script:HubTop
    $end = [Math]::Min($count, $script:HubTop + $contentHeight)

    $content = New-Object System.Collections.Generic.List[string]
    for($i = $script:HubTop; $i -lt $end; $i++){
        $item = $script:HubItems[$i]
        $isSelected = ($i -eq $script:HubSelected)
        $label = ([string]$item.Label).PadRight(34)
        $value = [string]$item.Value
        if($isSelected){
            $content.Add($e + '[1;38;2;' + $accent + 'm▸ ' + $label + $e + '[0;38;2;' + $fg + 'm' + $value + $e + '[0m')
        } else {
            $content.Add('  ' + $e + '[2m' + $label + $e + '[0m' + $e + '[38;2;' + $fg + 'm' + $value + $e + '[0m')
        }
    }
    $summary = 'Theme: ' + [string]$theme.name + '  ·  Launch: ' + [string]$config.terminal.launchMode + '  ·  Opacity: ' + [string]$config.terminal.opacity + '%  ·  Font: ' + [string]$config.terminal.fontFamily
    $scrollInfo = 'rows ' + ([Math]::Min($script:HubTop + 1, $count)) + '-' + [Math]::Min($end, $count) + ' / ' + $count
    Show-BtTuiBox -Title 'Better Terminal  ·  Control Center' -Subtitle $summary -Content $content.ToArray() -Help '↑↓ move   PgUp/PgDn   Enter select   Esc exit' -Message ([string]$script:HubMessage) -Accent $accent -Fg $fg -ScrollInfo $scrollInfo
}

function Wait-HubKey {
    param([string]$Text = 'Press any key to return to the menu...')
    Write-Host ''
    Write-Host ('  ' + $e + '[2m' + $Text + $e + '[0m')
    try { $null = [Console]::ReadKey($true) } catch {}
}

function Confirm-Hub {
    param([string]$Question)
    $answer = Read-BtInputLine -Title 'Confirm action' -Hint $Question -Help 'Type y to confirm, or n to cancel'
    return ([string]$answer -match '^(?i)y(es)?$')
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
    $wt = Get-BetterTerminalSettingsPath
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
$script:HubTop = 0
$quit = $false

Start-BtTui
try {
    while(!$quit){
        Show-HubMenu
        $key = [Console]::ReadKey($true)
        $k = [string]$key.Key
        $count = $script:HubItems.Count
        if($count -lt 1){ $quit = $true; break }
        $size = Get-BtTuiSize
        $page = [Math]::Max(1, $size[1] - 9)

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
        if($k -eq 'PageUp'){
            $script:HubSelected = ($script:HubSelected - $page + $count) % $count
            $script:HubMessage = ''
            continue
        }
        if($k -eq 'PageDown'){
            $script:HubSelected = ($script:HubSelected + $page) % $count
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
            'font' {
                & (Join-Path $Root 'font-picker.ps1')
                $script:HubMessage = 'Font settings updated.'
            }
            'art' {
                & (Join-Path $Root 'welcome-media.ps1')
                $script:HubMessage = 'Welcome media updated.'
            }
            'welcomeStats' {
                & (Join-Path $Root 'welcome-stats.ps1')
                $script:HubMessage = 'Welcome stats updated.'
            }
            'widgets' {
                & (Join-Path $Root 'widgets.ps1')
                $script:HubMessage = 'Widgets updated.'
            }
            'omp' {
                & (Join-Path $Root 'omp-settings.ps1')
                $script:HubMessage = 'Oh My Posh settings updated.'
            }
            'wallpaper' {
                $file = Select-LainOpenFile 'Background image, GIF or video' 'Images, GIFs and videos (*.png;*.jpg;*.jpeg;*.gif;*.bmp;*.mp4;*.webm;*.mov;*.mkv;*.avi;*.m4v)|*.png;*.jpg;*.jpeg;*.gif;*.bmp;*.mp4;*.webm;*.mov;*.mkv;*.avi;*.m4v|Images and GIFs (*.png;*.jpg;*.jpeg;*.gif;*.bmp)|*.png;*.jpg;*.jpeg;*.gif;*.bmp|Videos (*.mp4;*.webm;*.mov;*.mkv;*.avi;*.m4v)|*.mp4;*.webm;*.mov;*.mkv;*.avi;*.m4v'
                if($file){
                    try {
                        $cfg = Get-LainConfig $Root
                        Set-LainWallpaperFile $Root $cfg $file | Out-Null
                        $script:HubMessage = 'Background image set.'
                    } catch { $script:HubMessage = 'Background error: ' + $_.Exception.Message }
                }
            }
            'show' {
                & (Join-Path $Root 'customize.ps1') -Show
                Wait-HubKey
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
    $closed = Stop-BtTui
}

if($closed){
    Write-Host ''
    Write-Host '  Better Terminal closed.'
}
