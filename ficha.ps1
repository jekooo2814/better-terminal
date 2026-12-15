param($d="$env:LOCALAPPDATA\LainTerminal")
$ErrorActionPreference='Stop'
$os=Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$cpu=(Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0').ProcessorNameString -replace '\(R\)|\(TM\)| CPU.*',''
Add-Type -AssemblyName Microsoft.VisualBasic
$ram='{0:N1} GiB' -f ((New-Object Microsoft.VisualBasic.Devices.ComputerInfo).TotalPhysicalMemory/1GB)
$ver=if([int]$os.CurrentBuild -ge 22000){'11'}else{'10'}
$git=(git --version) -replace 'git version |\.windows.*',''
$art=[IO.File]::ReadAllLines("$PSScriptRoot\lain.txt")
$e=[char]27
$mint="$e[38;2;122;221;206m"
$white="$e[38;2;224;229;231m"
$dim="$e[38;2;134;151;160m"
$reset="$e[0m"
foreach($shell in 'CMD','PowerShell'){
 $info=@{}
 $name="$env:USERNAME@$env:COMPUTERNAME"
 $info[1]="$e[38;2;232;206;255m"+$name
 $info[2]=$dim+('-'*$name.Length)
 $i=4
 foreach($item in ([ordered]@{Sistema="Windows $ver $($os.DisplayVersion)";Build=$os.CurrentBuild;Shell=$shell;Git=$git;Fuente='Monocraft';CPU=$cpu;Hilos=[Environment]::ProcessorCount;RAM=$ram}).GetEnumerator()){
 $info[$i++]=$mint+$item.Key.PadRight(9)+$white+$item.Value
 }
 foreach($j in 0,1){
 $bar=''
 foreach($hex in '49525E','DD697C','80CCA0','F2CE7C','77ACDE','C995D4','72CBC4','D2DBDC'){
 $rgb=0,2,4|ForEach-Object {[Math]::Min(255,([Convert]::ToInt32($hex.Substring($_,2),16)+24*$j))}
 $bar+="$e[48;2;"+($rgb -join ';')+'m   '
 }
 $info[14+$j]=$bar+$reset
 }
 $list=for($k=0;$k -lt $art.Length;$k++){
 '  '+"$e[38;2;19;13;27m"+$art[$k]+$reset+'     '+$info[$k]+$reset
 }
 [IO.File]::WriteAllLines("$d\$shell.ans",[string[]]$list)
}

