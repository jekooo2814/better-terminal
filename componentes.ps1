param($d,$zip)
$ErrorActionPreference='Stop'
if(!$zip){
 $zip=Join-Path $env:TEMP ([guid]::NewGuid().ToString()+'.zip')
 curl.exe -fsSL -H 'Accept: application/octet-stream' https://api.github.com/repos/chrisant996/clink/releases/assets/784221336 -o $zip
}
if((Get-FileHash $zip).Hash -ne '89cb2deccad968e5569eb039baca51a27add52d90e71a37d4f60de19265380d5'){throw 'Clink: hash incorrecto'}
Expand-Archive $zip "$d\clink" -Force
New-Item -ItemType Directory "$d\scripts","$d\profile" -Force|Out-Null
Copy-Item "$PSScriptRoot\lain.lua" "$d\scripts"
'cmd.get_errorlevel = True','clink.autoupdate = off'|Set-Content "$d\profile\clink_settings" -Encoding ASCII
$f="$env:LOCALAPPDATA\Microsoft\Windows\Fonts\WiredPixel.ttf"
$fk='HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
[IO.Directory]::CreateDirectory((Split-Path $f))|Out-Null
if(!(Test-Path $fk)){New-Item $fk|Out-Null}
if(!(Test-Path $f)){Copy-Item "$PSScriptRoot\WiredPixel.ttf" $f}
New-ItemProperty $fk 'Wired Pixel (TrueType)' -Value $f -Force|Out-Null
Add-Type 'using System.Runtime.InteropServices;public class LainFont{[DllImport("gdi32.dll",CharSet=CharSet.Unicode)]public static extern int AddFontResource(string path);}'
[LainFont]::AddFontResource($f)|Out-Null
$mono=Join-Path (Split-Path $f) 'Monocraft.ttc'
if(!(Get-Item $fk).GetValue('Monocraft (TrueType)')){
 $tempFont=Join-Path $env:TEMP ([guid]::NewGuid().ToString()+'.ttc')
 curl.exe -fsSL -H 'Accept: application/octet-stream' https://api.github.com/repos/IdreesInc/Monocraft/releases/assets/325197680 -o $tempFont
 if((Get-FileHash $tempFont).Hash -ne '0ea1aea12f03d552a469fc017f19ea927b53bf9d21e60a41c5c476c3faf3c7f9'){throw 'Monocraft: hash incorrecto'}
 if(!(Test-Path $mono)){Copy-Item $tempFont $mono}
 New-ItemProperty $fk 'Monocraft (TrueType)' -Value $mono|Out-Null
 [LainFont]::AddFontResource($mono)|Out-Null
}
Copy-Item "$PSScriptRoot\portrait*.txt","$PSScriptRoot\banner.ps1","$PSScriptRoot\ayuda.txt","$PSScriptRoot\shell.ps1","$PSScriptRoot\inicio.cmd" $d
Copy-Item "$PSScriptRoot\view*.ans","$PSScriptRoot\macros.txt" $d
Copy-Item "$PSScriptRoot\lain.txt","$PSScriptRoot\ficha.ps1" $d
& "$PSScriptRoot\ficha.ps1" $d

