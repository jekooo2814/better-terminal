$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
. (Join-Path $PSScriptRoot 'tui.ps1')
$Root = Get-LainRoot
if([Console]::IsInputRedirected -or [Console]::IsOutputRedirected){
    Write-Host 'The Oh My Posh settings menu needs an interactive terminal.'
    return
}

$items = @(
    [pscustomobject]@{ Key='engine'; Label='Use Oh My Posh prompt'; Type='bool' },
    [pscustomobject]@{ Key='showUser'; Label='Username segment'; Type='bool' },
    [pscustomobject]@{ Key='showBranch'; Label='Git branch segment'; Type='bool' },
    [pscustomobject]@{ Key='showPath'; Label='Folder / path segment'; Type='bool' },
    [pscustomobject]@{ Key='pathStyle'; Label='Folder style'; Type='cycle' },
    [pscustomobject]@{ Key='showClock'; Label='Time and date segment'; Type='bool' },
    [pscustomobject]@{ Key='timeFormat'; Label='Time and date format'; Type='text' },
    [pscustomobject]@{ Key='showStatus'; Label='Status segment ($ / $!)'; Type='bool' },
    [pscustomobject]@{ Key='back'; Label='Back'; Type='back' }
)
$selected = 0
$message = ''
$quit = $false
$accent = '207;170;255'
$fg = '225;227;250'

function Get-OmpDisplayValue {
    param([string]$Key)
    $cfg = Get-LainConfig $Root
    $p = $cfg.prompt
    switch($Key){
        'engine' { if($p.useOhMyPosh){ return 'On' } return 'Off (built-in prompt)' }
        'showUser' { if($p.showUser){ return 'On' } return 'Off' }
        'showBranch' { if($p.showBranch){ return 'On' } return 'Off' }
        'showPath' { if($p.showPath){ return 'On' } return 'Off' }
        'pathStyle' { if($p.pathStyle -eq 'full'){ return 'Full path' } return 'Folder only' }
        'showClock' { if($p.showClock){ return 'On' } return 'Off' }
        'timeFormat' { return [string]$p.timeFormat }
        'showStatus' { if($p.showStatus){ return 'On' } return 'Off' }
        default { return '' }
    }
}

function Apply-OmpChange {
    $cfg = Get-LainConfig $Root
    $theme = Find-LainTheme $Root $cfg.theme
    if(!$theme){ $themes = @(Get-LainThemes $Root); $theme = $themes[0] }
    Save-LainConfig $Root $cfg
    Update-LainPalette $Root $cfg $theme
}

function Show-OmpMenu {
    $cfg = Get-LainConfig $Root
    $theme = Find-LainTheme $Root $cfg.theme
    if(!$theme){ $themes = @(Get-LainThemes $Root); if($themes.Count){ $theme = $themes[0] } }
    if($theme){
        $accent = ConvertTo-LainRgbString $theme.prompt.user
        $fg = ConvertTo-LainRgbString $theme.scheme.foreground
    }
    $e = [char]27
    $content = New-Object System.Collections.Generic.List[string]
    for($i = 0; $i -lt $items.Count; $i++){
        $item = $items[$i]
        $isSel = ($i -eq $selected)
        $label = ([string]$item.Label).PadRight(28)
        $value = [string](Get-OmpDisplayValue $item.Key)
        if($isSel){
            $content.Add($e + '[1;38;2;' + $accent + 'm> ' + $label + $e + '[0;38;2;' + $fg + 'm' + $value + $e + '[0m')
        } else {
            $content.Add('  ' + $e + '[2m' + $label + $e + '[0m' + $e + '[38;2;' + $fg + 'm' + $value + $e + '[0m')
        }
    }
    $ompExe = Get-LainOhMyPoshExe
    $subtitle = 'Theme: ' + [string]$cfg.theme
    if($ompExe){ $subtitle += '  |  Oh My Posh: installed' } else { $subtitle += '  |  Oh My Posh: not installed' }
    Show-BtTuiBox -Title 'Better Terminal  -  Oh My Posh' -Subtitle $subtitle -Content $content.ToArray() -Help 'Up/Down move   Enter toggle/edit   Esc back  (reopen terminal to apply)' -Message $message -Accent $accent -Fg $fg
}

Start-BtTui
try {
    while(!$quit){
        Show-OmpMenu
        $key = [Console]::ReadKey($true)
        $k = [string]$key.Key
        if($k -eq 'UpArrow'){ $selected = ($selected - 1 + $items.Count) % $items.Count; $message = ''; continue }
        if($k -eq 'DownArrow'){ $selected = ($selected + 1) % $items.Count; $message = ''; continue }
        if($k -eq 'Escape'){ $quit = $true; break }
        if($k -ne 'Enter'){ continue }
        $item = $items[$selected]
        $message = ''
        if($item.Key -eq 'back'){ $quit = $true; break }
        $cfg = Get-LainConfig $Root
        $p = $cfg.prompt
        switch($item.Key){
            'engine' { $p.useOhMyPosh = -not [bool]$p.useOhMyPosh; Apply-OmpChange; $message = 'Prompt engine saved.' }
            'showUser' { $p.showUser = -not [bool]$p.showUser; Apply-OmpChange; $message = 'Username segment saved.' }
            'showBranch' { $p.showBranch = -not [bool]$p.showBranch; Apply-OmpChange; $message = 'Git branch segment saved.' }
            'showPath' { $p.showPath = -not [bool]$p.showPath; Apply-OmpChange; $message = 'Folder segment saved.' }
            'pathStyle' {
                if([string]$p.pathStyle -eq 'full'){ $p.pathStyle = 'leaf' } else { $p.pathStyle = 'full' }
                Apply-OmpChange; $message = 'Folder style saved.'
            }
            'showClock' { $p.showClock = -not [bool]$p.showClock; Apply-OmpChange; $message = 'Time/date segment saved.' }
            'showStatus' { $p.showStatus = -not [bool]$p.showStatus; Apply-OmpChange; $message = 'Status segment saved.' }
            'timeFormat' {
                $hint = 'Go layout, e.g. Mon 02 Jan 15:04  |  15:04  |  Mon 15:04  |  2006-01-02 15:04'
                $value = Read-BtInputLine -Title 'Time/date format (Oh My Posh)' -Hint $hint -Help ('Current: ' + [string]$p.timeFormat + '   (leave empty to keep)') -Accent $accent -Fg $fg
                $value = ([string]$value).Trim()
                if($value){
                    $p.timeFormat = $value
                    Apply-OmpChange
                    $message = 'Time/date format saved.'
                }
            }
        }
    }
} finally {
    Stop-BtTui | Out-Null
}
