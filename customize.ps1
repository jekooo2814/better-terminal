param([switch]$Reset, [switch]$Show, [string]$ArtFile, [string]$WallpaperFile, [string]$FontSource)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
. (Join-Path $PSScriptRoot 'tui.ps1')

$script:Root = Get-LainRoot
$script:Config = Get-LainConfig $script:Root
$script:Message = ''
$script:Quit = $false
$script:ResetPending = $false

function Get-ActiveTheme {
    $th = Find-LainTheme $script:Root $script:Config.theme
    if(!$th){
        $all = @(Get-LainThemes $script:Root)
        if($all.Count -gt 0){ $th = $all[0] }
    }
    return $th
}

$script:Theme = Get-ActiveTheme

if($FontSource){
    try {
        $family = Install-LainFontFromSource $script:Root $script:Config $FontSource
        Write-Host ('Custom font installed: ' + $family)
    } catch { Write-Host ('Font error: ' + $_.Exception.Message) }
    return
}
if($WallpaperFile){
    $candidate = [Environment]::ExpandEnvironmentVariables($WallpaperFile.Trim().Trim('"'))
    if($candidate -and ![IO.Path]::IsPathRooted($candidate)){ $candidate = Join-Path (Get-Location).Path $candidate }
    if($candidate -and (Test-Path -LiteralPath $candidate)){
        try {
            $target = Set-LainWallpaperFile $script:Root $script:Config $candidate
            Write-Host ('Custom wallpaper set: ' + $target)
        } catch { Write-Host ('Background error: ' + $_.Exception.Message) }
    } else {
        Write-Host ('File not found: ' + $candidate)
    }
    return
}
if($ArtFile){
    $candidate = $ArtFile.Trim().Trim('"')
    if($candidate -match '^(?i)https?://'){
        try {
            Set-LainWelcomeSource $script:Root $script:Config $candidate
            Write-Host ('Custom welcome media set from URL: ' + $candidate)
        } catch { Write-Host ('Welcome media error: ' + $_.Exception.Message) }
        return
    }
    $candidate = [Environment]::ExpandEnvironmentVariables($candidate)
    if($candidate -and ![IO.Path]::IsPathRooted($candidate)){ $candidate = Join-Path (Get-Location).Path $candidate }
    if($candidate -and (Test-Path -LiteralPath $candidate)){
        try {
            Set-LainWelcomeSource $script:Root $script:Config $candidate
            Write-Host ('Custom welcome media set: ' + $candidate)
        } catch { Write-Host ('Welcome media error: ' + $_.Exception.Message) }
    } else {
        Write-Host ('File not found: ' + $candidate)
    }
    return
}

if($Reset){
    $script:Config = Get-LainDefaultConfig $script:Root
    $script:Theme = Get-ActiveTheme
    $statsFile = Join-Path $script:Root 'stats.txt'
    if(Test-Path -LiteralPath $statsFile){ Remove-Item -LiteralPath $statsFile -Force }
    Invoke-LainApply $script:Root $script:Config $script:Theme -SaveConfig -Card
    Write-Host 'Default settings restored.'
    return
}
if($Show){
    Write-Host ($script:Config | ConvertTo-Json -Depth 10)
    return
}
if([Console]::IsInputRedirected -or [Console]::IsOutputRedirected){
    Write-Host 'The interactive menu needs a console. Use tcustomice -Show, tcustomice -Reset, tcustomice -ArtFile <path> or tcustomice -WallpaperFile <path>, or run it inside Windows Terminal.'
    return
}

$script:Rows = @(
    [pscustomobject]@{ Kind='header'; Text='Appearance' },
    [pscustomobject]@{ Kind='item'; Key='theme'; Label='Theme'; Scope='theme'; Type='theme' },
    [pscustomobject]@{ Kind='item'; Key='fontFamily'; Label='Font family'; Scope='font'; Type='cycle' },
    [pscustomobject]@{ Kind='item'; Key='customFont'; Label='Custom font (file/URL)'; Scope='font'; Type='text' },
    [pscustomobject]@{ Kind='item'; Key='fontSize'; Label='Font size'; Scope='terminal'; Type='number' },
    [pscustomobject]@{ Kind='item'; Key='cursorShape'; Label='Cursor shape'; Scope='terminal'; Type='cycle' },
    [pscustomobject]@{ Kind='item'; Key='padding'; Label='Padding'; Scope='terminal'; Type='cycle' },
    [pscustomobject]@{ Kind='header'; Text='Window' },
    [pscustomobject]@{ Kind='item'; Key='launchMode'; Label='Launch mode'; Scope='terminal'; Type='cycle' },
    [pscustomobject]@{ Kind='item'; Key='showTabs'; Label='Show tabs'; Scope='terminal'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='opacity'; Label='Window opacity'; Scope='terminal'; Type='number' },
    [pscustomobject]@{ Kind='item'; Key='wallpaper'; Label='Wallpaper'; Scope='terminal'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='wallpaperPath'; Label='Wallpaper image'; Scope='terminal'; Type='text' },
    [pscustomobject]@{ Kind='item'; Key='backgroundOpacity'; Label='Wallpaper opacity'; Scope='terminal'; Type='number' },
    [pscustomobject]@{ Kind='item'; Key='acrylic'; Label='Acrylic transparency'; Scope='terminal'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='hideScrollbar'; Label='Scrollbar'; Scope='terminal'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='columns'; Label='Window width (columns)'; Scope='terminal'; Type='number' },
    [pscustomobject]@{ Kind='item'; Key='rows'; Label='Window height (rows)'; Scope='terminal'; Type='number' },
    [pscustomobject]@{ Kind='item'; Key='alwaysOnTop'; Label='Always on top'; Scope='terminal'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='disableAnimations'; Label='Disable animations'; Scope='terminal'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='copyOnSelect'; Label='Copy on select'; Scope='terminal'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='focusFollowMouse'; Label='Focus follows mouse'; Scope='terminal'; Type='bool' },
    [pscustomobject]@{ Kind='header'; Text='Welcome screen' },
    [pscustomobject]@{ Kind='item'; Key='showBanner'; Label='Welcome banner'; Scope='welcome'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='welcomeShowLain'; Label='Welcome: Lain card'; Scope='welcome'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='welcomeShowStats'; Label='Welcome: system stats'; Scope='welcome'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='welcomeStatsEdit'; Label='Welcome: edit stats'; Scope='welcome'; Type='text' },
    [pscustomobject]@{ Kind='item'; Key='welcomeWidgets'; Label='Welcome: widgets'; Scope='welcome'; Type='text' },
    [pscustomobject]@{ Kind='item'; Key='welcomeArtFile'; Label='Welcome: ASCII/URL/image'; Scope='welcome'; Type='text' },
    [pscustomobject]@{ Kind='header'; Text='Shell prompt' },
    [pscustomobject]@{ Kind='item'; Key='useOhMyPosh'; Label='Prompt engine: Oh My Posh'; Scope='prompt'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='showUser'; Label='Prompt: user'; Scope='prompt'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='showBranch'; Label='Prompt: Git branch'; Scope='prompt'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='showPath'; Label='Prompt: folder'; Scope='prompt'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='pathStyle'; Label='Prompt: folder style'; Scope='prompt'; Type='cycle' },
    [pscustomobject]@{ Kind='item'; Key='showClock'; Label='Prompt: time & date'; Scope='prompt'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='timeFormat'; Label='Time/date format'; Scope='prompt'; Type='text' },
    [pscustomobject]@{ Kind='item'; Key='showStatus'; Label='Prompt: status ($ / $!)'; Scope='prompt'; Type='bool' },
    [pscustomobject]@{ Kind='item'; Key='ompSettings'; Label='Oh My Posh settings'; Scope='prompt'; Type='text' },
    [pscustomobject]@{ Kind='header'; Text='Maintenance' },
    [pscustomobject]@{ Kind='item'; Key='reset'; Label='Reset to defaults'; Scope='action'; Type='action' }
)
$script:Selected = 0
for($i = 0; $i -lt $script:Rows.Count; $i++){
    if($script:Rows[$i].Kind -eq 'item'){ $script:Selected = $i; break }
}
$script:Top = 0

function Format-LainBool {
    param($Value)
    if($Value){ return 'On' }
    return 'Off'
}

function Get-LainDisplayValue {
    param($Row)
    $t = $script:Config.terminal
    $p = $script:Config.prompt
    $s = $script:Config.shell
    switch($Row.Key){
        'theme' { return [string]$script:Config.theme }
        'launchMode' {
            $map = @{ 'default'='Window'; 'focus'='Focus (no tabs)'; 'maximized'='Maximized'; 'maximizedFocus'='Maximized focus (no tabs)'; 'fullscreen'='Fullscreen' }
            $key = [string]$t.launchMode
            if($map.ContainsKey($key)){ return $map[$key] }
            return $key
        }
        'showTabs' { if($t.showTabs){ return 'Always' } return 'Only with 2+ tabs' }
        'opacity' { return ([string]$t.opacity + '%') }
        'wallpaper' { return (Format-LainBool $t.wallpaper) }
        'wallpaperPath' {
            if($t.wallpaperPath){ return ('Custom: ' + [IO.Path]::GetFileName([string]$t.wallpaperPath)) }
            return 'Default (cherry grove)'
        }
        'backgroundOpacity' { return ([string]$t.backgroundOpacity + '%') }
        'acrylic' { return (Format-LainBool $t.acrylic) }
        'hideScrollbar' { if($t.hideScrollbar){ return 'Hidden' } return 'Shown' }
        'columns' { return [string]$t.columns }
        'rows' { return [string]$t.rows }
        'alwaysOnTop' { return (Format-LainBool $t.alwaysOnTop) }
        'disableAnimations' { return (Format-LainBool $t.disableAnimations) }
        'copyOnSelect' { return (Format-LainBool $t.copyOnSelect) }
        'focusFollowMouse' { return (Format-LainBool $t.focusFollowMouse) }
        'fontFamily' { return [string]$t.fontFamily }
        'customFont' {
            $builtins = @('Monocraft, Wired Pixel','Wired Pixel','Cascadia Code','Cascadia Mono','Consolas')
            if($builtins -contains [string]$t.fontFamily){ return 'Install font file / URL' }
            return 'Custom active'
        }
        'fontSize' { return [string]$t.fontSize }
        'cursorShape' {
            $map = @{ 'filledBox'='Filled block'; 'bar'='Bar'; 'doubleUnderline'='Double underline'; 'emptyBox'='Empty box'; 'underlinedBar'='Underlined bar'; 'vintage'='Vintage' }
            $key = [string]$t.cursorShape
            if($map.ContainsKey($key)){ return $map[$key] }
            return $key
        }
        'padding' { return [string]$t.padding }
        'showBanner' { return (Format-LainBool $s.showBanner) }
        'welcomeShowLain' { return (Format-LainBool $s.welcomeShowLain) }
        'welcomeShowStats' { return (Format-LainBool $s.welcomeShowStats) }
        'welcomeStatsEdit' {
            $statsFile = Join-Path $script:Root 'stats.txt'
            if(Test-Path -LiteralPath $statsFile){
                $lines = @(Get-Content -LiteralPath $statsFile -ErrorAction SilentlyContinue | Where-Object { $_ -and $_.Trim() -and !$_.Trim().StartsWith('#') })
                return ('stats.txt (' + $lines.Count + ' lines)')
            }
            return 'Automatic'
        }
        'welcomeWidgets' { return 'Weather and custom command widgets' }
        'ompSettings' { return 'Segments, time/date, engine' }
        'welcomeArtFile' {
            $inline = ''
            if($s.PSObject.Properties.Name -contains 'welcomeText' -and $s.welcomeText){ $inline = [string]$s.welcomeText }
            if($inline){
                $lines = ($inline -split "`r?`n").Count
                return ('Inline text (' + $lines + ' lines)')
            }
            if($s.welcomeArtFile){
                $raw = [string]$s.welcomeArtFile
                if($raw -match '^(?i)https?://'){ return ('URL: ' + $raw) }
                return ('File: ' + [IO.Path]::GetFileName($raw))
            }
            return 'None'
        }
        'useOhMyPosh' { return (Format-LainBool $p.useOhMyPosh) }
        'timeFormat' { return [string]$p.timeFormat }
        'showUser' { return (Format-LainBool $p.showUser) }
        'showBranch' { return (Format-LainBool $p.showBranch) }
        'showPath' { return (Format-LainBool $p.showPath) }
        'pathStyle' { if($p.pathStyle -eq 'full'){ return 'Full path' } return 'Folder only' }
        'showClock' { return (Format-LainBool $p.showClock) }
        'showStatus' { return (Format-LainBool $p.showStatus) }
        'reset' { return 'Enter to reset' }
        default { return '' }
    }
}

function Show-LainMenu {
    $e = [char]27
    $theme = Get-ActiveTheme
    $accent = ConvertTo-LainRgbString $theme.prompt.user
    $fg = ConvertTo-LainRgbString $theme.scheme.foreground
    $size = Get-BtTuiSize
    $contentHeight = [Math]::Max(5, $size[1] - 8)
    $total = $script:Rows.Count
    $script:Top = Get-BtTuiScrollTop $script:Selected $total $contentHeight $script:Top
    if($script:Top -eq $script:Selected -and $script:Top -gt 0 -and $script:Rows[$script:Top - 1].Kind -eq 'header'){
        $script:Top--
    }
    $maxTop = [Math]::Max(0, $total - $contentHeight)
    if($script:Top -gt $maxTop){ $script:Top = $maxTop }
    $end = [Math]::Min($total, $script:Top + $contentHeight)

    $content = New-Object System.Collections.Generic.List[string]
    for($i = $script:Top; $i -lt $end; $i++){
        $row = $script:Rows[$i]
        if($row.Kind -eq 'header'){
            $content.Add($e + '[1;38;2;' + $accent + 'm▌ ' + [string]$row.Text + $e + '[0m')
        } else {
            $isSelected = ($i -eq $script:Selected)
            $label = ([string]$row.Label).PadRight(26)
            $value = [string](Get-LainDisplayValue $row)
            if($isSelected){
                $content.Add($e + '[1;38;2;' + $accent + 'm▸ ' + $label + $e + '[0;38;2;' + $fg + 'm' + $value + $e + '[0m')
            } else {
                $content.Add('  ' + $e + '[2m' + $label + $e + '[0m' + $e + '[38;2;' + $fg + 'm' + $value + $e + '[0m')
            }
        }
    }

    $t = $script:Config.terminal
    $p = $script:Config.prompt
    $subtitle = 'Theme: ' + [string]$theme.name + '  ·  Launch: ' + [string]$t.launchMode + '  ·  Opacity: ' + [string]$t.opacity + '%  ·  Oh My Posh: ' + (Format-LainBool $p.useOhMyPosh)
    $scrollInfo = 'rows ' + ([Math]::Min($script:Top + 1, $total)) + '-' + [Math]::Min($end, $total) + ' / ' + $total
    Show-BtTuiBox -Title 'Better Terminal  ·  Settings' -Subtitle $subtitle -Content $content.ToArray() -Help '↑↓ move   PgUp/PgDn   Home/End   ←→ change   Enter edit   Esc save & close' -Message ([string]$script:Message) -Accent $accent -Fg $fg -ScrollInfo $scrollInfo
}

function Move-LainSelection {
    param([int]$Direction)
    $i = $script:Selected
    for($n = 0; $n -lt $script:Rows.Count; $n++){
        $i += $Direction
        if($i -lt 0){ $i = $script:Rows.Count - 1 }
        if($i -ge $script:Rows.Count){ $i = 0 }
        if($script:Rows[$i].Kind -eq 'item'){
            $script:Selected = $i
            return
        }
    }
}

function Step-LainCycle {
    param([string[]]$Values, [string]$Current, [int]$Direction)
    $idx = [Array]::IndexOf($Values, $Current)
    if($idx -lt 0){ $idx = 0 }
    $idx = ($idx + $Direction + $Values.Count) % $Values.Count
    return [string]$Values[$idx]
}

function Step-LainNumber {
    param([int]$Value, [int]$Min, [int]$Max, [int]$Step, [int]$Direction)
    $v = $Value + ($Step * $Direction)
    if($v -lt $Min){ $v = $Min }
    if($v -gt $Max){ $v = $Max }
    return [int]$v
}

function Invoke-LainApplyChange {
    param([string]$Scope)
    Save-LainConfig $script:Root $script:Config
    $script:Theme = Get-ActiveTheme
    if($Scope -eq 'theme' -or $Scope -eq 'font'){
        Update-LainPalette $script:Root $script:Config $script:Theme
        Update-BetterTerminal $script:Root $script:Config $script:Theme
        Update-LainCard $script:Root
    } elseif($Scope -eq 'terminal'){
        Update-LainPalette $script:Root $script:Config $script:Theme
        Update-BetterTerminal $script:Root $script:Config $script:Theme
    } elseif($Scope -eq 'prompt'){
        Update-LainPalette $script:Root $script:Config $script:Theme
    } elseif($Scope -eq 'welcome'){
        Update-LainPalette $script:Root $script:Config $script:Theme
        Update-LainCard $script:Root
    }
}

function Adjust-LainItem {
    param($Row, [int]$Direction)
    $t = $script:Config.terminal
    $p = $script:Config.prompt
    $s = $script:Config.shell
    switch($Row.Key){
        'theme' {
            $themes = @(Get-LainThemes $script:Root)
            $names = @($themes | ForEach-Object { [string]$_.name })
            if($names.Count -eq 0){ return }
            $idx = [Array]::IndexOf([string[]]$names, [string]$script:Config.theme)
            if($idx -lt 0){ $idx = 0 }
            $idx = ($idx + $Direction + $names.Count) % $names.Count
            $script:Config.theme = [string]$names[$idx]
            Invoke-LainApplyChange 'theme'
        }
        'fontFamily' {
            $vals = @('Monocraft, Wired Pixel','Wired Pixel','Cascadia Code','Cascadia Mono','Consolas')
            $t.fontFamily = Step-LainCycle $vals ([string]$t.fontFamily) $Direction
            Invoke-LainApplyChange 'font'
        }
        'customFont' {
            if($Direction -lt 0){
                $t.fontFamily = 'Monocraft, Wired Pixel'
                Invoke-LainApplyChange 'font'
                $script:Message = 'Default font restored.'
            }
        }
        'fontSize' {
            $t.fontSize = Step-LainNumber ([int]$t.fontSize) 8 28 1 $Direction
            Invoke-LainApplyChange 'terminal'
        }
        'cursorShape' {
            $vals = @('filledBox','bar','doubleUnderline','emptyBox','underlinedBar','vintage')
            $t.cursorShape = Step-LainCycle $vals ([string]$t.cursorShape) $Direction
            Invoke-LainApplyChange 'terminal'
        }
        'padding' {
            $vals = @('8','12','14, 10, 14, 10','16, 12, 16, 12','20, 16, 20, 16')
            $t.padding = Step-LainCycle $vals ([string]$t.padding) $Direction
            Invoke-LainApplyChange 'terminal'
        }
        'launchMode' {
            $vals = @('default','focus','maximized','maximizedFocus','fullscreen')
            $t.launchMode = Step-LainCycle $vals ([string]$t.launchMode) $Direction
            Invoke-LainApplyChange 'terminal'
        }
        'showTabs' {
            $t.showTabs = -not [bool]$t.showTabs
            Invoke-LainApplyChange 'terminal'
        }
        'opacity' {
            $t.opacity = Step-LainNumber ([int]$t.opacity) 20 100 5 $Direction
            Invoke-LainApplyChange 'terminal'
        }
        'wallpaper' {
            $t.wallpaper = -not [bool]$t.wallpaper
            Invoke-LainApplyChange 'terminal'
        }
        'wallpaperPath' {
            if($Direction -lt 0 -and $t.wallpaperPath){
                $t.wallpaperPath = ''
                Invoke-LainApplyChange 'terminal'
                $script:Message = 'Default wallpaper restored.'
            }
        }
        'backgroundOpacity' {
            $t.backgroundOpacity = Step-LainNumber ([int]$t.backgroundOpacity) 0 100 5 $Direction
            Invoke-LainApplyChange 'terminal'
        }
        'acrylic' {
            $t.acrylic = -not [bool]$t.acrylic
            Invoke-LainApplyChange 'terminal'
        }
        'hideScrollbar' {
            $t.hideScrollbar = -not [bool]$t.hideScrollbar
            Invoke-LainApplyChange 'terminal'
        }
        'columns' {
            $t.columns = Step-LainNumber ([int]$t.columns) 60 240 5 $Direction
            Invoke-LainApplyChange 'terminal'
        }
        'rows' {
            $t.rows = Step-LainNumber ([int]$t.rows) 15 80 1 $Direction
            Invoke-LainApplyChange 'terminal'
        }
        'alwaysOnTop' {
            $t.alwaysOnTop = -not [bool]$t.alwaysOnTop
            Invoke-LainApplyChange 'terminal'
        }
        'disableAnimations' {
            $t.disableAnimations = -not [bool]$t.disableAnimations
            Invoke-LainApplyChange 'terminal'
        }
        'copyOnSelect' {
            $t.copyOnSelect = -not [bool]$t.copyOnSelect
            Invoke-LainApplyChange 'terminal'
        }
        'focusFollowMouse' {
            $t.focusFollowMouse = -not [bool]$t.focusFollowMouse
            Invoke-LainApplyChange 'terminal'
        }
        'showBanner' {
            $s.showBanner = -not [bool]$s.showBanner
            Invoke-LainApplyChange 'welcome'
        }
        'welcomeShowLain' {
            $s.welcomeShowLain = -not [bool]$s.welcomeShowLain
            Invoke-LainApplyChange 'welcome'
        }
        'welcomeShowStats' {
            $s.welcomeShowStats = -not [bool]$s.welcomeShowStats
            Invoke-LainApplyChange 'welcome'
        }
        'welcomeArtFile' {
            if($Direction -lt 0){ Clear-LainWelcomeMedia $script:Root $script:Config; $script:Message = 'Custom welcome media cleared.' }
        }
        'useOhMyPosh' {
            $p.useOhMyPosh = -not [bool]$p.useOhMyPosh
            Invoke-LainApplyChange 'prompt'
        }
        'timeFormat' {
            $value = Read-LainTimeFormat ([string]$p.timeFormat)
            $value = ([string]$value).Trim()
            if($value){
                $p.timeFormat = $value
                Invoke-LainApplyChange 'prompt'
                $script:Message = 'Time/date format saved.'
            }
        }
        'showUser' {
            $p.showUser = -not [bool]$p.showUser
            Invoke-LainApplyChange 'prompt'
        }
        'showBranch' {
            $p.showBranch = -not [bool]$p.showBranch
            Invoke-LainApplyChange 'prompt'
        }
        'showPath' {
            $p.showPath = -not [bool]$p.showPath
            Invoke-LainApplyChange 'prompt'
        }
        'pathStyle' {
            $vals = @('leaf','full')
            $p.pathStyle = Step-LainCycle $vals ([string]$p.pathStyle) $Direction
            Invoke-LainApplyChange 'prompt'
        }
        'showClock' {
            $p.showClock = -not [bool]$p.showClock
            Invoke-LainApplyChange 'prompt'
        }
        'showStatus' {
            $p.showStatus = -not [bool]$p.showStatus
            Invoke-LainApplyChange 'prompt'
        }
    }
}

function Read-LainTimeFormat {
    param([string]$Current)
    $hint = 'Go date layout, for example: Mon 02 Jan 15:04   or   15:04   or   02 Jan 2006 15:04'
    $value = Read-BtInputLine -Title 'Time/date format (Oh My Posh)' -Hint $hint -Help ('Current: ' + [string]$Current)
    return ([string]$value).Trim().Replace("'", '')
}

function Invoke-LainWallpaperEdit {
    $file = Select-LainOpenFile 'Background image, GIF or video' 'Images, GIFs and videos (*.png;*.jpg;*.jpeg;*.gif;*.bmp;*.mp4;*.webm;*.mov;*.mkv;*.avi;*.m4v)|*.png;*.jpg;*.jpeg;*.gif;*.bmp;*.mp4;*.webm;*.mov;*.mkv;*.avi;*.m4v|Images and GIFs (*.png;*.jpg;*.jpeg;*.gif;*.bmp)|*.png;*.jpg;*.jpeg;*.gif;*.bmp|Videos (*.mp4;*.webm;*.mov;*.mkv;*.avi;*.m4v)|*.mp4;*.webm;*.mov;*.mkv;*.avi;*.m4v'
    if(!$file){ return }
    try {
        $target = Set-LainWallpaperFile $script:Root $script:Config $file
        $script:Theme = Get-ActiveTheme
        if($target -and ([IO.Path]::GetFileName($target) -eq 'wallpaper-video-frame.png')){
            $script:Message = 'Video background uses a static frame (ffmpeg missing). Install Gyan.FFmpeg for animation.'
        } elseif($target -and ([IO.Path]::Extension($target) -eq '.gif')){
            $script:Message = 'Animated GIF background set (moving in Windows Terminal and WezTerm).'
        } else {
            $script:Message = 'Custom background image set.'
        }
    } catch {
        $script:Message = ('Background error: ' + $_.Exception.Message)
    }
}

function Invoke-LainArtFileEdit {
    & (Join-Path $script:Root 'welcome-media.ps1')
    $script:Config = Get-LainConfig $script:Root
    $script:Theme = Get-ActiveTheme
    $script:Message = 'Welcome media updated.'
}

function Invoke-LainStatsEdit {
    & (Join-Path $script:Root 'welcome-stats.ps1')
    $script:Config = Get-LainConfig $script:Root
    $script:Theme = Get-ActiveTheme
    $script:Message = 'Welcome stats updated.'
}

function Invoke-LainFontPicker {
    & (Join-Path $script:Root 'font-picker.ps1')
    $script:Config = Get-LainConfig $script:Root
    $script:Theme = Get-ActiveTheme
    $script:Message = 'Font settings updated.'
}

function Invoke-LainWidgets {
    & (Join-Path $script:Root 'widgets.ps1')
    $script:Config = Get-LainConfig $script:Root
    $script:Theme = Get-ActiveTheme
    $script:Message = 'Widgets updated.'
}

function Invoke-LainOmpSettings {
    & (Join-Path $script:Root 'omp-settings.ps1')
    $script:Config = Get-LainConfig $script:Root
    $script:Theme = Get-ActiveTheme
    $script:Message = 'Oh My Posh settings updated.'
}

function Invoke-LainTimeFormatEdit {
    $p = $script:Config.prompt
    $value = Read-LainTimeFormat ([string]$p.timeFormat)
    if($value){
        $p.timeFormat = $value
        Invoke-LainApplyChange 'prompt'
        $script:Message = 'Time/date format saved.'
    }
}

Start-BtTui
$closed = $false
try {
    while(!$script:Quit){
        Show-LainMenu
        $size = Get-BtTuiSize
        $page = [Math]::Max(1, $size[1] - 9)
        $key = [Console]::ReadKey($true)
        $k = [string]$key.Key
        $row = $script:Rows[$script:Selected]

        if($script:ResetPending -and $k -ne 'Enter'){
            $script:ResetPending = $false
            $script:Message = ''
        }

        if($k -eq 'UpArrow'){
            $script:Message = ''
            Move-LainSelection -1
            continue
        }
        if($k -eq 'DownArrow'){
            $script:Message = ''
            Move-LainSelection 1
            continue
        }
        if($k -eq 'PageUp'){
            $script:Message = ''
            for($n = 0; $n -lt $page; $n++){ Move-LainSelection -1 }
            continue
        }
        if($k -eq 'PageDown'){
            $script:Message = ''
            for($n = 0; $n -lt $page; $n++){ Move-LainSelection 1 }
            continue
        }
        if($k -eq 'Home'){
            $script:Message = ''
            for($i = 0; $i -lt $script:Rows.Count; $i++){
                if($script:Rows[$i].Kind -eq 'item'){ $script:Selected = $i; break }
            }
            continue
        }
        if($k -eq 'End'){
            $script:Message = ''
            for($i = $script:Rows.Count - 1; $i -ge 0; $i--){
                if($script:Rows[$i].Kind -eq 'item'){ $script:Selected = $i; break }
            }
            continue
        }
        if($k -eq 'Escape'){
            $script:Quit = $true
            break
        }
        if($k -eq 'LeftArrow' -or $k -eq 'RightArrow'){
            if($row.Key -eq 'reset'){ continue }
            $dir = if($k -eq 'RightArrow'){ 1 } else { -1 }
            $keepMessage = $row.Key -in @('wallpaperPath','welcomeArtFile','customFont','welcomeStatsEdit','welcomeWidgets','ompSettings')
            if($dir -gt 0){
                if($row.Key -eq 'wallpaperPath'){ Invoke-LainWallpaperEdit; continue }
                if($row.Key -eq 'welcomeArtFile'){ Invoke-LainArtFileEdit; continue }
                if($row.Key -eq 'timeFormat'){ Invoke-LainTimeFormatEdit; continue }
                if($row.Key -eq 'welcomeStatsEdit'){ Invoke-LainStatsEdit; continue }
                if($row.Key -eq 'welcomeWidgets'){ Invoke-LainWidgets; continue }
                if($row.Key -eq 'ompSettings'){ Invoke-LainOmpSettings; continue }
                if($row.Key -eq 'customFont'){ Invoke-LainFontPicker; continue }
            } else {
                if($row.Key -eq 'timeFormat'){ continue }
                if($row.Key -eq 'welcomeStatsEdit'){ continue }
                if($row.Key -eq 'welcomeWidgets'){ continue }
                if($row.Key -eq 'ompSettings'){ continue }
            }
            Adjust-LainItem $row $dir
            if(!$keepMessage){ $script:Message = '' }
            continue
        }
        if($k -eq 'Enter'){
            if($row.Key -eq 'theme'){
                $picked = Invoke-LainThemePicker $script:Root
                $script:Config = Get-LainConfig $script:Root
                $script:Theme = Get-ActiveTheme
                if($picked){ $script:Message = 'Theme selected.' } else { $script:Message = '' }
                continue
            }
            if($row.Key -eq 'wallpaperPath'){ Invoke-LainWallpaperEdit; continue }
            if($row.Key -eq 'welcomeArtFile'){ Invoke-LainArtFileEdit; continue }
            if($row.Key -eq 'timeFormat'){ Invoke-LainTimeFormatEdit; continue }
            if($row.Key -eq 'welcomeStatsEdit'){ Invoke-LainStatsEdit; continue }
            if($row.Key -eq 'welcomeWidgets'){ Invoke-LainWidgets; continue }
            if($row.Key -eq 'ompSettings'){ Invoke-LainOmpSettings; continue }
            if($row.Key -eq 'customFont'){ Invoke-LainFontPicker; continue }
            if($row.Key -eq 'reset'){
                if($script:ResetPending){
                    $script:Config = Get-LainDefaultConfig $script:Root
                    $script:Theme = Get-ActiveTheme
                    $statsFile = Join-Path $script:Root 'stats.txt'
                    if(Test-Path -LiteralPath $statsFile){ Remove-Item -LiteralPath $statsFile -Force }
                    Invoke-LainApply $script:Root $script:Config $script:Theme -SaveConfig -Card
                    $script:ResetPending = $false
                    $script:Message = 'All settings were reset to defaults.'
                } else {
                    $script:ResetPending = $true
                    $script:Message = 'Press Enter again to reset everything, or any other key to cancel.'
                }
                continue
            }
            if($row.Type -eq 'bool' -or $row.Type -eq 'cycle' -or $row.Type -eq 'number'){
                Adjust-LainItem $row 1
                $script:Message = ''
            }
            continue
        }
    }
} finally {
    $closed = Stop-BtTui
}

if($closed){
    Write-Host ''
    Write-Host '  Better Terminal settings saved.'
    Write-Host '  Terminal changes apply live in Windows Terminal and WezTerm. Prompt engine and font changes apply in new sessions.'
}
