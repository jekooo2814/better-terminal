if(!$global:LainShown -and ![Console]::IsOutputRedirected){
    $root = Join-Path $env:LOCALAPPDATA 'BetterTerminal'
    $show = $true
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

    $showLain = $true
    $showStats = $true
    if($LainOptions){
        if($LainOptions.ContainsKey('WelcomeShowLain')){ $showLain = [bool]$LainOptions.WelcomeShowLain }
        if($LainOptions.ContainsKey('WelcomeShowStats')){ $showStats = [bool]$LainOptions.WelcomeShowStats }
    }

    $mediaFile = Join-Path $root 'welcome.ans'
    if(Test-Path -LiteralPath $mediaFile){
        $text = [IO.File]::ReadAllText($mediaFile, [Text.Encoding]::UTF8)
        if($text.Length -gt 0){
            Write-Host -NoNewline $text
            if(!$text.EndsWith("`n")){ Write-Host '' }
        }
    }

    $cardFile = ''
    if($showLain){
        $cardFile = Join-Path $root 'PowerShell.ans'
    } elseif($showStats){
        $cardFile = Join-Path $root 'stats.ans'
    }
    if($cardFile -and (Test-Path -LiteralPath $cardFile)){
        $text = [IO.File]::ReadAllText($cardFile, [Text.Encoding]::UTF8)
        $cwd = $PWD.Path
        $leaf = Split-Path -Leaf $cwd
        if(!$leaf){ $leaf = $cwd }
        $text = $text.Replace('%CD%', $cwd).Replace('{cwd}', $cwd).Replace('{folder}', $leaf)
        Write-Host -NoNewline $text
        if($text.Length -gt 0 -and !$text.EndsWith("`n")){ Write-Host '' }
    }
}
