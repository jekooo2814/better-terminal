if(!$global:LainShown -and ![Console]::IsOutputRedirected){
    $global:LainShown=$true
    if([Environment]::GetCommandLineArgs() -notcontains '-NoLogo'){
        Clear-Host
    }
    if([Console]::WindowWidth -ge 74 -and [Console]::WindowHeight -ge 23){
        $art=[IO.File]::ReadAllText("$env:LOCALAPPDATA\LainTerminal\PowerShell.ans",[Text.Encoding]::UTF8)
        Write-Host -NoNewline $art
    }
}
