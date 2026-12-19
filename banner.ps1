if(!$global:LainShown -and ![Console]::IsOutputRedirected){
    $root = Join-Path $env:LOCALAPPDATA 'LainTerminal'
    $show = $true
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
    if([Console]::WindowWidth -ge 74 -and [Console]::WindowHeight -ge 23){
        $art = [IO.File]::ReadAllText((Join-Path $root 'PowerShell.ans'), [Text.Encoding]::UTF8)
        Write-Host -NoNewline $art
    }
}
