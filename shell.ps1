function global:gs { git status -sb @args }
function global:gd { git diff @args }
function global:gb { git branch @args }
function global:glog { git log --graph --oneline --decorate -15 @args }
function global:ruta { $PWD.Path }
function global:ayudaGit { Get-Content "$env:LOCALAPPDATA\LainTerminal\ayuda.txt" }
function global:prompt {
    $ok = $?
    $previous = $global:LASTEXITCODE
    if (!$global:LainShown) {
        $global:LainShown = $true
        Write-Host (Get-Content "$env:LOCALAPPDATA\LainTerminal\lain.txt" -Raw)

    }
    $e=[char]27
    Write-Host "$e[48;2;100;66;160;97m $env:USERNAME $e[0m$e[38;2;255;140;206m /$e[0m" -NoNewline
    if ($PWD.Provider.Name -eq "FileSystem" -and (Get-Command git.exe -ErrorAction SilentlyContinue)) {
        $branch = git.exe -C $PWD.Path symbolic-ref --short -q HEAD 2>$null
        if (!$branch -and $LASTEXITCODE -eq 1) {
            $branch = git.exe -C $PWD.Path rev-parse --short HEAD 2>$null
        }
        if ($branch) { Write-Host " [$branch]" -NoNewline -ForegroundColor Magenta }
    }
    $global:LASTEXITCODE = $previous
    if ($ok) { Write-Host ' >>' -ForegroundColor Green -NoNewline }
    else { Write-Host ' >>' -ForegroundColor Red -NoNewline }
    ' '
}

