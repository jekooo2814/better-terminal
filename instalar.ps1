$ErrorActionPreference='Stop'
$d="$env:LOCALAPPDATA\LainTerminal"
$k='HKCU:\Software\Microsoft\Command Processor'
$wt="$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json"
if(!(Test-Path $wt)){ $wt="$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json" }
if(!(Test-Path $wt)){throw 'Abre Windows Terminal una vez antes de instalar.'}
if(Test-Path $d){throw 'LainTerminal ya existe. Guarda tus cambios y desinstala antes de reinstalar.'}
if((Get-ItemProperty $k -ErrorAction SilentlyContinue).AutoRun){throw 'CMD tiene un AutoRun propio. Se conserva sin cambios.'}
$j=[IO.File]::ReadAllText($wt)|ConvertFrom-Json
$found=0
foreach($p in $j.profiles.list){
 if($p.commandline -match '(powershell|cmd|pwsh)\.exe$' -or $p.source -eq 'Windows.Terminal.PowershellCore' -or $p.guid -in '{61c54bbd-c2c6-5271-96e7-009a87ff44bf}','{0caa0dad-35be-5f56-a8ff-afceeeaa6101}'){
 $found++
 if($p.commandline -match 'cmd\.exe$'){ $p.commandline+=' /k' }
 elseif($p.commandline -match '(powershell|pwsh)\.exe$'){ $p.commandline+=' -NoLogo' }
 elseif(!$p.commandline -and $p.guid -eq '{0caa0dad-35be-5f56-a8ff-afceeeaa6101}'){ $p|Add-Member NoteProperty commandline 'cmd.exe /k' -Force }
 elseif(!$p.commandline -and $p.guid -eq '{61c54bbd-c2c6-5271-96e7-009a87ff44bf}'){ $p|Add-Member NoteProperty commandline 'powershell.exe -NoLogo' -Force }
 foreach($pair in (@{font=@{face='Monocraft, Wired Pixel';size=12};background='#100E1D';opacity=80;foreground='#E1E3FA';cursorColor='#72F7DA';padding='14, 10, 14, 10';cursorShape='filledBox'}).GetEnumerator()){
 $p|Add-Member NoteProperty $pair.Key $pair.Value -Force
 }
 }
}
if(!$found){throw 'No se encontraron perfiles compatibles.'}
$j|Add-Member NoteProperty initialRows 38 -Force
$j|Add-Member NoteProperty initialCols 105 -Force
New-Item -ItemType Directory "$d\backup"|Out-Null
Copy-Item $wt "$d\backup\settings.json"
& "$PSScriptRoot\componentes.ps1" $d
$docs=[Environment]::GetFolderPath('MyDocuments')
foreach($dir in 'WindowsPowerShell','PowerShell'){
 $path="$docs\$dir\Microsoft.PowerShell_profile.ps1"
 [IO.Directory]::CreateDirectory((Split-Path $path))|Out-Null
 if(Test-Path $path){Copy-Item $path "$d\backup\$dir.ps1"}
 $enc=[Text.Encoding]::UTF8
 if(Test-Path $path){
 $reader=[IO.StreamReader]::new($path)
 $null=$reader.Peek()
 $enc=$reader.CurrentEncoding
 $reader.Dispose()
 }
 [IO.File]::AppendAllText($path,([Environment]::NewLine + 'if ($Host.Name -eq "ConsoleHost") { . "$env:LOCALAPPDATA\LainTerminal\shell.ps1" }' + [Environment]::NewLine),$enc)
}
if(!(Test-Path $k)){New-Item $k|Out-Null}
New-ItemProperty $k AutoRun -Value ('"'+$d+'\inicio.cmd"') -Force|Out-Null
$wall=Join-Path $d 'sakura.jpg'
curl.exe -fsSL --max-time 25 'https://wallpapers.com/images/hd/spring-anime-cherry-blossom-scene-uoll6gp3uasx3mqv.jpg' -o $wall
if($LASTEXITCODE -eq 0 -and (Get-FileHash $wall).Hash -eq '52A0518B4BE22B7D4566996AEA328583D56F479DA5C3C40BF125C4E65C1C9095'){
 foreach($p in $j.profiles.list){
  if($p.font.face -eq 'Monocraft, Wired Pixel'){
   $p|Add-Member NoteProperty backgroundImage $wall -Force
   $p|Add-Member NoteProperty backgroundImageOpacity 0.30 -Force
   $p|Add-Member NoteProperty backgroundImageStretchMode 'uniformToFill' -Force
  }
 }
}else{Write-Warning 'Fondo no disponible o modificado. Se conserva el fondo oscuro.'}
[IO.File]::WriteAllText($wt,($j|ConvertTo-Json -Depth 50))
Write-Host 'Listo. Cierra y abre Windows Terminal.'




