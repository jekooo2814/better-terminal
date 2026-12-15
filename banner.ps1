$dir=$PSScriptRoot
$lock=[Threading.Mutex]::new($false,('Local\LainPortrait'+[Security.Principal.WindowsIdentity]::GetCurrent().User.Value))
try {
 try { $held=$lock.WaitOne(3000) } catch [Threading.AbandonedMutexException] { $held=$true }
 $state="$dir\turn.txt"
 $index=1
 if($held){
  if([IO.File]::Exists($state) -and [IO.File]::ReadAllText($state) -eq '1'){ $index=2 }
  [IO.File]::WriteAllText($state,[string]$index)
 }
} finally {
 if($held){$lock.ReleaseMutex()}
 $lock.Dispose()
}
$file=if($index -eq 1){'portrait.txt'}else{'portrait2.txt'}
$e=[char]27
$lines=[IO.File]::ReadAllLines("$dir\$file")
$rows=@{}
try {
 Add-Type -Path "$dir\stats.dll"
 $a=[WiredStats]::Sample()
 Add-Type -AssemblyName Microsoft.VisualBasic
 $m=New-Object Microsoft.VisualBasic.Devices.ComputerInfo
 $total=$m.TotalPhysicalMemory
 $used=$total-$m.AvailablePhysicalMemory
 $disk=[IO.DriveInfo]::new($env:SystemDrive)
 $up=[TimeSpan]::FromMilliseconds([WiredStats]::GetTickCount64())
 $rows[10]='RAM'
 $rows[11]='{0:N1} / {1:N1} GiB   {2:P0}' -f ($used/1GB),($total/1GB),($used/$total)
 $rows[16]="DISCO  $env:SystemDrive"
 $rows[17]='{0:N1} GiB libres' -f ($disk.AvailableFreeSpace/1GB)
 $rows[19]='ENCENDIDO'
 $rows[20]='{0} d  {1} h  {2} min' -f $up.Days,$up.Hours,$up.Minutes
 Start-Sleep -Milliseconds 100
 $b=[WiredStats]::Sample()
 $rows[13]='CPU'
 $rows[14]='{0:P0}   {1} hilos' -f (1-($b[0]-$a[0])/[math]::Max([long]1,($b[1]-$a[1]))),[Environment]::ProcessorCount
} catch {}
$wide=(!$([Console]::IsOutputRedirected) -and [Console]::WindowWidth -ge 98)
function Format-WiredRow($n){
 if($rows.ContainsKey($n)){
  if($n%3 -eq 1){return "$e[38;2;255;141;171m"+$rows[$n]+"$e[0m"}
  return "$e[38;2;154;233;255m"+$rows[$n]+"$e[0m"
 }
}
$sb=[Text.StringBuilder]::new()
for($i=0;$i -lt $lines.Count;$i++){
 $rgb=if($index -eq 1){"$(148+3*$i);$(146+$i);255"}else{"$(115+3*$i);$(235-2*$i);248"}
 $side=if($wide){"    $(Format-WiredRow $i)"}else{""}
 [void]$sb.AppendLine("$e[38;2;"+$rgb+'m'+$lines[$i]+"$e[0m"+$side)
}
if(!$wide){foreach($n in 10,16){[void]$sb.AppendLine("$(Format-WiredRow $n)  $(Format-WiredRow ($n+1))    $(Format-WiredRow ($n+3))  $(Format-WiredRow ($n+4))")}}
[Console]::Write($sb.ToString())


