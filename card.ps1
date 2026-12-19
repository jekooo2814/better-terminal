param([string]$Root = '')
$ErrorActionPreference = 'Stop'
if(!$Root){ $Root = Join-Path $env:LOCALAPPDATA 'BetterTerminal' }

$palettePath = Join-Path $Root 'palette.ps1'
if(!(Test-Path -LiteralPath $palettePath)){
    throw 'palette.ps1 was not found. Run install.ps1 or ttheme first.'
}
. $palettePath
$p = $LainPalette
$e = [char]27
$reset = $e + '[0m'

function fg([string]$rgb){ return $e + '[38;2;' + $rgb + 'm' }

$welcomeShowStats = $true
if($LainOptions.ContainsKey('WelcomeShowStats')){
    $welcomeShowStats = [bool]$LainOptions.WelcomeShowStats
}

$os = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$cpu = ((Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0').ProcessorNameString -replace '\(R\)|\(TM\)| CPU.*','').Trim()
Add-Type -AssemblyName Microsoft.VisualBasic
$ram = '{0:N1} GiB' -f ((New-Object Microsoft.VisualBasic.Devices.ComputerInfo).TotalPhysicalMemory / 1GB)
$ver = if([int]$os.CurrentBuild -ge 22000){ '11' } else { '10' }
$gitVer = 'not found'
try {
    $gitVer = (git --version) -replace 'git version |\.windows.*',''
} catch {}
$fontLabel = [string]$LainOptions.FontFamily
if(!$fontLabel){ $fontLabel = 'Monocraft' }
$art = [IO.File]::ReadAllLines((Join-Path $Root 'lain.txt'), [Text.Encoding]::UTF8)
$utf8 = New-Object System.Text.UTF8Encoding($false)

# Standalone stats block used when the Lain card is hidden.
$statFields = [ordered]@{
    System  = "Windows $ver $($os.DisplayVersion)"
    Build   = $os.CurrentBuild
    Git     = $gitVer
    Font    = $fontLabel
    CPU     = $cpu
    Threads = [Environment]::ProcessorCount
    RAM     = $ram
}
$statsLines = @()
foreach($item in $statFields.GetEnumerator()){
    $statsLines += (fg $p.CardLabel) + ('  ' + $item.Key.PadRight(9)) + (fg $p.CardText) + $item.Value + $reset
}
[IO.File]::WriteAllLines((Join-Path $Root 'stats.ans'), [string[]]$statsLines, $utf8)

foreach($shell in 'CMD','PowerShell'){
    $info = @{}
    $name = "$env:USERNAME@$env:COMPUTERNAME"
    $info[1] = (fg $p.CardName) + $name
    $info[2] = (fg $p.CardDim) + ('-' * $name.Length)
    $i = 4
    if($welcomeShowStats){
        $fields = [ordered]@{
            System  = "Windows $ver $($os.DisplayVersion)"
            Build   = $os.CurrentBuild
            Shell   = $shell
            Git     = $gitVer
            Font    = $fontLabel
            CPU     = $cpu
            Threads = [Environment]::ProcessorCount
            RAM     = $ram
        }
        foreach($item in $fields.GetEnumerator()){
            $info[$i++] = (fg $p.CardLabel) + $item.Key.PadRight(9) + (fg $p.CardText) + $item.Value
        }
    }
    foreach($row in 0,1){
        $bar = ''
        foreach($swatch in $p.CardSwatches){
            $parts = ([string]$swatch).Split(';')
            $rgb = 0,1,2 | ForEach-Object { [Math]::Min(255, [int]$parts[$_] + 24 * $row) }
            $bar += $e + '[48;2;' + ($rgb -join ';') + 'm   '
        }
        $info[14 + $row] = $bar + $reset
    }
    $list = for($k = 0; $k -lt $art.Length; $k++){
        '  ' + (fg $p.CardArt) + $art[$k] + $reset + '     ' + $info[$k] + $reset
    }
    [IO.File]::WriteAllLines((Join-Path $Root ($shell + '.ans')), [string[]]$list, $utf8)
}
