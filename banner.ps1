if(!$global:LainShown -and ![Console]::IsOutputRedirected){
    $root = Join-Path $env:LOCALAPPDATA 'LainTerminal'
    $show = $true
    $LainPalette = $null
    $LainOptions = $null
    $palettePath = Join-Path $root 'palette.ps1'
    if(Test-Path -LiteralPath $palettePath){
        . $palettePath
        if($LainOptions -and $LainOptions.ContainsKey('ShowBanner')){
            $show = [bool]$LainOptions.ShowBanner
        }
    }
    $global:LainShown = $true
    if(!$show){ return }
    if([Environment]::GetCommandLineArgs() -notcontains '-NoLogo'){
        Clear-Host
    }
    if([Console]::WindowWidth -lt 74 -or [Console]::WindowHeight -lt 23){
        return
    }

    $e = [char]27
    $showLain = $true
    $showStats = $true
    $showClock = $false
    $showDate = $false
    $artFile = ''
    if($LainOptions){
        if($LainOptions.ContainsKey('WelcomeShowLain')){ $showLain = [bool]$LainOptions.WelcomeShowLain }
        if($LainOptions.ContainsKey('WelcomeShowStats')){ $showStats = [bool]$LainOptions.WelcomeShowStats }
        if($LainOptions.ContainsKey('WelcomeShowClock')){ $showClock = [bool]$LainOptions.WelcomeShowClock }
        if($LainOptions.ContainsKey('WelcomeShowDate')){ $showDate = [bool]$LainOptions.WelcomeShowDate }
        if($LainOptions.ContainsKey('WelcomeArtFile')){ $artFile = [string]$LainOptions.WelcomeArtFile }
    }

    if($artFile -and (Test-Path -LiteralPath $artFile)){
        $text = [IO.File]::ReadAllText($artFile, [Text.Encoding]::UTF8)
        Write-Host -NoNewline $text
        if($text.Length -gt 0 -and !$text.EndsWith("`n")){ Write-Host '' }
    }

    $cardFile = ''
    if($showLain){
        $cardFile = Join-Path $root 'PowerShell.ans'
    } elseif($showStats){
        $cardFile = Join-Path $root 'stats.ans'
    }
    if($cardFile -and (Test-Path -LiteralPath $cardFile)){
        $text = [IO.File]::ReadAllText($cardFile, [Text.Encoding]::UTF8)
        Write-Host -NoNewline $text
        if($text.Length -gt 0 -and !$text.EndsWith("`n")){ Write-Host '' }
    }

    if(($showClock -or $showDate) -and $LainPalette){
        $line = '  '
        $hasPart = $false
        if($showClock){
            $line += $e + '[0;38;2;' + [string]$LainPalette.CardName + 'm' + (Get-Date -Format 'HH:mm')
            $hasPart = $true
        }
        if($showDate){
            if($hasPart){ $line += '  ' }
            $line += $e + '[0;38;2;' + [string]$LainPalette.CardDim + 'm'
            $line += [DateTime]::Now.ToString('dddd, dd MMMM yyyy', [Globalization.CultureInfo]::InvariantCulture)
            $hasPart = $true
        }
        if($hasPart){
            $line += $e + '[0m'
            Write-Host $line
        }
    }
}
