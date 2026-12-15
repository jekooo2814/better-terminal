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
if([Console]::IsOutputRedirected -or [Console]::WindowWidth -gt 54){
    [Console]::Write([IO.File]::ReadAllText("$dir\view$index.ans"))
}
