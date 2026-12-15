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
        & "$env:LOCALAPPDATA\LainTerminal\banner.ps1"

    }
    $e=[char]27
    $branch=$null
    if ($PWD.Provider.Name -eq "FileSystem" -and (Get-Command git.exe -ErrorAction SilentlyContinue)) {
        $branch = git.exe -C $PWD.Path symbolic-ref --short -q HEAD 2>$null
        if (!$branch -and $LASTEXITCODE -eq 1) {
            $branch = git.exe -C $PWD.Path rev-parse --short HEAD 2>$null
        }
    }
    $global:LASTEXITCODE=$previous
    $rose='224;103;120'
    $gold='255;238;144'
    $blue='66;161;245'
    $ink='28;34;50'
    $arrow=[char]0xe0b0
    $out="$e[0;38;2;"+$rose+"m$([char]0xe0b6)$e[48;2;"+$rose+";38;2;"+$ink+"m $env:USERNAME "
    $prev=$rose
    if($branch){
        $out+="$e[38;2;"+$rose+";48;2;"+$gold+"m$arrow$e[38;2;"+$ink+"m $([char]0xe0a0) $branch "
        $prev=$gold
    }
    $status=if($ok){'$'}else{'$!'}
    $out+="$e[38;2;"+$prev+";48;2;"+$blue+"m$arrow$e[38;2;"+$ink+"m $status $e[0;38;2;"+$blue+"m$arrow$e[0m"
    Write-Host $out
    Write-Host "$e[36m$([char]0x25cf) $e[92m>$e[0m" -NoNewline
    ' '
}
