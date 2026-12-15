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
 foreach($pair in (@{font=@{face='Monocraft';size=12};background='#10101C';foreground='#E1E3FA';cursorColor='#72F7DA';padding='14, 10, 14, 10';cursorShape='filledBox'}).GetEnumerator()){
 $p|Add-Member NoteProperty $pair.Key $pair.Value -Force
 }
 }
}
if(!$found){throw 'No se encontraron perfiles compatibles.'}
Add-Type -AssemblyName System.Drawing
if('Monocraft' -notin [Drawing.FontFamily]::Families.Name){
 $tmp=New-Item -ItemType Directory (Join-Path $env:TEMP ([guid]::NewGuid().ToString()))
 curl.exe -fsSL -H 'Accept: application/octet-stream' https://api.github.com/repos/IdreesInc/Monocraft/releases/assets/325197675 -o "$tmp\font.zip"
 if((Get-FileHash "$tmp\font.zip").Hash -ne '897faffbef8cc27fadd0d5aa51872ab5f908e22a89bb8fa5b191366025d503e0'){throw 'Descarga no verificada'}
 Expand-Archive "$tmp\font.zip" "$tmp\font"
 $f="$env:LOCALAPPDATA\Microsoft\Windows\Fonts\Monocraft.ttf"
 $fk='HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
 [IO.Directory]::CreateDirectory((Split-Path $f))|Out-Null
 if(!(Test-Path $fk)){New-Item $fk|Out-Null}
 if((Test-Path $f) -or (Get-Item $fk).GetValue('Monocraft (TrueType)')){throw 'Comprueba la fuente Monocraft existente.'}
 Copy-Item "$tmp\font\Monocraft-ttf\Monocraft.ttf" $f
 New-ItemProperty $fk 'Monocraft (TrueType)' -Value $f|Out-Null
 Add-Type 'using System.Runtime.InteropServices;public class LainFont{[DllImport("gdi32.dll",CharSet=CharSet.Unicode)]public static extern int AddFontResource(string path);}'
 [LainFont]::AddFontResource($f)|Out-Null
}
New-Item -ItemType Directory "$d\backup"|Out-Null
Copy-Item $wt "$d\backup\settings.json"
Copy-Item "$PSScriptRoot\lain.txt","$PSScriptRoot\ayuda.txt","$PSScriptRoot\shell.ps1","$PSScriptRoot\inicio.cmd" $d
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
[IO.File]::WriteAllText($wt,($j|ConvertTo-Json -Depth 50))
Write-Host 'Listo. Cierra y abre Windows Terminal.'

