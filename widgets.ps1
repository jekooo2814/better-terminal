$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
. (Join-Path $PSScriptRoot 'tui.ps1')
$Root = Get-LainRoot
$statsFile = Join-Path $Root 'stats.txt'
$utf8 = New-Object System.Text.UTF8Encoding($false)

if([Console]::IsInputRedirected -or [Console]::IsOutputRedirected){
    Write-Host 'The widgets menu needs an interactive terminal.'
    return
}

function Get-WidgetPairs {
    if(!(Test-Path -LiteralPath $statsFile)){ return @() }
    $pairs = @()
    foreach($line in [IO.File]::ReadAllLines($statsFile, [Text.Encoding]::UTF8)){
        $trim = $line.Trim()
        if(!$trim -or $trim.StartsWith('#')){ continue }
        $idx = $trim.IndexOf('=')
        if($idx -ge 0){
            $pairs += [pscustomobject]@{ Label=$trim.Substring(0, $idx).Trim(); Value=$trim.Substring($idx + 1).Trim() }
        }
    }
    return $pairs
}

function Save-WidgetPairs {
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('# Better Terminal welcome stats - managed by better-terminal / tcustomice')
    $lines.Add('# Format: Label=Value   ({shell}, {weather} and {cmd:...} are dynamic)')
    foreach($pair in $script:Pairs){
        $label = ([string]$pair.Label).Replace('=', '').Trim()
        $value = ([string]$pair.Value).Replace("`r", ' ').Replace("`n", ' ').Trim()
        $lines.Add($label + '=' + $value)
    }
    [IO.File]::WriteAllText($statsFile, (($lines -join "`r`n") + "`r`n"), $utf8)
    Update-LainCard $Root
}

$script:Pairs = @(Get-WidgetPairs)
$selected = 0
$message = ''
$quit = $false
$accent = '207;170;255'
$fg = '225;227;250'

function Get-WidgetTheme {
    $cfg = Get-LainConfig $Root
    $theme = Find-LainTheme $Root $cfg.theme
    if(!$theme){ $themes = @(Get-LainThemes $Root); if($themes.Count){ $theme = $themes[0] } }
    if($theme){
        $script:Accent = ConvertTo-LainRgbString $theme.prompt.user
        $script:Fg = ConvertTo-LainRgbString $theme.scheme.foreground
    } else { $script:Accent = '207;170;255'; $script:Fg = '225;227;250' }
}
Get-WidgetTheme

function Test-WeatherOn {
    foreach($pair in $script:Pairs){ if([string]$pair.Value -match '\{weather\}'){ return $true } }
    return $false
}

function Get-WidgetItems {
    $cfg = Get-LainConfig $Root
    $loc = [string]$cfg.shell.weatherLocation
    if(!$loc){ $loc = 'Auto (from IP)' }
    return @(
        [pscustomobject]@{ Key='weatherToggle'; Label='Weather widget'; Value=$(if(Test-WeatherOn){ 'On' } else { 'Off' }) },
        [pscustomobject]@{ Key='weatherLocation'; Label='Weather location'; Value=$loc },
        [pscustomobject]@{ Key='weatherRefresh'; Label='Refresh weather now'; Value='Fetch current temperature and conditions' },
        [pscustomobject]@{ Key='addCmd'; Label='Add custom command widget'; Value='Run any PowerShell command as a stat line' },
        [pscustomobject]@{ Key='refresh'; Label='Refresh widgets'; Value='Refresh weather and redraw the welcome card' },
        [pscustomobject]@{ Key='remove'; Label='Remove custom widget'; Value='Delete a {cmd:...} widget line' },
        [pscustomobject]@{ Key='back'; Label='Back'; Value='Return to the previous menu' }
    )
}

function Show-WidgetsMenu {
    $e = [char]27
    $size = Get-BtTuiSize
    $contentHeight = [Math]::Max(5, $size[1] - 8)
    $script:Items = @(Get-WidgetItems)
    if($selected -ge $script:Items.Count){ $selected = 0 }
    $top = Get-BtTuiScrollTop $selected $script:Items.Count $contentHeight 0
    $end = [Math]::Min($script:Items.Count, $top + $contentHeight)
    $content = New-Object System.Collections.Generic.List[string]
    for($i = $top; $i -lt $end; $i++){
        $item = $script:Items[$i]
        $isSel = ($i -eq $selected)
        $label = ([string]$item.Label).PadRight(28)
        if($isSel){
            $content.Add($e + '[1;38;2;' + $script:Accent + 'm> ' + $label + $e + '[0;38;2;' + $script:Fg + 'm' + [string]$item.Value + $e + '[0m')
        } else {
            $content.Add('  ' + $e + '[2m' + $label + $e + '[0m' + $e + '[38;2;' + $script:Fg + 'm' + [string]$item.Value + $e + '[0m')
        }
    }
    $weather = Get-LainWeatherText $Root
    $subtitle = 'Widgets appear under system stats in the welcome card'
    if($weather){ $subtitle += '  |  Weather cache: ' + $weather }
    Show-BtTuiBox -Title 'Better Terminal  -  Widgets' -Subtitle $subtitle -Content $content.ToArray() -Help 'Up/Down move   Enter select   Esc back' -Message $message -Accent $script:Accent -Fg $script:Fg
}

function Read-WidgetInput {
    param([string]$Title, [string]$Hint, [string]$Help)
    return (Read-BtInputLine -Title $Title -Hint $Hint -Help $Help -Accent $script:Accent -Fg $script:Fg)
}

function Invoke-RemoveCustomWidget {
    $custom = @()
    foreach($pair in $script:Pairs){ if([string]$pair.Value -match '\{cmd:'){ $custom += $pair } }
    if($custom.Count -eq 0){ $script:Message = 'There are no custom command widgets to remove.'; return }
    $sel = 0
    $msg = ''
    while($true){
        $e = [char]27
        $content = New-Object System.Collections.Generic.List[string]
        for($i = 0; $i -lt $custom.Count; $i++){
            $pair = $custom[$i]
            $resolved = Resolve-LainStatValue $Root ([string]$pair.Value)
            $label = ([string]$pair.Label).PadRight(14)
            if($i -eq $sel){
                $content.Add($e + '[1;38;2;' + $script:Accent + 'm> ' + $label + $e + '[0;38;2;' + $script:Fg + 'm' + $resolved + $e + '[0m')
            } else {
                $content.Add('  ' + $e + '[2m' + $label + $e + '[0m' + $e + '[38;2;' + $script:Fg + 'm' + $resolved + $e + '[0m')
            }
        }
        Show-BtTuiBox -Title 'Better Terminal  -  Remove custom widget' -Subtitle 'Pick a command widget and press Enter to delete it' -Content $content.ToArray() -Help 'Up/Down move   Enter delete   Esc back' -Message $msg -Accent $script:Accent -Fg $script:Fg
        $key = [Console]::ReadKey($true)
        $k = [string]$key.Key
        if($k -eq 'UpArrow'){ $sel = ($sel - 1 + $custom.Count) % $custom.Count; continue }
        if($k -eq 'DownArrow'){ $sel = ($sel + 1) % $custom.Count; continue }
        if($k -eq 'Escape'){ return }
        if($k -ne 'Enter'){ continue }
        $target = $custom[$sel]
        $newList = @()
        foreach($pair in $script:Pairs){
            if($pair.Label -eq $target.Label -and $pair.Value -eq $target.Value){ continue }
            $newList += $pair
        }
        $script:Pairs = $newList
        Save-WidgetPairs
        $script:Message = 'Widget removed.'
        return
    }
}

Start-BtTui
try {
    while(!$quit){
        Show-WidgetsMenu
        $key = [Console]::ReadKey($true)
        $k = [string]$key.Key
        if($k -eq 'UpArrow'){ $selected = ($selected - 1 + $script:Items.Count) % $script:Items.Count; $message = ''; continue }
        if($k -eq 'DownArrow'){ $selected = ($selected + 1) % $script:Items.Count; $message = ''; continue }
        if($k -eq 'Escape'){ $quit = $true; break }
        if($k -ne 'Enter'){ continue }
        $item = $script:Items[$selected]
        $message = ''
        $cfg = Get-LainConfig $Root
        switch($item.Key){
            'weatherToggle' {
                if(Test-WeatherOn){
                    $newList = @()
                    foreach($pair in $script:Pairs){ if([string]$pair.Value -notmatch '\{weather\}'){ $newList += $pair } }
                    $script:Pairs = $newList
                    Save-WidgetPairs
                    $message = 'Weather widget disabled.'
                } else {
                    $cfg = Get-LainConfig $Root
                    try {
                        $weather = Update-LainWeather $Root ([string]$cfg.shell.weatherLocation)
                        $script:Pairs = @($script:Pairs) + @([pscustomobject]@{ Label='Weather'; Value='{weather}' })
                        Save-WidgetPairs
                        $message = 'Weather widget enabled: ' + $weather
                    } catch { $message = 'Weather error: ' + $_.Exception.Message }
                }
            }
            'weatherLocation' {
                $value = Read-WidgetInput -Title 'Weather location' -Hint 'Type a city (for example Madrid, London, Tokyo) or AUTO for your IP location' -Help ('Current: ' + [string]$cfg.shell.weatherLocation)
                $value = ([string]$value).Trim()
                if($value){
                    if($value -match '^(?i)auto$'){ $cfg.shell.weatherLocation = '' } else { $cfg.shell.weatherLocation = $value }
                    Save-LainConfig $Root $cfg
                    if(Test-WeatherOn){
                        try { $weather = Update-LainWeather $Root ([string]$cfg.shell.weatherLocation); Update-LainCard $Root; $message = 'Location saved and weather refreshed: ' + $weather }
                        catch { $message = 'Location saved. Weather error: ' + $_.Exception.Message }
                    } else { $message = 'Weather location saved.' }
                }
            }
            'weatherRefresh' {
                try {
                    $weather = Update-LainWeather $Root ([string]$cfg.shell.weatherLocation)
                    Update-LainCard $Root
                    $message = 'Weather refreshed: ' + $weather
                } catch { $message = 'Weather error: ' + $_.Exception.Message }
            }
            'addCmd' {
                $label = ([string](Read-WidgetInput -Title 'Custom widget label' -Hint 'For example: Uptime, Date, Processes, Battery' -Help 'Type a label and press Enter')).Trim()
                if($label){
                    $cmd = ([string](Read-WidgetInput -Title ('Command for ' + $label) -Hint 'PowerShell expression, e.g. (Get-Date).ToString("HH:mm") or (Get-Process).Count' -Help 'Runs locally when the card refreshes')).Trim()
                    if($cmd){
                        $result = Resolve-LainStatValue $Root ('{cmd:' + $cmd + '}')
                        if($result -eq 'error'){ $message = 'That command failed. Check the syntax and try again.' }
                        else {
                            $script:Pairs = @($script:Pairs) + @([pscustomobject]@{ Label=$label; Value=('{cmd:' + $cmd + '}') })
                            Save-WidgetPairs
                            $message = 'Widget added: ' + $result
                        }
                    }
                }
            }
            'refresh' {
                try {
                    if(Test-WeatherOn){ Update-LainWeather $Root ([string]$cfg.shell.weatherLocation) | Out-Null }
                    Update-LainCard $Root
                    $message = 'Widgets refreshed.'
                } catch { $message = 'Refresh error: ' + $_.Exception.Message }
            }
            'remove' { Invoke-RemoveCustomWidget }
            'back' { $quit = $true }
        }
    }
} finally {
    Stop-BtTui | Out-Null
}
