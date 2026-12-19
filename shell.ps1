function global:gs { git status -sb @args }
function global:gd { git diff @args }
function global:gb { git branch @args }
function global:glog { git log --graph --oneline --decorate -15 @args }
function global:cwd { $PWD.Path }
function global:gitHelp { Get-Content "$env:LOCALAPPDATA\BetterTerminal\help.txt" }
function global:ttheme { & "$env:LOCALAPPDATA\BetterTerminal\theme.ps1" @args }
function global:tcustomice { & "$env:LOCALAPPDATA\BetterTerminal\customize.ps1" @args }
function global:tcustomize { & "$env:LOCALAPPDATA\BetterTerminal\customize.ps1" @args }
function global:better-terminal { & "$env:LOCALAPPDATA\BetterTerminal\better-terminal.ps1" @args }

function global:prompt {
    $ok = $?
    $previous = $global:LASTEXITCODE
    $root = Join-Path $env:LOCALAPPDATA 'BetterTerminal'
    if(Test-Path (Join-Path $root 'palette.ps1')){
        . (Join-Path $root 'palette.ps1')
    }
    if(!$LainPalette){
        $LainPalette = @{
            User='207;170;255'; UserText='28;34;50'; Branch='255;238;144'; BranchText='28;34;50'
            Path='47;110;117'; PathText='232;255;252'; Status='106;54;166'; StatusText='255;249;255'
            Clock='58;47;85'; ClockText='232;223;255'; Fail='199;67;107'; FailText='255;255;255'
            Mark='114;247;218'; Cursor='139;233;181'
        }
    }
    if(!$LainOptions){
        $LainOptions = @{
            ShowUser=$true; ShowBranch=$true; ShowPath=$false; ShowClock=$false
            ShowStatus=$true; ShowBanner=$true; PathStyle='leaf'; FontFamily='Monocraft, Wired Pixel'
        }
    }
    if(!$global:LainShown){ & (Join-Path $root 'banner.ps1') }
    $e = [char]27
    $cap = [string][char]0xe0b6
    $arrow = [string][char]0xe0b0
    $branchIcon = [string][char]0xe0a0

    $branch = $null
    if ($PWD.Provider.Name -eq 'FileSystem') {
        if(!$global:LainGitChecked){
            $global:LainGitChecked = $true
            $gitCmd = Get-Command git.exe -ErrorAction SilentlyContinue
            if($gitCmd){ $global:LainGitExe = $gitCmd.Source }
        }
        if($global:LainGitExe){
            $probe = $PWD.Path
            $inRepo = $false
            for($depth = 0; $depth -lt 24 -and $probe; $depth++){
                if(Test-Path -LiteralPath (Join-Path $probe '.git')){ $inRepo = $true; break }
                $parent = Split-Path -Parent $probe
                if(!$parent -or $parent -eq $probe){ break }
                $probe = $parent
            }
            if($inRepo){
                $branch = & $global:LainGitExe -C $PWD.Path symbolic-ref --short -q HEAD 2>$null
                if (!$branch -and $LASTEXITCODE -eq 1) {
                    $branch = & $global:LainGitExe -C $PWD.Path rev-parse --short HEAD 2>$null
                }
            }
        }
    }
    $global:LASTEXITCODE = $previous

    $segments = @()
    if($LainOptions.ShowUser){
        $segments += [pscustomobject]@{ Bg = [string]$LainPalette.User; Fg = [string]$LainPalette.UserText; Text = [string]$env:USERNAME }
    }
    if($LainOptions.ShowBranch -and $branch){
        $segments += [pscustomobject]@{ Bg = [string]$LainPalette.Branch; Fg = [string]$LainPalette.BranchText; Text = ($branchIcon + ' ' + $branch) }
    }
    if($LainOptions.ShowPath){
        $pathLabel = '?'
        if($PWD.Provider.Name -eq 'FileSystem'){
            $full = $PWD.Path
            $homePath = [Environment]::GetFolderPath('UserProfile')
            $style = [string]$LainOptions.PathStyle
            if(!$style){ $style = 'leaf' }
            if($style -eq 'full'){
                if($homePath -and $full.StartsWith($homePath, [StringComparison]::OrdinalIgnoreCase)){
                    $pathLabel = '~' + $full.Substring($homePath.Length).Replace('\','/')
                    if($pathLabel -eq '~/'){ $pathLabel = '~' }
                } else {
                    $pathLabel = $full
                }
            } else {
                if($homePath -and $full -eq $homePath){
                    $pathLabel = '~'
                } else {
                    $leaf = Split-Path -Leaf $full
                    if(!$leaf){ $leaf = $full.TrimEnd('\') }
                    $pathLabel = $leaf
                }
            }
        }
        $segments += [pscustomobject]@{ Bg = [string]$LainPalette.Path; Fg = [string]$LainPalette.PathText; Text = $pathLabel }
    }
    if($LainOptions.ShowClock){
        $segments += [pscustomobject]@{ Bg = [string]$LainPalette.Clock; Fg = [string]$LainPalette.ClockText; Text = (Get-Date -Format 'HH:mm') }
    }
    if($LainOptions.ShowStatus){
        if($ok){
            $segments += [pscustomobject]@{ Bg = [string]$LainPalette.Status; Fg = [string]$LainPalette.StatusText; Text = '$' }
        } else {
            $segments += [pscustomobject]@{ Bg = [string]$LainPalette.Fail; Fg = [string]$LainPalette.FailText; Text = '$!' }
        }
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
    Write-Host $out
    $line = $e + '[0;38;2;' + [string]$LainPalette.Mark + 'm' + [char]0x25cf + ' '
    $line += $e + '[0;38;2;' + [string]$LainPalette.Cursor + 'm>' + $e + '[0m'
    Write-Host $line -NoNewline
    ' '
}

# Oh My Posh prompt engine (falls back to the built-in prompt when unavailable or disabled).
$ompRoot = Join-Path $env:LOCALAPPDATA 'BetterTerminal'
$ompActive = $false
$paletteFile = Join-Path $ompRoot 'palette.ps1'
if(Test-Path -LiteralPath $paletteFile){
    . $paletteFile
    if($LainOptions -and $LainOptions.UseOhMyPosh -and $LainOptions.OhMyPoshExe -and (Test-Path -LiteralPath ([string]$LainOptions.OhMyPoshExe))){
        $ompConfig = Join-Path $ompRoot 'omp.json'
        if(Test-Path -LiteralPath $ompConfig){
            try {
                $ompDir = Split-Path -Parent ([string]$LainOptions.OhMyPoshExe)
                if($ompDir -and (($env:Path -split ';') -notcontains $ompDir)){ $env:Path = $ompDir + ';' + $env:Path }
                $ompInit = & ([string]$LainOptions.OhMyPoshExe) init pwsh --config $ompConfig 2>$null | Out-String
                if($ompInit){
                    Invoke-Expression $ompInit
                    $ompActive = $true
                }
            } catch {}
        }
    }
}
if($ompActive){
    if(!$global:LainShown -and ![Console]::IsOutputRedirected){
        & (Join-Path $ompRoot 'banner.ps1')
    }
}
