param([string]$Root = '', [string]$Zip)
$ErrorActionPreference = 'Stop'
if(!$Root){ $Root = Join-Path $env:LOCALAPPDATA 'BetterTerminal' }
New-Item -ItemType Directory -Path $Root -Force | Out-Null

# Clink for Command Prompt.
if(!(Test-Path -LiteralPath (Join-Path $Root 'clink\clink_x64.exe'))){
    if(!$Zip){
        $Zip = Join-Path $env:TEMP ([guid]::NewGuid().ToString() + '.zip')
        curl.exe -fsSL -H 'Accept: application/octet-stream' https://api.github.com/repos/chrisant996/clink/releases/assets/784221336 -o $Zip
        if($LASTEXITCODE -ne 0){ throw 'Could not download Clink.' }
    }
    if((Get-FileHash -LiteralPath $Zip).Hash -ne '89cb2deccad968e5569eb039baca51a27add52d90e71a37d4f60de19265380d5'){
        throw 'Clink: hash mismatch.'
    }
    Expand-Archive -LiteralPath $Zip -DestinationPath (Join-Path $Root 'clink') -Force
}
$scriptsDir = Join-Path $Root 'scripts'
$profileDir = Join-Path $Root 'profile'
New-Item -ItemType Directory -Path $scriptsDir,$profileDir -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'lain.lua') -Destination $scriptsDir -Force

$clinkSettings = Join-Path $profileDir 'clink_settings'
$settingsLines = @()
if(Test-Path -LiteralPath $clinkSettings){
    $settingsLines = @(Get-Content -LiteralPath $clinkSettings)
}
if($settingsLines -notcontains 'cmd.get_errorlevel = True'){ $settingsLines += 'cmd.get_errorlevel = True' }
if($settingsLines -notcontains 'clink.autoupdate = off'){ $settingsLines += 'clink.autoupdate = off' }
Set-Content -LiteralPath $clinkSettings -Value $settingsLines -Encoding ASCII

# Fonts: Wired Pixel comes with the repo and Monocraft is downloaded from its release.
$fontDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
$fk = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
[IO.Directory]::CreateDirectory($fontDir) | Out-Null
if(!(Test-Path $fk)){ New-Item -Path $fk -Force | Out-Null }
Add-Type 'using System.Runtime.InteropServices;public class LainFont{[DllImport("gdi32.dll",CharSet=CharSet.Unicode)]public static extern int AddFontResource(string path);}'

$wired = Join-Path $fontDir 'WiredPixel.ttf'
$wiredAdded = $false
if(!(Test-Path -LiteralPath $wired)){
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'WiredPixel.ttf') -Destination $wired
    $wiredAdded = $true
}
New-ItemProperty -Path $fk -Name 'Wired Pixel (TrueType)' -Value $wired -Force | Out-Null
if($wiredAdded){ [LainFont]::AddFontResource($wired) | Out-Null }

$mono = Join-Path $fontDir 'Monocraft.ttc'
$monoValue = $null
try { $monoValue = (Get-Item $fk).GetValue('Monocraft (TrueType)') } catch {}
if(!$monoValue -or !(Test-Path -LiteralPath $mono)){
    $tempFont = Join-Path $env:TEMP ([guid]::NewGuid().ToString() + '.ttc')
    curl.exe -fsSL -H 'Accept: application/octet-stream' https://api.github.com/repos/IdreesInc/Monocraft/releases/assets/325197680 -o $tempFont
    if($LASTEXITCODE -ne 0){ throw 'Could not download Monocraft.' }
    if((Get-FileHash -LiteralPath $tempFont).Hash -ne '0ea1aea12f03d552a469fc017f19ea927b53bf9d21e60a41c5c476c3faf3c7f9'){
        throw 'Monocraft: hash mismatch.'
    }
    if(!(Test-Path -LiteralPath $mono)){ Copy-Item -LiteralPath $tempFont -Destination $mono }
    New-ItemProperty -Path $fk -Name 'Monocraft (TrueType)' -Value $mono -Force | Out-Null
    [LainFont]::AddFontResource($mono) | Out-Null
    Remove-Item -LiteralPath $tempFont -Force -ErrorAction SilentlyContinue
}

# Copy runtime files. Existing config.json and themes.user.json are always preserved.
$files = @(
    'portrait.txt','portrait2.txt','view1.ans','view2.ans','banner.ps1','help.txt',
    'shell.ps1','startup.cmd','macros.txt','lain.txt','card.ps1','themes.json',
    'config.default.json','core.ps1','theme.ps1','customize.ps1','welcome-media.ps1','welcome-stats.ps1',
    'font-picker.ps1','tui.ps1','omp-settings.ps1','widgets.ps1','wezterm.lua','lain.lua',
    'better-terminal.ps1','install.ps1','components.ps1','background.ps1','WiredPixel.ttf',
    'OFL.txt','LICENSE'
)
foreach($file in $files){
    $source = Join-Path $PSScriptRoot $file
    $destination = Join-Path $Root $file
    if([IO.Path]::GetFullPath($source) -ine [IO.Path]::GetFullPath($destination)){
        Copy-Item -LiteralPath $source -Destination $destination -Force
    }
}
$configPath = Join-Path $Root 'config.json'
if(!(Test-Path -LiteralPath $configPath)){
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'config.default.json') -Destination $configPath
}
foreach($legacy in 'inicio.cmd','ayuda.txt','ficha.ps1'){
    $oldPath = Join-Path $Root $legacy
    if(Test-Path -LiteralPath $oldPath){ Remove-Item -LiteralPath $oldPath -Force }
}

. (Join-Path $PSScriptRoot 'core.ps1')

# Oh My Posh: pinned portable build (faster than MSIX activation on every prompt).
$ompExeDir = Join-Path $env:LOCALAPPDATA 'Programs\oh-my-posh\bin'
$ompExe = Join-Path $ompExeDir 'oh-my-posh.exe'
$ompVersion = 'v33.4.2'
$ompSha = '7b1b5ad40df59c2fe39eb87edb44b335f5d006634d521ad02d17886f585c4aa4'
if(!(Test-Path -LiteralPath $ompExe)){
    $tmpOmp = Join-Path $env:TEMP ([guid]::NewGuid().ToString() + '.exe')
    curl.exe -fsSL ('https://github.com/JanDeDobbeleer/oh-my-posh/releases/download/' + $ompVersion + '/posh-windows-amd64.exe') -o $tmpOmp
    if($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $tmpOmp) -and (Get-FileHash -LiteralPath $tmpOmp).Hash -ieq $ompSha.ToUpperInvariant()){
        New-Item -ItemType Directory -Path $ompExeDir -Force | Out-Null
        Move-Item -LiteralPath $tmpOmp -Destination $ompExe -Force
    } else {
        if(Test-Path -LiteralPath $tmpOmp){ Remove-Item -LiteralPath $tmpOmp -Force }
        if(!(Get-LainOhMyPoshExe)){
            $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
            if($winget){
                & $winget.Source install --id JanDeDobbeleer.OhMyPosh -e --accept-package-agreements --accept-source-agreements --silent 2>$null | Out-Null
            }
        }
    }
}
if(Test-Path -LiteralPath $ompExe){
    try {
        $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
        if(!$userPath -or ($userPath -split ';' -notcontains $ompExeDir)){
            $newPath = if($userPath){ $userPath.TrimEnd(';') + ';' + $ompExeDir } else { $ompExeDir }
            [Environment]::SetEnvironmentVariable('Path', $newPath, 'User')
        }
    } catch {}
}

# Optional ffmpeg for animated video backgrounds (videos are converted to a looping GIF).
if(!(Get-Command ffmpeg.exe -ErrorAction SilentlyContinue)){
    $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
    if($winget){
        try { & $winget.Source install --id Gyan.FFmpeg -e --accept-package-agreements --accept-source-agreements --silent 2>$null | Out-Null } catch {}
    }
}

$config = Get-LainConfig $Root
$theme = Find-LainTheme $Root $config.theme
if(!$theme){
    $themes = @(Get-LainThemes $Root)
    if($themes.Count -eq 0){ throw 'themes.json has no themes.' }
    $theme = $themes[0]
    $config.theme = [string]$theme.name
}
Save-LainConfig $Root $config
Update-LainPalette $Root $config $theme
Update-LainCard $Root

# Pre-generate the Clink/Oh My Posh session hook; startup.cmd refreshes it on each CMD launch.
$ompResolved = Get-LainOhMyPoshExe
$ompJson = Join-Path $Root 'omp.json'
if($ompResolved -and (Test-Path -LiteralPath $ompJson)){
    try {
        $ompLua = (& $ompResolved init cmd --config $ompJson 2>$null | Out-String).Trim()
        if($ompLua){ Write-LainTextFile (Join-Path $Root 'profile\omp_session.lua') ($ompLua + "`r`n") }
    } catch {}
}
