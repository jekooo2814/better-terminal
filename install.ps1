$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'core.ps1')

$d = Join-Path $env:LOCALAPPDATA 'LainTerminal'
$k = 'HKCU:\Software\Microsoft\Command Processor'
$wt = Get-LainTerminalSettingsPath
if(!$wt){ throw 'Open Windows Terminal once before installing.' }

$isUpdate = Test-Path -LiteralPath (Join-Path $d 'shell.ps1')
if((Test-Path -LiteralPath $d) -and !$isUpdate){
    throw 'The LainTerminal folder already exists with files from another program. Move it away before installing.'
}

$auto = ''
try {
    $autoProp = Get-ItemProperty -Path $k -ErrorAction SilentlyContinue
    if($autoProp -and $autoProp.AutoRun){ $auto = [string]$autoProp.AutoRun }
} catch {}
$oldAuto = '"' + $d + '\inicio.cmd"'
$newAuto = '"' + $d + '\startup.cmd"'
if($auto -and $auto -ne $oldAuto -and $auto -ne $newAuto){
    throw 'Command Prompt already has its own AutoRun value. It was left unchanged.'
}

New-Item -ItemType Directory -Path (Join-Path $d 'backup') -Force | Out-Null
$backupSettings = Join-Path $d 'backup\settings.json'
if(!(Test-Path -LiteralPath $backupSettings)){
    Copy-Item -LiteralPath $wt -Destination $backupSettings
}

& (Join-Path $PSScriptRoot 'components.ps1') $d

$docs = [Environment]::GetFolderPath('MyDocuments')
foreach($dir in 'WindowsPowerShell','PowerShell'){
    $path = Join-Path $docs "$dir\Microsoft.PowerShell_profile.ps1"
    [IO.Directory]::CreateDirectory((Split-Path -Parent $path)) | Out-Null
    $enc = New-Object System.Text.UTF8Encoding($false)
    $content = ''
    if(Test-Path -LiteralPath $path){
        $reader = New-Object System.IO.StreamReader($path, $true)
        $content = $reader.ReadToEnd()
        $enc = $reader.CurrentEncoding
        $reader.Close()
    }
    if($content -notmatch 'LainTerminal[\\/]shell\.ps1'){
        $backupPath = Join-Path $d "backup\$dir.ps1"
        if((Test-Path -LiteralPath $path) -and !(Test-Path -LiteralPath $backupPath)){
            Copy-Item -LiteralPath $path -Destination $backupPath
        }
        $nl = [Environment]::NewLine
        $line = 'if ($Host.Name -eq "ConsoleHost") { . "$env:LOCALAPPDATA\LainTerminal\shell.ps1" }'
        [IO.File]::WriteAllText($path, ($content + $nl + $line + $nl), $enc)
    }
}

if(!(Test-Path $k)){ New-Item -Path $k -Force | Out-Null }
New-ItemProperty -Path $k -Name AutoRun -Value $newAuto -Force | Out-Null

# WezTerm compatibility config.
$wezDir = Join-Path $env:USERPROFILE '.config\wezterm'
$wezConfig = Join-Path $wezDir 'wezterm.lua'
$wezMarker = 'Better Terminal (Lain Terminal) theme for WezTerm'
$wezInstalled = $false
if(Test-Path -LiteralPath $wezConfig){
    $existingWez = [IO.File]::ReadAllText($wezConfig)
    if($existingWez -match 'Better Terminal \(Lain Terminal\) theme for WezTerm'){
        Copy-Item -LiteralPath (Join-Path $d 'wezterm.lua') -Destination $wezConfig -Force
        $wezInstalled = $true
    } else {
        $backupWez = Join-Path $d 'backup\wezterm.lua'
        if(!(Test-Path -LiteralPath $backupWez)){ Copy-Item -LiteralPath $wezConfig -Destination $backupWez }
        Write-Warning ('Existing WezTerm config found. A backup was saved to ' + $backupWez + '. Use wezterm --config-file "' + (Join-Path $d 'wezterm.lua') + '" to try Better Terminal.')
    }
} else {
    New-Item -ItemType Directory -Path $wezDir -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $d 'wezterm.lua') -Destination $wezConfig -Force
    $wezInstalled = $true
}

$settingsDir = Split-Path -Parent $wt
$target = Join-Path $settingsDir 'Minecraft-Cherry-Grove.png'
$wall = Join-Path $settingsDir 'Minecraft-Cherry-Grove-Blur.png'
$wallOk = $false
if(Test-Path -LiteralPath $wall){
    $wallOk = $true
} else {
    $targetOk = Test-Path -LiteralPath $target
    if(!$targetOk){
        $tmp = Join-Path $env:TEMP ([guid]::NewGuid().ToString() + '.png')
        curl.exe -fsSL --max-time 25 'https://plaicraft.ai/bg_cherry_grove_frame.png' -o $tmp
        if($LASTEXITCODE -eq 0 -and (Get-FileHash -LiteralPath $tmp).Hash -eq '508CC94A9B76FBE658A50C807D5311BE84C170227FADF86862E826F7A4255926'){
            Copy-Item -LiteralPath $tmp -Destination $target -Force
            $targetOk = $true
        }
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    }
    if($targetOk){
        & (Join-Path $PSScriptRoot 'background.ps1') $target $wall
        if(Test-Path -LiteralPath $wall){ $wallOk = $true }
    }
}
if(!$wallOk){
    Write-Warning 'Wallpaper is unavailable or its checksum did not match. The dark background will be used.'
}

$config = Get-LainConfig $d
$theme = Find-LainTheme $d $config.theme
if(!$theme){
    $themes = @(Get-LainThemes $d)
    if($themes.Count -eq 0){ throw 'themes.json has no themes.' }
    $theme = $themes[0]
    $config.theme = [string]$theme.name
}
Invoke-LainApply $d $config $theme -SaveConfig
Update-LainCard $d

if($isUpdate){
    Write-Host 'Updated. Close and reopen Windows Terminal.'
} else {
    Write-Host 'Done. Close and reopen Windows Terminal.'
}
Write-Host 'Type "ttheme" to pick a theme or "tcustomice" to personalize everything.'
Write-Host 'Ctrl+Alt+F toggles focus mode (frame and tabs).'
if($wezInstalled){ Write-Host 'WezTerm compatibility config installed.' }
if(Test-Path -LiteralPath (Join-Path $d 'omp.json')){ Write-Host 'Oh My Posh prompt configured.' }
