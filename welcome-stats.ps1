$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
. (Join-Path $PSScriptRoot 'tui.ps1')
$Root = Get-LainRoot
if([Console]::IsInputRedirected -or [Console]::IsOutputRedirected){
    Write-Host 'The welcome stats editor needs an interactive terminal.'
    return
}

$statsFile = Join-Path $Root 'stats.txt'
$items = @(
    [pscustomobject]@{ Key='notepad'; Label='Open stats.txt in Notepad'; Desc='Edit Label=Value lines, save, then card refreshes' },
    [pscustomobject]@{ Key='terminal'; Label='Edit stats here in the terminal'; Desc='Type Label=Value lines, finish with ::END::' },
    [pscustomobject]@{ Key='auto'; Label='Restore automatic hardware stats'; Desc='Regenerates stats.txt from this PC' },
    [pscustomobject]@{ Key='back'; Label='Back'; Desc='Return to the previous menu' }
)
$selected = 0
$message = ''
$quit = $false

function Show-StatsMenu {
    $cfg = Get-LainConfig $Root
    $theme = Find-LainTheme $Root $cfg.theme
    if(!$theme){ $themes = @(Get-LainThemes $Root); if($themes.Count){ $theme = $themes[0] } }
    $accent = ConvertTo-LainRgbString $theme.prompt.user
    $fg = ConvertTo-LainRgbString $theme.scheme.foreground
    $e = [char]27
    $content = New-Object System.Collections.Generic.List[string]
    for($i = 0; $i -lt $items.Count; $i++){
        $item = $items[$i]
        $isSelected = ($i -eq $selected)
        $label = ([string]$item.Label).PadRight(39)
        if($isSelected){
            $content.Add($e + '[1;38;2;' + $accent + 'm▸ ' + $label + $e + '[0;38;2;' + $fg + 'm' + [string]$item.Desc + $e + '[0m')
        } else {
            $content.Add('  ' + $e + '[2m' + $label + $e + '[0m' + $e + '[38;2;' + $fg + 'm' + [string]$item.Desc + $e + '[0m')
        }
    }
    $preview = 'stats.txt: ' + $statsFile
    if(Test-Path -LiteralPath $statsFile){
        $count = @(Get-Content -LiteralPath $statsFile | Where-Object { $_ -and $_.Trim() -and !$_.Trim().StartsWith('#') }).Count
        $preview += ('  (' + $count + ' lines)')
    }
    Show-BtTuiBox -Title 'Better Terminal  ·  Welcome Stats' -Subtitle $preview -Content $content.ToArray() -Help '↑↓ move   Enter select   Esc back' -Message $message -Accent $accent -Fg $fg
}

function Read-StatsLines {
    Write-Host ''
    Write-Host '  Type Label=Value lines (for example: CPU=My Custom CPU).'
    Write-Host '  Use {shell} for CMD/PowerShell. Finish with ::END::'
    $lines = New-Object System.Collections.Generic.List[string]
    while($true){
        $line = Read-BtInputLine -Title 'Welcome stats lines' -Hint 'Label=Value (or ::END:: when finished). Custom lines so far: ' -Help 'Tip: Notepad option is easier for many lines'
        $line = ([string]$line).Trim()
        if($line -eq '::END::'){ break }
        if($line){ $lines.Add($line) }
    }
    return ($lines -join "`r`n")
}

Start-BtTui
try {
    while(!$quit){
        Show-StatsMenu
        $key = [Console]::ReadKey($true)
        $k = [string]$key.Key
        if($k -eq 'UpArrow'){ $selected = ($selected - 1 + $items.Count) % $items.Count; $message = ''; continue }
        if($k -eq 'DownArrow'){ $selected = ($selected + 1) % $items.Count; $message = ''; continue }
        if($k -eq 'Escape'){ $quit = $true; break }
        if($k -ne 'Enter'){ continue }
        $item = $items[$selected]
        $message = ''
        switch($item.Key){
            'notepad' {
                if(!(Test-Path -LiteralPath $statsFile)){ Update-LainCard $Root }
                try { Start-Process notepad.exe -ArgumentList ('"' + $statsFile + '"') -Wait } catch {}
                Update-LainCard $Root
                $message = 'Welcome stats refreshed from stats.txt.'
            }
            'terminal' {
                $text = Read-StatsLines
                if($text -and $text.Trim()){
                    [IO.File]::WriteAllText($statsFile, $text + "`r`n", (New-Object System.Text.UTF8Encoding($false)))
                    Update-LainCard $Root
                    $message = 'Custom welcome stats saved.'
                } else { $message = 'Nothing saved.' }
            }
            'auto' {
                if(Test-Path -LiteralPath $statsFile){ Remove-Item -LiteralPath $statsFile -Force }
                Update-LainCard $Root
                $message = 'Automatic hardware stats restored.'
            }
            'back' { $quit = $true }
        }
    }
} finally {
    Stop-BtTui | Out-Null
}
