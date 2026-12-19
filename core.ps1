# Better Terminal core helpers: config, palettes, Windows Terminal settings, theme picker.
# This file is dot-sourced by theme.ps1, customize.ps1, components.ps1 and install.ps1.

function Get-LainRoot {
    param([string]$Root)
    if(!$Root){ $Root = Join-Path $env:LOCALAPPDATA 'BetterTerminal' }
    return $Root
}

function Write-LainTextFile {
    param([string]$Path, [string]$Text)
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [IO.File]::WriteAllText($Path, $Text, $utf8)
}

function Read-LainJsonFile {
    param([string]$Path)
    return ([IO.File]::ReadAllText($Path) | ConvertFrom-Json)
}

function Set-LainMember {
    param($Object, [string]$Name, $Value)
    $Object | Add-Member -MemberType NoteProperty -Name $Name -Value $Value -Force
}

function Remove-LainMember {
    param($Object, [string]$Name)
    if($null -ne $Object -and ($Object.PSObject.Properties.Name -contains $Name)){
        $Object.PSObject.Properties.Remove($Name)
    }
}

function Get-LainDefaultConfig {
    param([string]$Root)
    $Root = Get-LainRoot $Root
    $defaults = Join-Path $Root 'config.default.json'
    if(!(Test-Path -LiteralPath $defaults)){
        $defaults = Join-Path $PSScriptRoot 'config.default.json'
    }
    if(!(Test-Path -LiteralPath $defaults)){
        throw 'config.default.json is missing.'
    }
    return (Read-LainJsonFile $defaults)
}

function Get-LainConfig {
    param([string]$Root)
    $Root = Get-LainRoot $Root
    $defaults = Get-LainDefaultConfig $Root
    $path = Join-Path $Root 'config.json'
    if(!(Test-Path -LiteralPath $path)){
        return $defaults
    }
    $cfg = Read-LainJsonFile $path
    foreach($section in $defaults.PSObject.Properties.Name){
        $defValue = $defaults.$section
        if(!($cfg.PSObject.Properties.Name -contains $section) -or $null -eq $cfg.$section){
            $cfg | Add-Member -MemberType NoteProperty -Name $section -Value $defValue -Force
            continue
        }
        if($defValue -is [System.Management.Automation.PSCustomObject]){
            foreach($prop in $defValue.PSObject.Properties.Name){
                if(!($cfg.$section.PSObject.Properties.Name -contains $prop)){
                    $cfg.$section | Add-Member -MemberType NoteProperty -Name $prop -Value $defValue.$prop -Force
                }
            }
        }
    }
    if($cfg.shell){
        foreach($deprecated in 'welcomeShowClock','welcomeShowDate'){
            if($cfg.shell.PSObject.Properties.Name -contains $deprecated){
                $cfg.shell.PSObject.Properties.Remove($deprecated)
            }
        }
    }
    return $cfg
}

function Save-LainConfig {
    param([string]$Root, $Config)
    $Root = Get-LainRoot $Root
    Write-LainTextFile (Join-Path $Root 'config.json') (($Config | ConvertTo-Json -Depth 10) + "`r`n")
}

function Get-LainThemes {
    param([string]$Root)
    $Root = Get-LainRoot $Root
    $path = Join-Path $Root 'themes.json'
    if(!(Test-Path -LiteralPath $path)){
        $path = Join-Path $PSScriptRoot 'themes.json'
    }
    $data = Read-LainJsonFile $path
    $list = New-Object System.Collections.ArrayList
    foreach($theme in @($data.themes)){
        if($null -ne $theme -and $theme.name){ [void]$list.Add($theme) }
    }
    $userPath = Join-Path $Root 'themes.user.json'
    if(Test-Path -LiteralPath $userPath){
        try {
            $user = Read-LainJsonFile $userPath
            foreach($theme in @($user.themes)){
                if($null -eq $theme -or !$theme.name){ continue }
                $replaced = $false
                for($i = 0; $i -lt $list.Count; $i++){
                    if($list[$i].name -eq $theme.name){ $list[$i] = $theme; $replaced = $true; break }
                }
                if(!$replaced){ [void]$list.Add($theme) }
            }
        } catch {
            Write-Warning ('Skipping invalid themes.user.json: ' + $_.Exception.Message)
        }
    }
    return @($list.ToArray())
}

function Find-LainTheme {
    param([string]$Root, [string]$Name)
    $themes = @(Get-LainThemes $Root)
    foreach($theme in $themes){
        if($theme.name -eq $Name){ return $theme }
    }
    return $null
}

function Get-LainRgb {
    param([string]$Hex)
    $h = ([string]$Hex).Trim()
    if($h.StartsWith('#')){ $h = $h.Substring(1) }
    if($h.Length -gt 6){ $h = $h.Substring(0,6) }
    if($h.Length -ne 6){ return @(255,255,255) }
    try {
        return @(
            [Convert]::ToInt32($h.Substring(0,2),16),
            [Convert]::ToInt32($h.Substring(2,2),16),
            [Convert]::ToInt32($h.Substring(4,2),16)
        )
    } catch {
        return @(255,255,255)
    }
}

function ConvertTo-LainRgbString {
    param([string]$Hex)
    $rgb = Get-LainRgb $Hex
    return ('{0};{1};{2}' -f $rgb[0],$rgb[1],$rgb[2])
}

function ConvertTo-LainHex6 {
    param([string]$Hex)
    $h = ([string]$Hex).Trim().TrimStart('#')
    if($h.Length -ge 8){ $h = $h.Substring(0,6) }
    if($h.Length -lt 6){ return '#FFFFFF' }
    return ('#' + $h.Substring(0,6).ToUpperInvariant())
}

function Format-LainPsBool {
    param($Value)
    if($Value){ return '$true' }
    return '$false'
}

function Format-LainLuaBool {
    param($Value)
    if($Value){ return 'true' }
    return 'false'
}

function ConvertTo-LainLuaString {
    param([string]$Value)
    if($null -eq $Value){ return '' }
    return ([string]$Value).Replace('\','\\').Replace("'","\'").Replace("`r",'\r').Replace("`n",'\n')
}

function Resolve-LainPath {
    param([string]$Root, [string]$Value)
    $v = ([string]$Value).Trim().Trim('"')
    if(!$v){ return '' }
    $v = [Environment]::ExpandEnvironmentVariables($v)
    if(![IO.Path]::IsPathRooted($v)){ $v = Join-Path $Root $v }
    try {
        if(Test-Path -LiteralPath $v){ return (Resolve-Path -LiteralPath $v).Path }
    } catch {}
    return $v
}

function Update-LainPalette {
    param([string]$Root, $Config, $Theme)
    $Root = Get-LainRoot $Root
    $p = $Theme.prompt
    $c = $Theme.card
    $o = $Config.prompt
    $s = $Config.shell
    $fontFamily = ([string]$Config.terminal.fontFamily).Replace("'","''")
    $swatches = (($c.swatches | ForEach-Object { "'" + (ConvertTo-LainRgbString $_) + "'" }) -join ', ')
    $clock = $p.clock
    if(!$clock){ $clock = $p.status }
    $clockText = $p.clockText
    if(!$clockText){ $clockText = $p.statusText }
    $welcomeShowLain = $true
    if($s.PSObject.Properties.Name -contains 'welcomeShowLain'){ $welcomeShowLain = [bool]$s.welcomeShowLain }
    $welcomeShowStats = $true
    if($s.PSObject.Properties.Name -contains 'welcomeShowStats'){ $welcomeShowStats = [bool]$s.welcomeShowStats }
    $ompExe = Get-LainOhMyPoshExe
    $useOmp = $true
    if($o.PSObject.Properties.Name -contains 'useOhMyPosh'){ $useOmp = [bool]$o.useOhMyPosh }
    if(!$ompExe){ $useOmp = $false }
    $ompExePs = ([string]$ompExe).Replace("'","''")
    $ompExePathText = ([string]$ompExe).Replace("'","''")

    $psLines = @(
        '# Generated by Better Terminal. Do not edit by hand.',
        '$LainPalette = @{',
        ("    User = '{0}'" -f (ConvertTo-LainRgbString $p.user)),
        ("    UserText = '{0}'" -f (ConvertTo-LainRgbString $p.userText)),
        ("    Branch = '{0}'" -f (ConvertTo-LainRgbString $p.branch)),
        ("    BranchText = '{0}'" -f (ConvertTo-LainRgbString $p.branchText)),
        ("    Path = '{0}'" -f (ConvertTo-LainRgbString $p.path)),
        ("    PathText = '{0}'" -f (ConvertTo-LainRgbString $p.pathText)),
        ("    Status = '{0}'" -f (ConvertTo-LainRgbString $p.status)),
        ("    StatusText = '{0}'" -f (ConvertTo-LainRgbString $p.statusText)),
        ("    Clock = '{0}'" -f (ConvertTo-LainRgbString $clock)),
        ("    ClockText = '{0}'" -f (ConvertTo-LainRgbString $clockText)),
        ("    Fail = '{0}'" -f (ConvertTo-LainRgbString $p.fail)),
        ("    FailText = '{0}'" -f (ConvertTo-LainRgbString $p.failText)),
        ("    Mark = '{0}'" -f (ConvertTo-LainRgbString $p.mark)),
        ("    Cursor = '{0}'" -f (ConvertTo-LainRgbString $p.cursor)),
        ("    CardName = '{0}'" -f (ConvertTo-LainRgbString $c.name)),
        ("    CardLabel = '{0}'" -f (ConvertTo-LainRgbString $c.label)),
        ("    CardText = '{0}'" -f (ConvertTo-LainRgbString $c.text)),
        ("    CardDim = '{0}'" -f (ConvertTo-LainRgbString $c.dim)),
        ("    CardArt = '{0}'" -f (ConvertTo-LainRgbString $c.art)),
        ("    CardSwatches = @({0})" -f $swatches),
        '}',
        '$LainOptions = @{',
        ("    ShowUser = {0}" -f (Format-LainPsBool $o.showUser)),
        ("    ShowBranch = {0}" -f (Format-LainPsBool $o.showBranch)),
        ("    ShowPath = {0}" -f (Format-LainPsBool $o.showPath)),
        ("    ShowClock = {0}" -f (Format-LainPsBool $o.showClock)),
        ("    ShowStatus = {0}" -f (Format-LainPsBool $o.showStatus)),
        ("    ShowBanner = {0}" -f (Format-LainPsBool $s.showBanner)),
        ("    WelcomeShowLain = {0}" -f (Format-LainPsBool $welcomeShowLain)),
        ("    WelcomeShowStats = {0}" -f (Format-LainPsBool $welcomeShowStats)),
        ("    UseOhMyPosh = {0}" -f (Format-LainPsBool $useOmp)),
        ("    OhMyPoshExe = '{0}'" -f $ompExePs),
        ("    PathStyle = '{0}'" -f ([string]$o.pathStyle).Replace("'","''")),
        ("    FontFamily = '{0}'" -f $fontFamily),
        '}'
    )
    Write-LainTextFile (Join-Path $Root 'palette.ps1') (($psLines -join "`r`n") + "`r`n")

    $luaLines = @(
        '-- Generated by Better Terminal. Do not edit by hand.',
        'return {',
        '    prompt = {',
        ("        user = '{0}'," -f (ConvertTo-LainRgbString $p.user)),
        ("        userText = '{0}'," -f (ConvertTo-LainRgbString $p.userText)),
        ("        branch = '{0}'," -f (ConvertTo-LainRgbString $p.branch)),
        ("        branchText = '{0}'," -f (ConvertTo-LainRgbString $p.branchText)),
        ("        path = '{0}'," -f (ConvertTo-LainRgbString $p.path)),
        ("        pathText = '{0}'," -f (ConvertTo-LainRgbString $p.pathText)),
        ("        status = '{0}'," -f (ConvertTo-LainRgbString $p.status)),
        ("        statusText = '{0}'," -f (ConvertTo-LainRgbString $p.statusText)),
        ("        clock = '{0}'," -f (ConvertTo-LainRgbString $clock)),
        ("        clockText = '{0}'," -f (ConvertTo-LainRgbString $clockText)),
        ("        fail = '{0}'," -f (ConvertTo-LainRgbString $p.fail)),
        ("        failText = '{0}'," -f (ConvertTo-LainRgbString $p.failText)),
        ("        mark = '{0}'," -f (ConvertTo-LainRgbString $p.mark)),
        ("        cursor = '{0}'" -f (ConvertTo-LainRgbString $p.cursor)),
        '    },',
        '    card = {',
        ("        name = '{0}'," -f (ConvertTo-LainRgbString $c.name)),
        ("        label = '{0}'," -f (ConvertTo-LainRgbString $c.label)),
        ("        text = '{0}'," -f (ConvertTo-LainRgbString $c.text)),
        ("        dim = '{0}'," -f (ConvertTo-LainRgbString $c.dim)),
        ("        art = '{0}'" -f (ConvertTo-LainRgbString $c.art)),
        '    },',
        '    options = {',
        ("        showUser = {0}," -f (Format-LainLuaBool $o.showUser)),
        ("        showBranch = {0}," -f (Format-LainLuaBool $o.showBranch)),
        ("        showPath = {0}," -f (Format-LainLuaBool $o.showPath)),
        ("        showClock = {0}," -f (Format-LainLuaBool $o.showClock)),
        ("        showStatus = {0}," -f (Format-LainLuaBool $o.showStatus)),
        ("        showBanner = {0}," -f (Format-LainLuaBool $s.showBanner)),
        ("        welcomeShowLain = {0}," -f (Format-LainLuaBool $welcomeShowLain)),
        ("        welcomeShowStats = {0}," -f (Format-LainLuaBool $welcomeShowStats)),
        ("        useOhMyPosh = {0}," -f (Format-LainLuaBool $useOmp)),
        ("        ohMyPoshExe = '{0}'," -f (ConvertTo-LainLuaString $ompExePathText)),
        ("        pathStyle = '{0}'" -f (ConvertTo-LainLuaString ([string]$o.pathStyle))),
        '    }',
        '}'
    )
    Write-LainTextFile (Join-Path $Root 'palette.lua') (($luaLines -join "`r`n") + "`r`n")
    Update-LainOhMyPoshTheme $Root $Config $Theme
    Update-LainWezTermTheme $Root $Config $Theme
    Sync-LainWelcomeMedia $Root $Config
}

function Update-LainWezTermTheme {
    param([string]$Root, $Config, $Theme)
    $Root = Get-LainRoot $Root
    $s = $Theme.scheme
    $t = $Config.terminal
    $p = $Theme.prompt
    $w = $Theme.window

    $fontFamily = (([string]$t.fontFamily) -split ',')[0].Trim()
    if(!$fontFamily){ $fontFamily = 'Monocraft' }
    $paddingParts = @(([string]$t.padding) -split ',' | ForEach-Object { $_.Trim() })
    $padLeft = 14; $padRight = 10; $padTop = 14; $padBottom = 10
    try {
        if($paddingParts.Count -eq 1){
            $v = [int]$paddingParts[0]
            $padLeft = $v; $padRight = $v; $padTop = $v; $padBottom = $v
        } elseif($paddingParts.Count -ge 4){
            $padLeft = [int]$paddingParts[0]
            $padRight = [int]$paddingParts[2]
            $padTop = [int]$paddingParts[1]
            $padBottom = [int]$paddingParts[3]
        }
    } catch {}

    $launch = [string]$t.launchMode
    $maximized = $launch -in @('maximized','maximizedFocus')
    $fullscreen = ($launch -eq 'fullscreen')
    $focus = ($launch -in @('focus','maximizedFocus')) -or $fullscreen
    $cursorMap = @{
        'filledBox' = 'SteadyBlock'; 'bar' = 'SteadyBar'; 'doubleUnderline' = 'SteadyUnderline'
        'emptyBox' = 'SteadyBlock'; 'underlinedBar' = 'SteadyUnderline'; 'vintage' = 'SteadyBlock'
    }
    $cursorStyle = $cursorMap[([string]$t.cursorShape)]
    if(!$cursorStyle){ $cursorStyle = 'SteadyBlock' }

    $wallPath = ''
    if($t.wallpaper){
        $settingsPath = Get-BetterTerminalSettingsPath
        if($settingsPath){ $wallPath = [string](Get-LainWallpaperPath $settingsPath $Config) }
    }
    $wallLua = ConvertTo-LainLuaString ($wallPath.Replace('\','/'))

    $tabRowBg = ConvertTo-LainHex6 $w.tabRow.background
    $tabBg = ConvertTo-LainHex6 $w.tab.background
    $tabFg = ConvertTo-LainHex6 $s.foreground
    $frameBg = ConvertTo-LainHex6 $w.window.frame
    $frameFg = ConvertTo-LainHex6 $s.foreground
    $borderBottom = $tabRowBg
    $hoverBg = ConvertTo-LainHex6 $s.blue

    $ansi = @(
        (ConvertTo-LainHex6 $s.black),
        (ConvertTo-LainHex6 $s.red),
        (ConvertTo-LainHex6 $s.green),
        (ConvertTo-LainHex6 $s.yellow),
        (ConvertTo-LainHex6 $s.blue),
        (ConvertTo-LainHex6 $s.purple),
        (ConvertTo-LainHex6 $s.cyan),
        (ConvertTo-LainHex6 $s.white)
    )
    $brights = @(
        (ConvertTo-LainHex6 $s.brightBlack),
        (ConvertTo-LainHex6 $s.brightRed),
        (ConvertTo-LainHex6 $s.brightGreen),
        (ConvertTo-LainHex6 $s.brightYellow),
        (ConvertTo-LainHex6 $s.brightBlue),
        (ConvertTo-LainHex6 $s.brightPurple),
        (ConvertTo-LainHex6 $s.brightCyan),
        (ConvertTo-LainHex6 $s.brightWhite)
    )
    $quoteList = {
        param([string[]]$Items)
        return (($Items | ForEach-Object { "'" + $_ + "'" }) -join ', ')
    }

    $lines = @(
        '-- Generated by Better Terminal. Do not edit by hand.',
        'return {',
        ("    font_family = '{0}'," -f (ConvertTo-LainLuaString $fontFamily)),
        ("    font_size = {0}," -f ([double]$t.fontSize)),
        ("    columns = {0}," -f ([int]$t.columns)),
        ("    rows = {0}," -f ([int]$t.rows)),
        ("    opacity = {0}," -f ([math]::Round(([double]$t.opacity / 100.0), 2).ToString('0.00', [Globalization.CultureInfo]::InvariantCulture))),
        ("    background_image = '{0}'," -f $wallLua),
        ("    background_brightness = {0}," -f ([math]::Round(([double]$t.backgroundOpacity / 100.0), 2).ToString('0.00', [Globalization.CultureInfo]::InvariantCulture))),
        ("    focus_mode = {0}," -f (Format-LainLuaBool $focus)),
        ("    maximized = {0}," -f (Format-LainLuaBool $maximized)),
        ("    fullscreen = {0}," -f (Format-LainLuaBool $fullscreen)),
        ("    show_tabs = {0}," -f (Format-LainLuaBool ([bool]$t.showTabs))),
        ("    hide_scrollbar = {0}," -f (Format-LainLuaBool ([bool]$t.hideScrollbar))),
        ("    always_on_top = {0}," -f (Format-LainLuaBool ([bool]$t.alwaysOnTop))),
        ("    cursor_style = '{0}'," -f $cursorStyle),
        "    padding = { left = $padLeft, right = $padRight, top = $padTop, bottom = $padBottom },",
        '    colors = {',
        ("        foreground = '{0}'," -f (ConvertTo-LainHex6 $s.foreground)),
        ("        background = '{0}'," -f (ConvertTo-LainHex6 $s.background)),
        ("        cursor_bg = '{0}'," -f (ConvertTo-LainHex6 $s.cursorColor)),
        ("        cursor_fg = '{0}'," -f (ConvertTo-LainHex6 $s.background)),
        ("        cursor_border = '{0}'," -f (ConvertTo-LainHex6 $s.cursorColor)),
        ("        selection_fg = '{0}'," -f (ConvertTo-LainHex6 $s.foreground)),
        ("        selection_bg = '{0}'," -f (ConvertTo-LainHex6 $s.selectionBackground)),
        ("        scrollbar_thumb = '{0}'," -f (ConvertTo-LainHex6 $s.selectionBackground)),
        ("        split = '{0}'," -f $frameBg),
        ("        ansi = {{ {0} }}," -f (& $quoteList $ansi)),
        ("        brights = {{ {0} }}," -f (& $quoteList $brights)),
        '        tab_bar = {',
        ("            background = '{0}'," -f $tabRowBg),
        ("            active_tab = {{ bg_color = '{0}', fg_color = '{1}' }}," -f $tabBg, $tabFg),
        ("            inactive_tab = {{ bg_color = '{0}', fg_color = '{1}' }}," -f $tabRowBg, $tabFg),
        ("            inactive_tab_hover = {{ bg_color = '{0}', fg_color = '{1}' }}," -f $tabBg, $tabFg),
        ("            new_tab = {{ bg_color = '{0}', fg_color = '{1}' }}," -f $tabRowBg, $tabFg),
        ("            new_tab_hover = {{ bg_color = '{0}', fg_color = '{1}' }}," -f $hoverBg, $frameFg),
        '        },',
        '    },',
        '    window_frame = {',
        ("        active_titlebar_bg = '{0}'," -f $frameBg),
        ("        inactive_titlebar_bg = '{0}'," -f $frameBg),
        ("        active_titlebar_fg = '{0}'," -f $frameFg),
        ("        inactive_titlebar_fg = '{0}'," -f $frameFg),
        ("        active_titlebar_border_bottom = '{0}'," -f $borderBottom),
        ("        inactive_titlebar_border_bottom = '{0}'," -f $borderBottom),
        ("        button_bg = '{0}'," -f $tabRowBg),
        ("        button_fg = '{0}'," -f $frameFg),
        ("        button_hover_bg = '{0}'," -f $tabBg),
        ("        button_hover_fg = '{0}'," -f $frameFg),
        '    },',
        '}'
    )
    Write-LainTextFile (Join-Path $Root 'wezterm-theme.lua') (($lines -join "`r`n") + "`r`n")
}

function Get-LainOhMyPoshExe {
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA 'Programs\oh-my-posh\bin\oh-my-posh.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\oh-my-posh\oh-my-posh.exe'),
        (Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\oh-my-posh.exe'),
        (Join-Path $env:ProgramFiles 'oh-my-posh\oh-my-posh.exe')
    )
    if($env:ProgramFiles -and (Test-Path -LiteralPath (Join-Path $env:ProgramFiles 'oh-my-posh\bin\oh-my-posh.exe'))){
        return (Join-Path $env:ProgramFiles 'oh-my-posh\bin\oh-my-posh.exe')
    }
    foreach($candidate in $candidates){
        if($candidate -and (Test-Path -LiteralPath $candidate)){ return $candidate }
    }
    $cmd = Get-Command oh-my-posh.exe -ErrorAction SilentlyContinue
    if(!$cmd){ $cmd = Get-Command oh-my-posh -ErrorAction SilentlyContinue }
    if($cmd -and $cmd.Source -and (Test-Path -LiteralPath $cmd.Source)){ return $cmd.Source }
    return ''
}

function Update-LainOhMyPoshTheme {
    param([string]$Root, $Config, $Theme)
    $Root = Get-LainRoot $Root
    $p = $Theme.prompt
    $o = $Config.prompt
    $bg = ConvertTo-LainHex6 $p.user
    $fg = ConvertTo-LainHex6 $p.userText
    $branchBg = ConvertTo-LainHex6 $p.branch
    $branchFg = ConvertTo-LainHex6 $p.branchText
    $pathBg = ConvertTo-LainHex6 $p.path
    $pathFg = ConvertTo-LainHex6 $p.pathText
    $clock = $p.clock; if(!$clock){ $clock = $p.status }
    $clockText = $p.clockText; if(!$clockText){ $clockText = $p.statusText }
    $clockBg = ConvertTo-LainHex6 $clock
    $clockFg = ConvertTo-LainHex6 $clockText
    $statusBg = ConvertTo-LainHex6 $p.status
    $statusFg = ConvertTo-LainHex6 $p.statusText
    $failBg = ConvertTo-LainHex6 $p.fail
    $failFg = ConvertTo-LainHex6 $p.failText
    $markHex = ConvertTo-LainHex6 $p.mark
    $cursorHex = ConvertTo-LainHex6 $p.cursor
    $arrow = [string][char]0xe0b0
    $cap = [string][char]0xe0b6
    $branchIcon = [string][char]0xe0a0

    $segments = New-Object System.Collections.ArrayList

    if($o.showUser){
        [void]$segments.Add([ordered]@{
            type = 'session'
            foreground = $fg
            background = $bg
            template = ' {{ .UserName }} '
        })
    }
    if($o.showBranch){
        [void]$segments.Add([ordered]@{
            type = 'git'
            foreground = $branchFg
            background = $branchBg
            template = ' {{ .HEAD }} '
            options = [ordered]@{
                fetch_status = $false
                fetch_stash_count = $false
                fetch_upstream_icon = $false
            }
        })
    }
    if($o.showPath){
        $pathStyle = if([string]$o.pathStyle -eq 'full'){ 'full' } else { 'folder' }
        [void]$segments.Add([ordered]@{
            type = 'path'
            foreground = $pathFg
            background = $pathBg
            template = ' {{ .Path }} '
            options = [ordered]@{
                style = $pathStyle
                home_icon = '~'
            }
        })
    }
    if($o.showClock){
        $timeFormat = 'Mon 02 Jan 15:04'
        if($o.PSObject.Properties.Name -contains 'timeFormat' -and $o.timeFormat){ $timeFormat = [string]$o.timeFormat }
        [void]$segments.Add([ordered]@{
            type = 'time'
            foreground = $clockFg
            background = $clockBg
            template = ' {{ .CurrentDate | date .Format }} '
            options = [ordered]@{ time_format = $timeFormat }
        })
    }
    if($o.showStatus){
        [void]$segments.Add([ordered]@{
            type = 'status'
            foreground = $statusFg
            foreground_templates = @(('{{ if gt .Code 0 }}' + $failFg + '{{ end }}'))
            background = $statusBg
            background_templates = @(('{{ if gt .Code 0 }}' + $failBg + '{{ end }}'))
            template = ' {{ if gt .Code 0 }}$!{{ else }}${{ end }} '
            options = [ordered]@{ always_enabled = $true }
        })
    }

    for($i = 0; $i -lt $segments.Count; $i++){
        if($i -eq 0){
            $segments[$i]['style'] = 'diamond'
            $segments[$i]['leading_diamond'] = $cap
            $segments[$i]['trailing_diamond'] = $arrow
        } else {
            $segments[$i]['style'] = 'powerline'
            $segments[$i]['powerline_symbol'] = $arrow
        }
    }

    $promptBlock = [ordered]@{
        type = 'prompt'
        alignment = 'left'
        segments = @($segments.ToArray())
    }
    $secondBlock = [ordered]@{
        type = 'prompt'
        alignment = 'left'
        newline = $true
        segments = @(
            [ordered]@{ type = 'text'; style = 'plain'; foreground = $markHex; template = ([string][char]0x25cf + ' ') },
            [ordered]@{ type = 'text'; style = 'plain'; foreground = $cursorHex; template = '> ' }
        )
    }
    $doc = [ordered]@{
        '$schema' = 'https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/main/themes/schema.json'
        version = 3
        final_space = $true
        blocks = @($promptBlock, $secondBlock)
    }
    $json = $doc | ConvertTo-Json -Depth 20
    Write-LainTextFile (Join-Path $Root 'omp.json') ($json + "`r`n")
}

function Get-LainMediaSignature {
    param([string]$Text)
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [Text.Encoding]::UTF8.GetBytes([string]$Text)
        return [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-','')
    } finally { $sha.Dispose() }
}

function Convert-LainImageBytesToAnsi {
    param([byte[]]$Bytes, [int]$Columns = 44)
    Add-Type -AssemblyName System.Drawing
    $ms = New-Object System.IO.MemoryStream
    try {
        $ms.Write($Bytes, 0, $Bytes.Length)
        $ms.Position = 0
        $img = [System.Drawing.Image]::FromStream($ms)
        try {
            if($img.Width -lt 1 -or $img.Height -lt 1){ throw 'Invalid image.' }
            $cols = [Math]::Max(12, [Math]::Min($Columns, 64))
            $ratio = [double]$img.Height / [double]$img.Width
            $pxH = [int][Math]::Round($cols * $ratio)
            if($pxH -lt 2){ $pxH = 2 }
            if(($pxH % 2) -ne 0){ $pxH += 1 }
            if($pxH -gt 120){ $pxH = 120 }
            $bmp = New-Object System.Drawing.Bitmap($cols, $pxH)
            $g = [System.Drawing.Graphics]::FromImage($bmp)
            try {
                $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
                $g.DrawImage($img, 0, 0, $cols, $pxH)
            } finally { $g.Dispose() }
            $sb = New-Object System.Text.StringBuilder
            $esc = [char]27
            for($y = 0; $y -lt $pxH; $y += 2){
                for($x = 0; $x -lt $cols; $x++){
                    $top = $bmp.GetPixel($x, $y)
                    $bottom = $bmp.GetPixel($x, $y + 1)
                    [void]$sb.Append($esc).Append('[38;2;').Append($top.R).Append(';').Append($top.G).Append(';').Append($top.B)
                    [void]$sb.Append('m').Append($esc).Append('[48;2;').Append($bottom.R).Append(';').Append($bottom.G).Append(';').Append($bottom.B)
                    [void]$sb.Append('m').Append([char]0x2580)
                }
                [void]$sb.Append($esc).Append('[0m').Append("`r`n")
            }
            $bmp.Dispose()
            return $sb.ToString()
        } finally { $img.Dispose() }
    } finally { $ms.Dispose() }
}

function Get-LainWelcomeSourceContent {
    param([string]$Root, [string]$Source)
    $Source = ([string]$Source).Trim()
    if(!$Source){ throw 'Empty welcome source.' }
    $imageExts = @('.png','.jpg','.jpeg','.gif','.bmp','.tif','.tiff','.ico')
    if($Source -match '^(?i)https?://'){
        $wc = New-Object System.Net.WebClient
        try {
            $wc.Headers.Add('User-Agent', 'Better-Terminal')
            $bytes = $wc.DownloadData($Source)
        } finally { $wc.Dispose() }
        try {
            return (Convert-LainImageBytesToAnsi $bytes 44)
        } catch {
            return ([Text.Encoding]::UTF8.GetString($bytes))
        }
    }
    $path = Resolve-LainPath $Root $Source
    if(!(Test-Path -LiteralPath $path)){ throw ('File not found: ' + $path) }
    $ext = [IO.Path]::GetExtension($path).ToLowerInvariant()
    if($imageExts -contains $ext){
        $bytes = [IO.File]::ReadAllBytes($path)
        try { return (Convert-LainImageBytesToAnsi $bytes 44) }
        catch { throw ('Could not render image (PNG, JPG, GIF and BMP are supported): ' + $_.Exception.Message) }
    }
    return ([IO.File]::ReadAllText($path, [Text.Encoding]::UTF8))
}

function Sync-LainWelcomeMedia {
    param([string]$Root, $Config)
    $Root = Get-LainRoot $Root
    $out = Join-Path $Root 'welcome.ans'
    $state = Join-Path $Root 'welcome.source'
    $art = ''
    $text = ''
    if($Config.shell.PSObject.Properties.Name -contains 'welcomeArtFile' -and $Config.shell.welcomeArtFile){ $art = [string]$Config.shell.welcomeArtFile }
    if($Config.shell.PSObject.Properties.Name -contains 'welcomeText' -and $Config.shell.welcomeText){ $text = [string]$Config.shell.welcomeText }
    $art = $art.Trim()
    if(!$art -and !$text){
        if(Test-Path -LiteralPath $out){ Remove-Item -LiteralPath $out -Force }
        if(Test-Path -LiteralPath $state){ Remove-Item -LiteralPath $state -Force }
        return
    }
    if($text){
        $current = ''
        if(Test-Path -LiteralPath $out){ $current = [IO.File]::ReadAllText($out, [Text.Encoding]::UTF8) }
        if($current -ne $text){ Write-LainTextFile $out $text }
        $sig = 'inline:' + (Get-LainMediaSignature $text)
        if(!(Test-Path -LiteralPath $state) -or ([IO.File]::ReadAllText($state) -ne $sig)){ Write-LainTextFile $state $sig }
        return
    }
    $previous = ''
    if(Test-Path -LiteralPath $state){ $previous = [IO.File]::ReadAllText($state) }
    if($previous -eq $art -and (Test-Path -LiteralPath $out)){ return }
    try {
        $content = Get-LainWelcomeSourceContent $Root $art
        Write-LainTextFile $out $content
        Write-LainTextFile $state $art
    } catch {
        Write-Warning ('Welcome media: ' + $_.Exception.Message)
    }
}

function Set-LainWelcomeText {
    param([string]$Root, $Config, [string]$Text)
    $Root = Get-LainRoot $Root
    $Config.shell.welcomeText = [string]$Text
    $Config.shell.welcomeArtFile = ''
    Save-LainConfig $Root $Config
    $out = Join-Path $Root 'welcome.ans'
    $state = Join-Path $Root 'welcome.source'
    if($Text){
        Write-LainTextFile $out $Text
        Write-LainTextFile $state ('inline:' + (Get-LainMediaSignature $Text))
    } else {
        if(Test-Path -LiteralPath $out){ Remove-Item -LiteralPath $out -Force }
        if(Test-Path -LiteralPath $state){ Remove-Item -LiteralPath $state -Force }
    }
}

function Set-LainWelcomeSource {
    param([string]$Root, $Config, [string]$Source)
    $Root = Get-LainRoot $Root
    $content = Get-LainWelcomeSourceContent $Root $Source
    Write-LainTextFile (Join-Path $Root 'welcome.ans') $content
    Write-LainTextFile (Join-Path $Root 'welcome.source') $Source.Trim()
    $Config.shell.welcomeArtFile = $Source.Trim()
    $Config.shell.welcomeText = ''
    Save-LainConfig $Root $Config
}

function Clear-LainWelcomeMedia {
    param([string]$Root, $Config)
    $Root = Get-LainRoot $Root
    $Config.shell.welcomeArtFile = ''
    $Config.shell.welcomeText = ''
    Save-LainConfig $Root $Config
    foreach($name in 'welcome.ans','welcome.source'){
        $path = Join-Path $Root $name
        if(Test-Path -LiteralPath $path){ Remove-Item -LiteralPath $path -Force }
    }
}

function Select-LainOpenFile {
    param([string]$Title = 'Select a file', [string]$Filter = 'All files (*.*)|*.*', [string]$InitialDirectory = '')
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = $Title
    $dlg.Filter = $Filter
    $dlg.Multiselect = $false
    $dlg.CheckFileExists = $true
    $dlg.RestoreDirectory = $true
    if($InitialDirectory -and (Test-Path -LiteralPath $InitialDirectory)){ $dlg.InitialDirectory = $InitialDirectory }
    try {
        if($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK){ return $dlg.FileName }
    } finally { $dlg.Dispose() }
    return $null
}

function Get-LainVideoFrame {
    param([string]$VideoPath, [string]$Root)
    $Root = Get-LainRoot $Root
    $mediaDir = Join-Path $Root 'media'
    New-Item -ItemType Directory -Path $mediaDir -Force | Out-Null
    $target = Join-Path $mediaDir 'wallpaper-video-frame.png'
    $ffmpeg = Get-Command ffmpeg.exe -ErrorAction SilentlyContinue
    if($ffmpeg){
        & $ffmpeg.Source -y -loglevel error -i $VideoPath -frames:v 1 $target 2>$null
        if($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $target)){ return $target }
    }
    if(-not ('LainShellThumb' -as [type])){
        Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class LainShellThumb {
    [StructLayout(LayoutKind.Sequential)] private struct SIZE { public int cx; public int cy; }
    private enum SIIGBF { RESIZETOFIT = 0x1, BIGGERSIZEOK = 0x2, THUMBNAILONLY = 0x10 }
    [ComImport, Guid("bcc18b79-ba16-442f-80c4-8a59c30c463b"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IShellItemImageFactory { [PreserveSig] int GetImage(SIZE size, SIIGBF flags, out IntPtr phbm); }
    [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)]
    private static extern void SHCreateItemFromParsingName(string path, IntPtr pbc, [MarshalAs(UnmanagedType.LPStruct)] Guid riid, [MarshalAs(UnmanagedType.Interface)] out IShellItemImageFactory factory);
    [DllImport("gdi32.dll")] private static extern bool DeleteObject(IntPtr hObject);
    public static bool Save(string path, string outPng, int size) {
        try {
            var iid = new Guid("bcc18b79-ba16-442f-80c4-8a59c30c463b");
            IShellItemImageFactory factory;
            SHCreateItemFromParsingName(path, IntPtr.Zero, iid, out factory);
            IntPtr hbitmap;
            int hr = factory.GetImage(new SIZE { cx = size, cy = size }, SIIGBF.THUMBNAILONLY | SIIGBF.BIGGERSIZEOK, out hbitmap);
            if (hr != 0 || hbitmap == IntPtr.Zero) return false;
            try {
                using (var bmp = System.Drawing.Image.FromHbitmap(hbitmap)) { bmp.Save(outPng, System.Drawing.Imaging.ImageFormat.Png); return true; }
            } finally { DeleteObject(hbitmap); }
        } catch { return false; }
    }
}
'@
    }
    $ok = [LainShellThumb]::Save($VideoPath, $target, 1920)
    if($ok -and (Test-Path -LiteralPath $target)){ return $target }
    throw 'Could not extract a video frame. Install ffmpeg or choose an image or GIF.'
}

function Convert-LainVideoToGif {
    param([string]$VideoPath, [string]$Root)
    $Root = Get-LainRoot $Root
    $mediaDir = Join-Path $Root 'media'
    New-Item -ItemType Directory -Path $mediaDir -Force | Out-Null
    $target = Join-Path $mediaDir 'wallpaper-animation.gif'
    $ffmpeg = Get-Command ffmpeg.exe -ErrorAction SilentlyContinue
    if(!$ffmpeg){ throw 'Animated video backgrounds require ffmpeg. Install it with: winget install Gyan.FFmpeg' }
    $filter = 'fps=10,scale=480:-1:flags=lanczos'
    $ffArgs = @('-y','-loglevel','error','-stream_loop','-1','-t','4','-i',$VideoPath,'-vf',$filter,'-loop','0',$target)
    & $ffmpeg.Source @ffArgs 2>$null
    if($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $target) -or ((Get-Item -LiteralPath $target).Length -lt 100)){
        throw 'Could not convert the video to an animated GIF.'
    }
    return $target
}

function Set-LainWallpaperFile {
    param([string]$Root, $Config, [string]$Path)
    $Root = Get-LainRoot $Root
    $full = (Resolve-Path -LiteralPath $Path).Path
    $ext = [IO.Path]::GetExtension($full).ToLowerInvariant()
    $videoExts = @('.mp4','.webm','.mov','.mkv','.avi','.m4v','.wmv','.flv','.mpg','.mpeg')
    $target = $full
    if($videoExts -contains $ext){
        try {
            $target = Convert-LainVideoToGif $full $Root
        } catch {
            $target = Get-LainVideoFrame $full $Root
        }
    }
    $Config.terminal.wallpaperPath = $target
    $Config.terminal.wallpaper = $true
    Save-LainConfig $Root $Config
    $theme = Find-LainTheme $Root $Config.theme
    if(!$theme){ $themes = @(Get-LainThemes $Root); $theme = $themes[0] }
    Update-LainPalette $Root $Config $theme
    Update-BetterTerminal $Root $Config $theme
    return $target
}

function Get-LainWeatherText {
    param([string]$Root)
    $Root = Get-LainRoot $Root
    $file = Join-Path $Root 'weather.txt'
    if(Test-Path -LiteralPath $file){
        $text = ([IO.File]::ReadAllText($file, [Text.Encoding]::UTF8)).Trim()
        if($text){ return $text }
    }
    return ''
}

function Update-LainWeather {
    param([string]$Root, [string]$Location)
    $Root = Get-LainRoot $Root
    $loc = ''
    if($Location -and $Location.Trim()){ $loc = [Uri]::EscapeDataString($Location.Trim()) }
    $url = 'https://wttr.in/' + $loc + '?format=%t+%C&lang=en'
    $tmp = Join-Path $env:TEMP ([guid]::NewGuid().ToString() + '.txt')
    & curl.exe -fsSL --max-time 15 -A 'Better-Terminal' $url -o $tmp 2>$null
    if($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $tmp)){
        if(Test-Path -LiteralPath $tmp){ Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        throw 'Weather service is unavailable. Check your connection or try another city.'
    }
    $text = ([IO.File]::ReadAllText($tmp, [Text.Encoding]::UTF8)).Trim()
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    $text = $text -replace ([string][char]27 + '\[[0-9;]*m'), ''
    $text = ($text -replace '\s+', ' ').Trim()
    if(!$text){ throw 'Weather service returned no data.' }
    Write-LainTextFile (Join-Path $Root 'weather.txt') $text
    return $text
}

function Get-LainStatSystemInfo {
    if($script:LainStatInfoCache){ return $script:LainStatInfoCache }
    $info = @{}
    try {
        $os = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
        $ver = if([int]$os.CurrentBuild -ge 22000){ '11' } else { '10' }
        $info['os'] = 'Windows ' + $ver + ' ' + [string]$os.DisplayVersion
        $info['osversion'] = [string]$os.DisplayVersion
        $info['build'] = [string]$os.CurrentBuild
    } catch {}
    try { $info['cpu'] = ((Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0').ProcessorNameString -replace '\(R\)|\(TM\)| CPU.*','').Trim() } catch { $info['cpu'] = '' }
    try {
        Add-Type -AssemblyName Microsoft.VisualBasic
        $ci = New-Object Microsoft.VisualBasic.Devices.ComputerInfo
        $info['ram'] = '{0:N1} GiB' -f ($ci.TotalPhysicalMemory / 1GB)
        $info['freeram'] = '{0:N1} GiB' -f ($ci.AvailablePhysicalMemory / 1GB)
    } catch {}
    try {
        $uptime = (Get-Date) - (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime
        $info['uptime'] = ('{0}d {1}h {2}m' -f [int]$uptime.TotalDays, $uptime.Hours, $uptime.Minutes)
    } catch { $info['uptime'] = '' }
    try {
        $bat = Get-CimInstance Win32_Battery -ErrorAction Stop | Select-Object -First 1
        if($bat -and $bat.EstimatedChargeRemaining){ $info['battery'] = [string]$bat.EstimatedChargeRemaining + '%' } else { $info['battery'] = 'n/a' }
    } catch { $info['battery'] = 'n/a' }
    try { $info['git'] = ((git --version) -replace 'git version |\.windows.*','') } catch { $info['git'] = 'n/a' }
    $script:LainStatInfoCache = $info
    return $info
}

function Resolve-LainStatValue {
    param([string]$Root, [string]$Value)
    $Root = Get-LainRoot $Root
    $out = [string]$Value
    $guard = 0
    while(($guard -lt 8) -and ($out -match '\{cmd:([^{}]*)\}')){
        $guard++
        $token = $Matches[0]
        $cmd = $Matches[1]
        $result = 'error'
        try {
            $raw = & ([scriptblock]::Create($cmd)) 2>$null | Out-String
            $result = ($raw -replace '\s+', ' ').Trim()
            if(!$result){ $result = ' ' }
            if($result.Length -gt 140){ $result = $result.Substring(0, 139) + '...' }
        } catch { $result = 'error' }
        $out = $out.Replace($token, $result)
    }

    # Windows %VAR% references (%CD% is kept for runtime substitution in the terminal).
    for($i = 0; $i -lt 30; $i++){
        $envMatches = [regex]::Matches($out, '%([A-Za-z_][A-Za-z0-9_]*)%')
        $changed = $false
        foreach($m in $envMatches){
            $name = $m.Groups[1].Value
            if($name -ieq 'CD'){ continue }
            $val = [Environment]::GetEnvironmentVariable($name)
            if($null -ne $val){
                $out = $out.Replace($m.Value, $val)
                $changed = $true
                break
            }
        }
        if(!$changed){ break }
    }
    # PowerShell $env:VAR references.
    for($i = 0; $i -lt 30; $i++){
        $envMatches = [regex]::Matches($out, '\$env:([A-Za-z_][A-Za-z0-9_]*)')
        $changed = $false
        foreach($m in $envMatches){
            $name = $m.Groups[1].Value
            if($name -ieq 'CD'){ continue }
            $val = [Environment]::GetEnvironmentVariable($name)
            if($null -ne $val){
                $out = $out.Replace($m.Value, $val)
                $changed = $true
                break
            }
        }
        if(!$changed){ break }
    }

    # {token} and {token:argument} placeholders for Windows variables, dates and system info.
    $pattern = '\{([a-zA-Z][a-zA-Z0-9_]*)(?::([^}]*))?\}'
    for($guard = 0; $guard -lt 40; $guard++){
        $matchesFound = [regex]::Matches($out, $pattern)
        if($matchesFound.Count -eq 0){ break }
        $changed = $false
        $info = $null
        foreach($m in $matchesFound){
            $name = $m.Groups[1].Value.ToLowerInvariant()
            $arg = $m.Groups[2].Value
            $replacement = $null
            switch($name){
                'weather' { $replacement = Get-LainWeatherText $Root; if(!$replacement){ $replacement = 'n/a' } }
                'env' {
                    if($arg){
                        $v = [Environment]::GetEnvironmentVariable($arg)
                        if($null -ne $v){ $replacement = $v } else { $replacement = '' }
                    }
                }
                'shell' { $replacement = 'PowerShell' }
                'user' { $replacement = [string]$env:USERNAME }
                'username' { $replacement = [string]$env:USERNAME }
                'host' { $replacement = [string]$env:COMPUTERNAME }
                'computername' { $replacement = [string]$env:COMPUTERNAME }
                'domain' { $replacement = [string]$env:USERDOMAIN }
                'userdomain' { $replacement = [string]$env:USERDOMAIN }
                'home' { $replacement = [string]$env:USERPROFILE }
                'profile' { $replacement = [string]$env:USERPROFILE }
                'appdata' { $replacement = [string]$env:APPDATA }
                'localappdata' { $replacement = [string]$env:LOCALAPPDATA }
                'temp' { $replacement = [string]$env:TEMP }
                'path' { $replacement = [string]$env:Path }
                'arch' { $replacement = [string]$env:PROCESSOR_ARCHITECTURE }
                'processor_architecture' { $replacement = [string]$env:PROCESSOR_ARCHITECTURE }
                'processor' { $replacement = [string]$env:PROCESSOR_IDENTIFIER }
                'psversion' { $replacement = $PSVersionTable.PSVersion.ToString() }
                'threads' { $replacement = [string][Environment]::ProcessorCount }
                'date' {
                    $fmt = if($arg){ $arg } else { 'yyyy-MM-dd' }
                    try { $replacement = [DateTime]::Now.ToString($fmt) } catch { $replacement = [DateTime]::Now.ToString('yyyy-MM-dd') }
                }
                'time' {
                    $fmt = if($arg){ $arg } else { 'HH:mm' }
                    try { $replacement = [DateTime]::Now.ToString($fmt) } catch { $replacement = [DateTime]::Now.ToString('HH:mm') }
                }
                'datetime' {
                    $fmt = if($arg){ $arg } else { 'yyyy-MM-dd HH:mm' }
                    try { $replacement = [DateTime]::Now.ToString($fmt) } catch { $replacement = [DateTime]::Now.ToString('yyyy-MM-dd HH:mm') }
                }
                'disk' {
                    $drive = if($arg){ $arg.TrimEnd(':', '\') } else { 'C' }
                    try {
                        $di = [IO.DriveInfo]::new($drive)
                        $replacement = ('{0:N1} GB free / {1:N1} GB' -f ($di.AvailableFreeSpace / 1GB), ($di.TotalSize / 1GB))
                    } catch { $replacement = 'n/a' }
                }
                default {
                    if(@('os','osversion','build','cpu','ram','freeram','uptime','battery','git') -contains $name){
                        if(!$info){ $info = Get-LainStatSystemInfo }
                        $replacement = [string]$info[$name]
                        if(!$replacement){ $replacement = 'n/a' }
                    }
                }
            }
            if($null -ne $replacement){
                $out = $out.Replace($m.Value, [string]$replacement)
                $changed = $true
                break
            }
        }
        if(!$changed){ break }
    }
    return $out
}

function Get-LainStatPlaceholdersHelp {
    return @(
        'Environment: {env:USERNAME}, %USERPROFILE%, $env:Path',
        'User/PC:     {user} {host} {domain} {profile} {home} {temp}',
        'System:      {os} {osversion} {build} {cpu} {threads} {ram} {freeram}',
        'More:        {uptime} {battery} {git} {arch} {psversion} {shell}',
        'Date/time:   {date:yyyy-MM-dd} {time:HH:mm} {datetime:yyyy-MM-dd HH:mm}',
        'Disk:        {disk:C}  or  {disk:D}',
        'Weather:     {weather}',
        'Custom:      {cmd:(Get-Process).Count}  {cmd:(Get-Date).ToString("HH:mm")}'
    )
}

function Get-LainBuiltinFonts {
    return @('Monocraft, Wired Pixel','Wired Pixel','Cascadia Code','Cascadia Mono','Consolas')
}

function Install-LainFontFromSource {
    param([string]$Root, $Config, [string]$Source)
    $Root = Get-LainRoot $Root
    $Source = ([string]$Source).Trim().Trim('"')
    if(!$Source){ throw 'No font file or URL was provided.' }
    $tempFile = $null
    $localPath = $Source
    if($Source -match '^(?i)https?://'){
        $uri = [Uri]$Source
        $ext = [IO.Path]::GetExtension($uri.AbsolutePath).ToLowerInvariant()
        if(@('.ttf','.otf','.ttc','.otc') -notcontains $ext){ $ext = '.ttf' }
        $tempFile = Join-Path $env:TEMP ([guid]::NewGuid().ToString() + $ext)
        $wc = New-Object System.Net.WebClient
        try {
            $wc.Headers.Add('User-Agent', 'Better-Terminal')
            $wc.DownloadFile($Source, $tempFile)
        } finally { $wc.Dispose() }
        $localPath = $tempFile
    } else {
        $localPath = [Environment]::ExpandEnvironmentVariables($localPath)
        if(![IO.Path]::IsPathRooted($localPath)){ $localPath = Join-Path (Get-Location).Path $localPath }
        if(!(Test-Path -LiteralPath $localPath)){ throw ('Font file not found: ' + $localPath) }
        $localPath = (Resolve-Path -LiteralPath $localPath).Path
    }
    try {
        $ext = [IO.Path]::GetExtension($localPath).ToLowerInvariant()
        if(@('.ttf','.otf','.ttc','.otc') -notcontains $ext){ throw 'Font must be a .ttf, .otf, .ttc or .otc file.' }
        $fontDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
        [IO.Directory]::CreateDirectory($fontDir) | Out-Null
        $fileName = [IO.Path]::GetFileName($localPath)
        $target = Join-Path $fontDir $fileName
        Copy-Item -LiteralPath $localPath -Destination $target -Force
        Add-Type -AssemblyName System.Drawing
        $family = ''
        $pfc = New-Object System.Drawing.Text.PrivateFontCollection
        try {
            $pfc.AddFontFile($target)
            if($pfc.Families.Count -gt 0){ $family = [string]$pfc.Families[0].Name }
        } catch {} finally { $pfc.Dispose() }
        if(!$family){ $family = [IO.Path]::GetFileNameWithoutExtension($target) }
        $fk = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
        if(!(Test-Path $fk)){ New-Item -Path $fk -Force | Out-Null }
        New-ItemProperty -Path $fk -Name ($family + ' (TrueType)') -Value $target -Force | Out-Null
        if(-not ('LainFont' -as [type])){
            Add-Type 'using System.Runtime.InteropServices;public class LainFont{[DllImport("gdi32.dll",CharSet=CharSet.Unicode)]public static extern int AddFontResource(string path);}'
        }
        [LainFont]::AddFontResource($target) | Out-Null
        $Config.terminal.fontFamily = $family
        Save-LainConfig $Root $Config
        $theme = Find-LainTheme $Root $Config.theme
        if(!$theme){ $themes = @(Get-LainThemes $Root); $theme = $themes[0] }
        Update-LainPalette $Root $Config $theme
        Update-BetterTerminal $Root $Config $theme
        Update-LainCard $Root
        return $family
    } finally {
        if($tempFile -and (Test-Path -LiteralPath $tempFile)){ Remove-Item -LiteralPath $tempFile -Force -ErrorAction SilentlyContinue }
    }
}

function Get-BetterTerminalSettingsPath {
    $path = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
    if(Test-Path -LiteralPath $path){ return $path }
    $path = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\settings.json'
    if(Test-Path -LiteralPath $path){ return $path }
    return $null
}

function Get-LainWallpaperPath {
    param([string]$SettingsPath, $Config)
    if($Config -and $Config.terminal.wallpaperPath){
        $custom = [Environment]::ExpandEnvironmentVariables(([string]$Config.terminal.wallpaperPath).Trim().Trim('"'))
        if($custom -and (Test-Path -LiteralPath $custom)){
            return (Resolve-Path -LiteralPath $custom).Path
        }
    }
    $folder = Split-Path -Parent $SettingsPath
    $blur = Join-Path $folder 'Minecraft-Cherry-Grove-Blur.png'
    if(Test-Path -LiteralPath $blur){ return $blur }
    $original = Join-Path $folder 'Minecraft-Cherry-Grove.png'
    if(Test-Path -LiteralPath $original){ return $original }
    return $null
}

function Set-LainProfileSettings {
    param($Profile, $Config, $Theme, [string]$WallpaperPath, [string]$TabTitle)
    $t = $Config.terminal
    foreach($name in 'background','foreground','cursorColor','fontSize','fontFace'){
        Remove-LainMember $Profile $name
    }
    Set-LainMember $Profile 'font' ([pscustomobject]@{ face = [string]$t.fontFamily; size = [int]$t.fontSize })
    Set-LainMember $Profile 'colorScheme' ([string]$Theme.scheme.name)
    Set-LainMember $Profile 'antialiasingMode' 'aliased'
    Set-LainMember $Profile 'cursorShape' ([string]$t.cursorShape)
    Set-LainMember $Profile 'padding' ([string]$t.padding)
    Set-LainMember $Profile 'opacity' ([int]$t.opacity)
    Set-LainMember $Profile 'useAcrylic' ([bool]$t.acrylic)
    $scroll = if([bool]$t.hideScrollbar){ 'hidden' } else { 'visible' }
    Set-LainMember $Profile 'scrollbarState' $scroll
    if($t.wallpaper -and $WallpaperPath){
        Set-LainMember $Profile 'backgroundImage' ([string]$WallpaperPath)
        Set-LainMember $Profile 'backgroundImageOpacity' ([math]::Round(([double]$t.backgroundOpacity / 100.0), 2))
        Set-LainMember $Profile 'backgroundImageStretchMode' 'uniformToFill'
        Set-LainMember $Profile 'backgroundImageAlignment' 'center'
    } else {
        foreach($name in 'backgroundImage','backgroundImageOpacity','backgroundImageStretchMode','backgroundImageAlignment'){
            Remove-LainMember $Profile $name
        }
    }
    if($TabTitle){
        Set-LainMember $Profile 'tabTitle' $TabTitle
        Set-LainMember $Profile 'suppressApplicationTitle' $true
    }
}

function Update-BetterTerminal {
    param([string]$Root, $Config, $Theme, [string]$SettingsPath)
    $Root = Get-LainRoot $Root
    if(!$SettingsPath){ $SettingsPath = Get-BetterTerminalSettingsPath }
    if(!$SettingsPath -or !(Test-Path -LiteralPath $SettingsPath)){
        throw 'Windows Terminal settings.json was not found. Open Windows Terminal once and run the installer again.'
    }
    $j = Read-LainJsonFile $SettingsPath
    if(!$j.profiles -or !$j.profiles.list){
        throw 'Windows Terminal settings have no profiles.'
    }
    if(!($j.profiles.PSObject.Properties.Name -contains 'defaults') -or $null -eq $j.profiles.defaults){
        $j.profiles | Add-Member -MemberType NoteProperty -Name defaults -Value (New-Object psobject) -Force
    }
    $defaults = $j.profiles.defaults
    $t = $Config.terminal
    $wall = $null
    if($t.wallpaper){
        $wall = Get-LainWallpaperPath $SettingsPath $Config
    }

    Set-LainProfileSettings $defaults $Config $Theme $wall $null

    $managedGuids = @(
        '{61c54bbd-c2c6-5271-96e7-009a87ff44bf}',
        '{0caa0dad-35be-5f56-a8ff-afceeeaa6101}'
    )
    $managedCount = 0
    foreach($prof in @($j.profiles.list)){
        if($null -eq $prof){ continue }
        $isManaged = $false
        if($prof.guid -in $managedGuids){ $isManaged = $true }
        elseif($prof.source -eq 'Windows.Terminal.PowershellCore'){ $isManaged = $true }
        elseif($prof.font -and ([string]$prof.font.face -match '(?i)monocraft|wired pixel')){ $isManaged = $true }
        elseif($prof.commandline -and ([string]$prof.commandline -match '(?i)(^|\\)(powershell|pwsh|cmd)\.exe$')){ $isManaged = $true }
        if(!$isManaged){ continue }

        if($prof.commandline){
            $cl = [string]$prof.commandline
            if($cl -match '(?i)\\cmd\.exe$'){
                Set-LainMember $prof 'commandline' ($cl + ' /k')
            } elseif($cl -match '(?i)(powershell|pwsh)\.exe$'){
                Set-LainMember $prof 'commandline' ($cl + ' -NoLogo')
            }
        }
        $label = if($prof.commandline -and ([string]$prof.commandline -match '(?i)\\cmd\.exe')){ 'CMD' }
                 elseif($prof.elevate){ 'PS Admin' }
                 else { 'PS' }
        Set-LainProfileSettings $prof $Config $Theme $wall $label
        $managedCount++
    }
    if($managedCount -eq 0){
        throw 'No compatible PowerShell or Command Prompt profiles were found in Windows Terminal settings.'
    }

    # Merge theme catalog into Windows Terminal settings without touching unrelated entries.
    $catalog = @(Get-LainThemes $Root)
    if($catalog.Count -eq 0){ throw 'themes.json has no themes.' }
    $names = @($catalog | ForEach-Object { [string]$_.name })

    $keepSchemes = @($j.schemes | Where-Object { $null -ne $_ -and ($names -notcontains [string]$_.name) })
    $newSchemes = @($catalog | ForEach-Object { $_.scheme })
    Set-LainMember $j 'schemes' ($keepSchemes + $newSchemes)

    $keepThemes = @($j.themes | Where-Object { $null -ne $_ -and ($names -notcontains [string]$_.name) })
    $newThemes = @($catalog | ForEach-Object { $_.window })
    Set-LainMember $j 'themes' ($keepThemes + $newThemes)

    Set-LainMember $j 'theme' ([string]$Theme.name)
    Set-LainMember $j 'launchMode' ([string]$t.launchMode)
    Set-LainMember $j 'alwaysShowTabs' ([bool]$t.showTabs)
    Set-LainMember $j 'showTabsInTitlebar' $true
    Set-LainMember $j 'showTerminalTitleInTitlebar' $false
    Set-LainMember $j 'tabWidthMode' 'compact'
    Set-LainMember $j 'useAcrylicInTabRow' $true
    Set-LainMember $j 'initialCols' ([int]$t.columns)
    Set-LainMember $j 'initialRows' ([int]$t.rows)
    Set-LainMember $j 'centerOnLaunch' $true
    Set-LainMember $j 'copyOnSelect' ([bool]$t.copyOnSelect)
    Set-LainMember $j 'focusFollowMouse' ([bool]$t.focusFollowMouse)
    Set-LainMember $j 'alwaysOnTop' ([bool]$t.alwaysOnTop)
    Set-LainMember $j 'disableAnimations' ([bool]$t.disableAnimations)

    $hasFocusKey = $false
    foreach($kb in @($j.keybindings)){
        if($kb -and $kb.keys -eq 'ctrl+alt+f'){ $hasFocusKey = $true }
    }
    if(!$hasFocusKey){
        $actions = @($j.actions | Where-Object { $null -ne $_ })
        $actions += [pscustomobject]@{ id = 'User.LainFocus'; command = 'toggleFocusMode' }
        Set-LainMember $j 'actions' ([object[]]$actions)
        $keys = @($j.keybindings | Where-Object { $null -ne $_ })
        $keys += [pscustomobject]@{ id = 'User.LainFocus'; keys = 'ctrl+alt+f' }
        Set-LainMember $j 'keybindings' ([object[]]$keys)
    }

    $hasNewTab = $false
    foreach($kb in @($j.keybindings)){
        if($kb -and ($kb.keys -eq 'ctrl+shift+t' -or $kb.id -eq 'Terminal.OpenNewTab')){ $hasNewTab = $true }
    }
    if(!$hasNewTab){
        $keys = @($j.keybindings | Where-Object { $null -ne $_ })
        $keys += [pscustomobject]@{ id = 'Terminal.OpenNewTab'; keys = 'ctrl+shift+t' }
        Set-LainMember $j 'keybindings' ([object[]]$keys)
    }

    $hasCtrlT = $false
    foreach($kb in @($j.keybindings)){
        if($kb -and $kb.keys -eq 'ctrl+t'){ $hasCtrlT = $true }
    }
    if(!$hasCtrlT){
        $keys = @($j.keybindings | Where-Object { $null -ne $_ })
        $keys += [pscustomobject]@{ id = 'Terminal.OpenNewTab'; keys = 'ctrl+t' }
        Set-LainMember $j 'keybindings' ([object[]]$keys)
    }

    Write-LainTextFile $SettingsPath (($j | ConvertTo-Json -Depth 50) + "`r`n")
}

function Update-LainCard {
    param([string]$Root)
    $Root = Get-LainRoot $Root
    $script = Join-Path $Root 'card.ps1'
    if(Test-Path -LiteralPath $script){
        & $script $Root
    }
}

function Invoke-LainApply {
    param([string]$Root, $Config, $Theme, [switch]$SaveConfig, [switch]$Card)
    $Root = Get-LainRoot $Root
    if(!$Theme){ $Theme = Find-LainTheme $Root $Config.theme }
    if(!$Theme){ throw 'No theme found in themes.json.' }
    if($SaveConfig){ Save-LainConfig $Root $Config }
    Update-LainPalette $Root $Config $Theme
    Update-BetterTerminal $Root $Config $Theme
    if($Card){ Update-LainCard $Root }
}

function Get-LainPromptPreview {
    param($Theme, $Config)
    $e = [char]27
    $p = $Theme.prompt
    $cap = [string][char]0xe0b6
    $arrow = [string][char]0xe0b0
    $branchIcon = [string][char]0xe0a0
    $segments = New-Object System.Collections.ArrayList

    if($Config.prompt.showUser){
        [void]$segments.Add(@{ Bg = (ConvertTo-LainRgbString $p.user); Fg = (ConvertTo-LainRgbString $p.userText); Text = $env:USERNAME })
    }
    if($Config.prompt.showBranch){
        [void]$segments.Add(@{ Bg = (ConvertTo-LainRgbString $p.branch); Fg = (ConvertTo-LainRgbString $p.branchText); Text = ($branchIcon + ' main') })
    }
    if($Config.prompt.showPath){
        $pathText = if($Config.prompt.pathStyle -eq 'full'){ '~/projects' } else { '~' }
        [void]$segments.Add(@{ Bg = (ConvertTo-LainRgbString $p.path); Fg = (ConvertTo-LainRgbString $p.pathText); Text = $pathText })
    }
    if($Config.prompt.showClock){
        $clock = $p.clock; if(!$clock){ $clock = $p.status }
        $clockText = $p.clockText; if(!$clockText){ $clockText = $p.statusText }
        [void]$segments.Add(@{ Bg = (ConvertTo-LainRgbString $clock); Fg = (ConvertTo-LainRgbString $clockText); Text = (Get-Date -Format 'HH:mm') })
    }
    if($Config.prompt.showStatus){
        [void]$segments.Add(@{ Bg = (ConvertTo-LainRgbString $p.status); Fg = (ConvertTo-LainRgbString $p.statusText); Text = '$' })
    }

    $out = ''
    if($segments.Count -gt 0){
        $first = $segments[0]
        $out += $e + '[0;38;2;' + $first.Bg + 'm' + $cap
        $out += $e + '[48;2;' + $first.Bg + ';38;2;' + $first.Fg + 'm ' + $first.Text + ' '
        $prev = $first.Bg
        for($i = 1; $i -lt $segments.Count; $i++){
            $seg = $segments[$i]
            $out += $e + '[38;2;' + $prev + ';48;2;' + $seg.Bg + 'm' + $arrow
            $out += $e + '[38;2;' + $seg.Fg + 'm ' + $seg.Text + ' '
            $prev = $seg.Bg
        }
        $out += $e + '[0;38;2;' + $prev + 'm' + $arrow + $e + '[0m'
    }
    $out += "`n"
    $out += $e + '[0;38;2;' + (ConvertTo-LainRgbString $p.mark) + 'm' + [char]0x25cf + ' '
    $out += $e + '[0;38;2;' + (ConvertTo-LainRgbString $p.cursor) + 'm>' + $e + '[0m '
    return $out
}

function Invoke-LainThemePicker {
    param([string]$Root)
    $Root = Get-LainRoot $Root
    $themes = @(Get-LainThemes $Root)
    if($themes.Count -eq 0){ throw 'No themes found in themes.json.' }
    if([Console]::IsInputRedirected -or [Console]::IsOutputRedirected){
        Write-Host 'The interactive theme picker needs a console. Run: ttheme <name>'
        return $null
    }

    $config = Get-LainConfig $Root
    $e = [char]27
    $selected = 0
    for($i = 0; $i -lt $themes.Count; $i++){
        if($themes[$i].name -eq $config.theme){ $selected = $i }
    }
    $origCursor = $true
    $chosen = $null

    try {
        try { $origCursor = [Console]::CursorVisible; [Console]::CursorVisible = $false } catch {}
        $done = $false
        while(!$done){
            [Console]::Clear()
            Write-Host ''
            Write-Host ('  ' + $e + '[1mBetter Terminal' + $e + '[0m  ' + $e + '[2mTheme picker' + $e + '[0m')
            Write-Host ('  ' + $e + '[2mUp/Down to move, Enter to apply, Esc to cancel.' + $e + '[0m')
            Write-Host ''
            for($i = 0; $i -lt $themes.Count; $i++){
                $t = $themes[$i]
                $isSelected = ($i -eq $selected)
                $isCurrent = ($t.name -eq $config.theme)
                $swatches = ''
                foreach($key in 'background','red','green','yellow','blue','purple','cyan','foreground'){
                    $swatches += $e + '[48;2;' + (ConvertTo-LainRgbString $t.scheme.$key) + 'm  '
                }
                $swatches += $e + '[0m'
                $accent = ConvertTo-LainRgbString $t.prompt.user
                $prefix = if($isSelected){ $e + '[1;38;2;' + $accent + 'm> ' + $e + '[0m' } else { '  ' }
                $plainName = $t.name.PadRight(11)
                $coloredName = if($isSelected){ $e + '[1;38;2;' + $accent + 'm' + $plainName + $e + '[0m' } else { $e + '[1m' + $plainName + $e + '[0m' }
                $currentSlot = if($isCurrent){ '(current)' } else { '' }
                $currentSlot = $currentSlot.PadRight(10)
                Write-Host ('  ' + $prefix + $coloredName + $e + '[2m' + $currentSlot + $e + '[0m' + $swatches)
            }

            $sel = $themes[$selected]
            Write-Host ''
            Write-Host ('  ' + $e + '[1mPreview' + $e + '[0m  ' + $e + '[2m' + [string]$sel.description + $e + '[0m')
            Write-Host ''
            $preview = Get-LainPromptPreview $sel $config
            Write-Host ('   ' + $preview)
            $bg = ConvertTo-LainRgbString $sel.scheme.background
            $fg = ConvertTo-LainRgbString $sel.scheme.foreground
            Write-Host ('   ' + $e + '[0m' + $e + '[48;2;' + $bg + ';38;2;' + $fg + 'm  Sample: git status, files, and the Better Terminal prompt.  ' + $e + '[0m')
            $chips = ''
            foreach($key in 'black','red','green','yellow','blue','purple','cyan','white','brightBlack','brightRed','brightGreen','brightYellow','brightBlue','brightPurple','brightCyan','brightWhite'){
                $chips += $e + '[48;2;' + (ConvertTo-LainRgbString $sel.scheme.$key) + 'm  '
            }
            Write-Host ('   ' + $e + '[2mANSI' + $e + '[0m ' + $chips + $e + '[0m')
            Write-Host ''
            Write-Host ('  ' + $e + '[2mUp/Down move   Enter apply   Esc cancel' + $e + '[0m')

            $key = [Console]::ReadKey($true)
            $k = [string]$key.Key
            if($k -eq 'UpArrow'){
                $selected = ($selected - 1 + $themes.Count) % $themes.Count
            } elseif($k -eq 'DownArrow'){
                $selected = ($selected + 1) % $themes.Count
            } elseif($k -eq 'Enter'){
                $chosen = $themes[$selected]
                $done = $true
            } elseif($k -eq 'Escape' -or $key.KeyChar -eq 'q' -or $key.KeyChar -eq 'Q'){
                $done = $true
            }
        }
    } finally {
        try { [Console]::CursorVisible = $origCursor } catch {}
        [Console]::Clear()
    }

    if($chosen){
        $config.theme = [string]$chosen.name
        Invoke-LainApply $Root $config $chosen -SaveConfig -Card
        Write-Host ('Theme applied: ' + $e + '[1;38;2;' + (ConvertTo-LainRgbString $chosen.prompt.user) + 'm' + $chosen.name + $e + '[0m')
        Write-Host ('  ' + $e + '[2mWindows Terminal reloads its settings automatically.' + $e + '[0m')
        return $chosen
    }
    Write-Host 'Theme unchanged.'
    return $null
}
