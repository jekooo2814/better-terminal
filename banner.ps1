if(!$global:LainShown -and ![Console]::IsOutputRedirected){
    $global:LainShown=$true
    if([Console]::WindowWidth -ge 74 -and [Console]::WindowHeight -ge 23){
        [Console]::Write([IO.File]::ReadAllText("$env:LOCALAPPDATA\LainTerminal\PowerShell.ans"))
    }
}
