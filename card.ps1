param([string]$Root = '')
$ErrorActionPreference = 'Stop'
if(!$Root){ $Root = Join-Path $env:LOCALAPPDATA 'BetterTerminal' }

$palettePath = Join-Path $Root 'palette.ps1'
if(!(Test-Path -LiteralPath $palettePath)){
    throw 'palette.ps1 was not found. Run install.ps1 or ttheme first.'
}
. $palettePath
. (Join-Path $PSScriptRoot 'core.ps1')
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

$autoFields = @(
    @('System', "Windows $ver $($os.DisplayVersion)"),
    @('Build', [string]$os.CurrentBuild),
    @('Shell', '{shell}'),
    @('Git', $gitVer),
    @('Font', $fontLabel),
    @('CPU', $cpu),
    @('Threads', [string][Environment]::ProcessorCount),
    @('RAM', $ram)
)

# stats.txt is user-editable: one "Label=Value" line per stat, max 8 lines.
$statsFile = Join-Path $Root 'stats.txt'
if(!(Test-Path -LiteralPath $statsFile)){
    $defaultLines = @(
        '# Better Terminal welcome stats - edit freely',
        '# Format: Label=Value   ({shell} becomes CMD or PowerShell)',
        '# Up to 8 lines are shown in the card; any number in the standalone block.'
    )
    foreach($pair in $autoFields){ $defaultLines += ([string]$pair[0] + '=' + [string]$pair[1]) }
    [IO.File]::WriteAllLines($statsFile, [string[]]$defaultLines, $utf8)
}
$statPairs = @()
foreach($line in [IO.File]::ReadAllLines($statsFile, [Text.Encoding]::UTF8)){
    $trim = $line.Trim()
    if(!$trim -or $trim.StartsWith('#')){ continue }
    $idx = $trim.IndexOf('=')
    if($idx -ge 0){
        $statPairs += ,@($trim.Substring(0, $idx).Trim(), $trim.Substring($idx + 1).Trim())
    } else {
        $statPairs += ,@('', $trim)
    }
}
if($statPairs.Count -eq 0){ $statPairs = $autoFields }

# Standalone stats block used when the Lain card is hidden.
$statsLines = @()
foreach($pair in $statPairs){
    $label = ([string]$pair[0]).PadRight(9)
    $value = Resolve-LainStatValue $Root (([string]$pair[1]).Replace('{shell}', 'PowerShell / CMD'))
    $statsLines += (fg $p.CardLabel) + ('  ' + $label) + (fg $p.CardText) + $value + $reset
}
[IO.File]::WriteAllLines((Join-Path $Root 'stats.ans'), [string[]]$statsLines, $utf8)

foreach($shell in 'CMD','PowerShell'){
    $info = @{}
    $name = "$env:USERNAME@$env:COMPUTERNAME"
    $info[1] = (fg $p.CardName) + $name
    $info[2] = (fg $p.CardDim) + ('-' * $name.Length)
    $i = 4
    if($welcomeShowStats){
        foreach($pair in $statPairs){
            if($i -ge 12){ break }
            $label = ([string]$pair[0]).PadRight(9)
            $value = Resolve-LainStatValue $Root (([string]$pair[1]).Replace('{shell}', $shell))
            $info[$i++] = (fg $p.CardLabel) + $label + (fg $p.CardText) + $value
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
