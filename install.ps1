$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'core.ps1')

$d = Join-Path $env:LOCALAPPDATA 'BetterTerminal'
$legacyD = Join-Path $env:LOCALAPPDATA 'LainTerminal'
$k = 'HKCU:\Software\Microsoft\Command Processor'
$wt = Get-BetterTerminalSettingsPath
if(!$wt){ throw 'Open Windows Terminal once before installing.' }

# Migrate older LainTerminal installs to BetterTerminal without losing config or backups.
$migratedFromLegacy = $false
if((Test-Path -LiteralPath $legacyD) -and !(Test-Path -LiteralPath (Join-Path $d 'shell.ps1'))){
    New-Item -ItemType Directory -Path $d -Force | Out-Null
    $robo = Get-Command robocopy.exe -ErrorAction SilentlyContinue
    if($robo){
        & $robo.Source $legacyD $d /E /COPY:DAT /R:0 /W:0 /NFL /NDL /NJH /NJS /NP | Out-Null
    } else {
        Copy-Item -Path (Join-Path $legacyD '*') -Destination $d -Recurse -Force -ErrorAction SilentlyContinue
    }
    $migratedFromLegacy = $true
}
if(Test-Path -LiteralPath $legacyD){
    try {
        Remove-Item -LiteralPath $legacyD -Recurse -Force -ErrorAction Stop
        $runOnceKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce'
        if(Test-Path $runOnceKey){ Remove-ItemProperty -Path $runOnceKey -Name 'BetterTerminalCleanup' -ErrorAction SilentlyContinue }
        if($migratedFromLegacy){ Write-Host 'Migrated LainTerminal folder to BetterTerminal.' }
    } catch {
        $runOnceKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce'
        if(!(Test-Path $runOnceKey)){ New-Item -Path $runOnceKey -Force | Out-Null }
        $cleanup = 'powershell.exe -NoProfile -WindowStyle Hidden -Command "Remove-Item -LiteralPath ''' + $legacyD + ''' -Recurse -Force -ErrorAction SilentlyContinue"'
        New-ItemProperty -Path $runOnceKey -Name 'BetterTerminalCleanup' -Value $cleanup -PropertyType String -Force | Out-Null
        if($migratedFromLegacy){ Write-Host 'Migrated LainTerminal to BetterTerminal. Locked files in the old folder will be removed at next sign-in.' }
    }
}

$isUpdate = (Test-Path -LiteralPath (Join-Path $d 'shell.ps1')) -or $migratedFromLegacy
if((Test-Path -LiteralPath $d) -and !$isUpdate){
    throw 'The BetterTerminal folder already exists with files from another program. Move it away before installing.'
}
$configFile = Join-Path $d 'config.json'
if(Test-Path -LiteralPath $configFile){
    $cfgText = [IO.File]::ReadAllText($configFile)
    if($cfgText -match 'LainTerminal'){
        [IO.File]::WriteAllText($configFile, $cfgText.Replace('LainTerminal', 'BetterTerminal'), (New-Object System.Text.UTF8Encoding($false)))
    }
}

$auto = ''
try {
    $autoProp = Get-ItemProperty -Path $k -ErrorAction SilentlyContinue
    if($autoProp -and $autoProp.AutoRun){ $auto = [string]$autoProp.AutoRun }
} catch {}
$oldAuto = '"' + $d + '\inicio.cmd"'
$legacyAutoStartup = '"' + $legacyD + '\startup.cmd"'
$legacyAutoLegacy = '"' + $legacyD + '\inicio.cmd"'
$newAuto = '"' + $d + '\startup.cmd"'
if($auto -and $auto -ne $oldAuto -and $auto -ne $newAuto -and $auto -ne $legacyAutoStartup -and $auto -ne $legacyAutoLegacy){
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
    $nl = [Environment]::NewLine
    $line = 'if ($Host.Name -eq "ConsoleHost") { . "$env:LOCALAPPDATA\BetterTerminal\shell.ps1" }'
    $changed = $false
    if($content -match 'LainTerminal[\\/]shell\.ps1'){
        $content = $content -replace 'LainTerminal([\\/]shell\.ps1)', 'BetterTerminal$1'
        $changed = $true
    }
    if($content -notmatch 'BetterTerminal[\\/]shell\.ps1'){
        if($content.Length -gt 0 -and !$content.EndsWith("`n")){ $content = $content + $nl }
        $content = $content + $line + $nl
        $changed = $true
    }
    if($changed){
        $backupPath = Join-Path $d "backup\$dir.ps1"
        if((Test-Path -LiteralPath $path) -and !(Test-Path -LiteralPath $backupPath)){
            Copy-Item -LiteralPath $path -Destination $backupPath
        }
        [IO.File]::WriteAllText($path, $content, $enc)
    }
}

if(!(Test-Path $k)){ New-Item -Path $k -Force | Out-Null }
New-ItemProperty -Path $k -Name AutoRun -Value $newAuto -Force | Out-Null

# WezTerm compatibility config.
$wezDir = Join-Path $env:USERPROFILE '.config\wezterm'
$wezConfig = Join-Path $wezDir 'wezterm.lua'
$wezInstalled = $false
if(Test-Path -LiteralPath $wezConfig){
    $existingWez = [IO.File]::ReadAllText($wezConfig)
    if($existingWez -match 'Better Terminal( \(Lain Terminal\))? theme for WezTerm'){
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
