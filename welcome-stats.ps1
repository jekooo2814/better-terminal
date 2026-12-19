$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
. (Join-Path $PSScriptRoot 'tui.ps1')
$Root = Get-LainRoot
$statsFile = Join-Path $Root 'stats.txt'
$utf8 = New-Object System.Text.UTF8Encoding($false)

if([Console]::IsInputRedirected -or [Console]::IsOutputRedirected){
    Write-Host 'The welcome stats editor needs an interactive terminal.'
    return
}

function Get-AutoStatsPairs {
    $cfg = Get-LainConfig $Root
    $os = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $cpu = ((Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0').ProcessorNameString -replace '\(R\)|\(TM\)| CPU.*','').Trim()
    Add-Type -AssemblyName Microsoft.VisualBasic
    $ram = '{0:N1} GiB' -f ((New-Object Microsoft.VisualBasic.Devices.ComputerInfo).TotalPhysicalMemory / 1GB)
    $ver = if([int]$os.CurrentBuild -ge 22000){ '11' } else { '10' }
    $gitVer = 'not found'
    try { $gitVer = (git --version) -replace 'git version |\.windows.*','' } catch {}
    $fontLabel = [string]$cfg.terminal.fontFamily
    if(!$fontLabel){ $fontLabel = 'Monocraft' }
    return @(
        [pscustomobject]@{ Label='System'; Value="Windows $ver $($os.DisplayVersion)" },
        [pscustomobject]@{ Label='Build'; Value=[string]$os.CurrentBuild },
        [pscustomobject]@{ Label='Shell'; Value='{shell}' },
        [pscustomobject]@{ Label='Git'; Value=$gitVer },
        [pscustomobject]@{ Label='Font'; Value=$fontLabel },
        [pscustomobject]@{ Label='CPU'; Value=$cpu },
        [pscustomobject]@{ Label='Threads'; Value=[string][Environment]::ProcessorCount },
        [pscustomobject]@{ Label='RAM'; Value=$ram }
    )
}

function Get-StatsPairs {
    if(!(Test-Path -LiteralPath $statsFile)){ return @(Get-AutoStatsPairs) }
    $pairs = @()
    foreach($line in [IO.File]::ReadAllLines($statsFile, [Text.Encoding]::UTF8)){
        $trim = $line.Trim()
        if(!$trim -or $trim.StartsWith('#')){ continue }
        $idx = $trim.IndexOf('=')
        if($idx -ge 0){
            $pairs += [pscustomobject]@{ Label=$trim.Substring(0, $idx).Trim(); Value=$trim.Substring($idx + 1).Trim() }
        } else {
            $pairs += [pscustomobject]@{ Label=''; Value=$trim }
        }
    }
    if($pairs.Count -eq 0){ $pairs = @(Get-AutoStatsPairs) }
    return $pairs
}

function Save-StatsPairs {
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('# Better Terminal welcome stats - managed by better-terminal / tcustomice')
    $lines.Add('# Format: Label=Value   ({shell} becomes CMD or PowerShell)')
    foreach($pair in $script:Pairs){
        $label = ([string]$pair.Label).Replace('=', '').Trim()
        $value = ([string]$pair.Value).Replace("`r", ' ').Replace("`n", ' ').Trim()
        $lines.Add($label + '=' + $value)
    }
    [IO.File]::WriteAllText($statsFile, (($lines -join "`r`n") + "`r`n"), $utf8)
    Update-LainCard $Root
}

$script:Pairs = @(Get-StatsPairs)
$script:Selected = 0
$script:Top = 0
$script:Message = ''
$quit = $false
$accent = '207;170;255'
$fg = '225;227;250'

function Get-StatsThemeColors {
    $cfg = Get-LainConfig $Root
    $theme = Find-LainTheme $Root $cfg.theme
    if(!$theme){ $themes = @(Get-LainThemes $Root); if($themes.Count){ $theme = $themes[0] } }
    if($theme){
        $script:Accent = ConvertTo-LainRgbString $theme.prompt.user
        $script:Fg = ConvertTo-LainRgbString $theme.scheme.foreground
    } else {
        $script:Accent = '207;170;255'
        $script:Fg = '225;227;250'
    }
}
Get-StatsThemeColors

function Show-StatsMenu {
    $e = [char]27
    $size = Get-BtTuiSize
    $contentHeight = [Math]::Max(5, $size[1] - 8)
    $rows = New-Object System.Collections.Generic.List[object]
    foreach($pair in $script:Pairs){
        $rows.Add([pscustomobject]@{ Kind='stat'; Label=[string]$pair.Label; Value=[string]$pair.Value })
    }
    $rows.Add([pscustomobject]@{ Kind='action'; Key='add'; Label='+ Add a new stat'; Value='Name a new line, then set its value' })
    $rows.Add([pscustomobject]@{ Kind='action'; Key='auto'; Label='Restore automatic hardware stats'; Value='Detect Windows, CPU, RAM, Git and font again' })
    $rows.Add([pscustomobject]@{ Kind='action'; Key='back'; Label='Back'; Value='Return to the previous menu' })
    $script:Rows = $rows
    if($script:Selected -ge $rows.Count){ $script:Selected = $rows.Count - 1 }
    $script:Top = Get-BtTuiScrollTop $script:Selected $rows.Count $contentHeight $script:Top
    $end = [Math]::Min($rows.Count, $script:Top + $contentHeight)

    $content = New-Object System.Collections.Generic.List[string]
    for($i = $script:Top; $i -lt $end; $i++){
        $row = $rows[$i]
        $isSelected = ($i -eq $script:Selected)
        if($row.Kind -eq 'stat'){
            $label = ([string]$row.Label).PadRight(14)
            $value = [string]$row.Value
            if([string]$row.Label -eq ''){ $label = '(no label)'.PadRight(14) }
            if($isSelected){
                $content.Add($e + '[1;38;2;' + $script:Accent + 'm> ' + $label + $e + '[0;38;2;' + $script:Fg + 'm' + $value + $e + '[0m')
            } else {
                $content.Add('  ' + $e + '[2m' + $label + $e + '[0m' + $e + '[38;2;' + $script:Fg + 'm' + $value + $e + '[0m')
            }
        } else {
            $label = ([string]$row.Label).PadRight(24)
            if($isSelected){
                $content.Add($e + '[1;38;2;' + $script:Accent + 'm> ' + $label + $e + '[0;38;2;' + $script:Fg + 'm' + [string]$row.Value + $e + '[0m')
            } else {
                $content.Add('  ' + $e + '[2m' + $label + $e + '[0m' + $e + '[38;2;' + $script:Fg + 'm' + [string]$row.Value + $e + '[0m')
            }
        }
    }
    $statsCount = $script:Pairs.Count
    $subtitle = 'Arrow keys + Enter. Supports {env:NAME}, %VAR%, {date:HH:mm}, {disk:C}, {weather}, {cmd:...}.  ' + $statsCount + '/8 card lines'
    $scrollInfo = 'rows ' + ([Math]::Min($script:Top + 1, $rows.Count)) + '-' + [Math]::Min($end, $rows.Count) + ' / ' + $rows.Count
    Show-BtTuiBox -Title 'Better Terminal  -  Welcome Stats' -Subtitle $subtitle -Content $content.ToArray() -Help 'Up/Down move   Enter edit   PgUp/PgDn   Esc back' -Message $script:Message -Accent $script:Accent -Fg $script:Fg -ScrollInfo $scrollInfo
}

function Invoke-EditValue {
    param([int]$Index)
    $pair = $script:Pairs[$Index]
    $current = [string]$pair.Value
    $hint = 'Current: ' + $current + '   (leave empty to keep current)'
    $value = Read-BtInputLine -Title 'Edit stat value' -Hint $hint -Help 'Type the new value and press Enter' -Accent $script:Accent -Fg $script:Fg
    $value = ([string]$value).Trim()
    if($value){
        $pair.Value = $value
        Save-StatsPairs
        $script:Message = 'Updated ' + [string]$pair.Label + '.'
    }
}

function Invoke-EditLabel {
    param([int]$Index)
    $pair = $script:Pairs[$Index]
    $current = [string]$pair.Label
    if(!$current){ $current = '(no label)' }
    $hint = 'Current: ' + $current + '   (leave empty to keep current)'
    $value = Read-BtInputLine -Title 'Edit stat label' -Hint $hint -Help 'Type the new label and press Enter' -Accent $script:Accent -Fg $script:Fg
    $value = ([string]$value).Trim()
    if($value){
        $pair.Label = $value
        Save-StatsPairs
        $script:Message = 'Label updated.'
    }
}

# The actions submenu is implemented inline in the main loop for simplicity.
function Show-StatActionMenu {
    param([int]$Index)
    $actions = @(
        [pscustomobject]@{ Key='value'; Label='Edit value'; Desc=[string]$script:Pairs[$Index].Value },
        [pscustomobject]@{ Key='label'; Label='Edit label'; Desc=[string]$script:Pairs[$Index].Label },
        [pscustomobject]@{ Key='up'; Label='Move up'; Desc='Move this stat higher' },
        [pscustomobject]@{ Key='down'; Label='Move down'; Desc='Move this stat lower' },
        [pscustomobject]@{ Key='delete'; Label='Delete this stat'; Desc='Remove this line from the card' },
        [pscustomobject]@{ Key='back'; Label='Back'; Desc='Return to the stats list' }
    )
    $e = [char]27
    $content = New-Object System.Collections.Generic.List[string]
    for($i = 0; $i -lt $actions.Count; $i++){
        $a = $actions[$i]
        $label = ([string]$a.Label).PadRight(26)
        if($i -eq $script:ActionSelected){
            $content.Add($e + '[1;38;2;' + $script:Accent + 'm> ' + $label + $e + '[0;38;2;' + $script:Fg + 'm' + [string]$a.Desc + $e + '[0m')
        } else {
            $content.Add('  ' + $e + '[2m' + $label + $e + '[0m' + $e + '[38;2;' + $script:Fg + 'm' + [string]$a.Desc + $e + '[0m')
        }
    }
    $titleLabel = [string]$script:Pairs[$Index].Label
    if(!$titleLabel){ $titleLabel = '(no label)' }
    $title = 'Better Terminal  -  Stat: ' + $titleLabel
    Show-BtTuiBox -Title $title -Subtitle ('Value: ' + [string]$script:Pairs[$Index].Value) -Content $content.ToArray() -Help 'Up/Down move   Enter select   Esc back' -Message $script:ActionMessage -Accent $script:Accent -Fg $script:Fg
}

Start-BtTui
try {
    while(!$quit){
        Show-StatsMenu
        $key = [Console]::ReadKey($true)
        $k = [string]$key.Key
        if($k -eq 'UpArrow'){
            $script:Selected = ($script:Selected - 1 + $script:Rows.Count) % $script:Rows.Count
            $script:Message = ''
            continue
        }
        if($k -eq 'DownArrow'){
            $script:Selected = ($script:Selected + 1) % $script:Rows.Count
            $script:Message = ''
            continue
        }
        if($k -eq 'PageUp'){
            for($n = 0; $n -lt 6; $n++){ $script:Selected = ($script:Selected - 1 + $script:Rows.Count) % $script:Rows.Count }
            $script:Message = ''
            continue
        }
        if($k -eq 'PageDown'){
            for($n = 0; $n -lt 6; $n++){ $script:Selected = ($script:Selected + 1) % $script:Rows.Count }
            $script:Message = ''
            continue
        }
        if($k -eq 'Escape'){ $quit = $true; break }
        if($k -ne 'Enter'){ continue }

        $row = $script:Rows[$script:Selected]
        $script:Message = ''
        if($row.Kind -eq 'stat'){
            $index = $script:Selected
            $actions = @('value','label','up','down','delete','back')
            $script:ActionSelected = 0
            $script:ActionMessage = ''
            $inside = $true
            while($inside){
                Show-StatActionMenu $index
                $key2 = [Console]::ReadKey($true)
                $k2 = [string]$key2.Key
                if($k2 -eq 'UpArrow'){ $script:ActionSelected = ($script:ActionSelected - 1 + $actions.Count) % $actions.Count; continue }
                if($k2 -eq 'DownArrow'){ $script:ActionSelected = ($script:ActionSelected + 1) % $actions.Count; continue }
                if($k2 -eq 'Escape'){ $inside = $false; break }
                if($k2 -ne 'Enter'){ continue }
                $act = $actions[$script:ActionSelected]
                switch($act){
                    'value' { Invoke-EditValue $index; $inside = $false }
                    'label' { Invoke-EditLabel $index; $inside = $false }
                    'up' {
                        if($index -gt 0){
                            $tmp = $script:Pairs[$index - 1]
                            $script:Pairs[$index - 1] = $script:Pairs[$index]
                            $script:Pairs[$index] = $tmp
                            $script:Selected = $index - 1
                            Save-StatsPairs
                            $script:ActionMessage = 'Moved up.'
                            $index = $index - 1
                        } else { $script:ActionMessage = 'Already at the top.' }
                    }
                    'down' {
                        if($index -lt ($script:Pairs.Count - 1)){
                            $tmp = $script:Pairs[$index + 1]
                            $script:Pairs[$index + 1] = $script:Pairs[$index]
                            $script:Pairs[$index] = $tmp
                            $script:Selected = $index + 1
                            Save-StatsPairs
                            $script:ActionMessage = 'Moved down.'
                            $index = $index + 1
                        } else { $script:ActionMessage = 'Already at the bottom.' }
                    }
                    'delete' {
                        if($script:Pairs.Count -le 1){
                            $script:ActionMessage = 'Keep at least one stat line.'
                        } else {
                            $list = @($script:Pairs)
                            $newList = @()
                            for($i = 0; $i -lt $list.Count; $i++){ if($i -ne $index){ $newList += $list[$i] } }
                            $script:Pairs = $newList
                            if($script:Selected -ge $script:Pairs.Count){ $script:Selected = $script:Pairs.Count - 1 }
                            Save-StatsPairs
                            $script:Message = 'Stat deleted.'
                            $inside = $false
                        }
                    }
                    'back' { $inside = $false }
                }
            }
        } elseif($row.Key -eq 'add'){
            if($script:Pairs.Count -ge 8){
                $script:Message = 'The card shows up to 8 stats. Delete a stat first.'
                continue
            }
            $label = Read-BtInputLine -Title 'Add stat label' -Hint 'Example: GPU, Uptime, User, Free RAM, Weather' -Help 'Type a label and press Enter' -Accent $script:Accent -Fg $script:Fg
            $label = ([string]$label).Trim()
            if(!$label){ continue }
            $value = Read-BtInputLine -Title ('Add value for ' + $label) -Hint 'Plain text or variables: {env:USERNAME} {cpu} {ram} {date:HH:mm} {disk:C} {weather} {cmd:...}' -Help 'Type the value and press Enter' -Accent $script:Accent -Fg $script:Fg
            $value = ([string]$value).Trim()
            if(!$value){ $value = ' ' }
            $script:Pairs = @($script:Pairs) + @([pscustomobject]@{ Label=$label; Value=$value })
            $script:Selected = $script:Pairs.Count - 1
            Save-StatsPairs
            $script:Message = 'Added ' + $label + '.'
        } elseif($row.Key -eq 'auto'){
            $ans = Read-BtInputLine -Title 'Restore automatic hardware stats' -Hint 'Type y to replace your custom stats with detected hardware values' -Help 'Press Enter to confirm' -Accent $script:Accent -Fg $script:Fg
            if(([string]$ans).Trim() -match '^(?i)y(es)?$'){
                $script:Pairs = @(Get-AutoStatsPairs)
                $script:Selected = 0
                Save-StatsPairs
                $script:Message = 'Automatic hardware stats restored.'
            } else {
                $script:Message = 'Restore cancelled.'
            }
        } elseif($row.Key -eq 'back'){
            $quit = $true
        }
    }
} finally {
    Stop-BtTui | Out-Null
}
