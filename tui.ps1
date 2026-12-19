# Shared lightweight TUI helpers for Better Terminal menus.
if(!(Get-Variable -Name BtTuiDepth -Scope Global -ErrorAction SilentlyContinue)){
    $global:BtTuiDepth = 0
    $global:BtTuiSavedCursor = $true
}

function Get-BtTuiSize {
    $w = 100; $h = 30
    try { if([Console]::WindowWidth -gt 0){ $w = [Console]::WindowWidth } } catch {}
    try { if([Console]::WindowHeight -gt 0){ $h = [Console]::WindowHeight } } catch {}
    if($w -lt 40){ $w = 40 }
    if($h -lt 12){ $h = 12 }
    return @([int]$w, [int]$h)
}

function Start-BtTui {
    if($global:BtTuiDepth -eq 0){
        try {
            $global:BtTuiSavedCursor = [Console]::CursorVisible
            [Console]::CursorVisible = $false
        } catch {}
        $e = [char]27
        [Console]::Out.Write($e + '[?1049h' + $e + '[?25l' + $e + '[2J' + $e + '[H')
        [Console]::Out.Flush()
    }
    $global:BtTuiDepth = [int]$global:BtTuiDepth + 1
}

function Stop-BtTui {
    if($global:BtTuiDepth -gt 0){ $global:BtTuiDepth = [int]$global:BtTuiDepth - 1 }
    if($global:BtTuiDepth -eq 0){
        $e = [char]27
        try {
            [Console]::Out.Write($e + '[0m' + $e + '[?25h' + $e + '[?1049l')
            [Console]::Out.Flush()
            [Console]::CursorVisible = [bool]$global:BtTuiSavedCursor
        } catch {}
        return $true
    }
    return $false
}

function Get-BtAnsiVisibleLength {
    param([string]$Line)
    if(!$Line){ return 0 }
    $esc = [char]27
    $count = 0; $i = 0
    while($i -lt $Line.Length){
        if($Line[$i] -eq $esc){
            $j = $i + 1
            if($j -lt $Line.Length -and $Line[$j] -eq '['){
                $j++
                while($j -lt $Line.Length -and !([char]::IsLetter($Line[$j]))){ $j++ }
                if($j -lt $Line.Length){ $j++ }
                $i = $j
                continue
            }
        }
        $count++; $i++
    }
    return $count
}

function Limit-BtAnsiLine {
    param([string]$Line, [int]$MaxCols)
    if($MaxCols -lt 1 -or !$Line){ return '' }
    $Line = $Line.Replace("`r", '').Replace("`n", ' ').Replace("`t", '    ')
    if($Line.Length -le $MaxCols){ return $Line }
    $esc = [char]27
    $sb = New-Object System.Text.StringBuilder
    $count = 0; $i = 0
    while($i -lt $Line.Length -and $count -lt $MaxCols){
        $ch = $Line[$i]
        if($ch -eq $esc){
            $j = $i + 1
            if($j -lt $Line.Length -and $Line[$j] -eq '['){
                $j++
                while($j -lt $Line.Length -and !([char]::IsLetter($Line[$j]))){ $j++ }
                if($j -lt $Line.Length){ $j++ }
                [void]$sb.Append($Line.Substring($i, $j - $i))
                $i = $j
                continue
            }
        }
        [void]$sb.Append($ch)
        $count++; $i++
    }
    [void]$sb.Append($esc).Append('[0m')
    return $sb.ToString()
}

function Show-BtTuiFrame {
    param([string[]]$Lines)
    $size = Get-BtTuiSize
    $w = $size[0]; $h = $size[1]
    $e = [char]27
    $sb = New-Object System.Text.StringBuilder
    for($r = 0; $r -lt $h; $r++){
        $line = ''
        if($Lines -and $r -lt $Lines.Count -and $Lines[$r]){ $line = Limit-BtAnsiLine $Lines[$r] ($w - 1) }
        [void]$sb.Append($e).Append('[').Append($r + 1).Append(';1H').Append($line).Append($e).Append('[K')
    }
    [void]$sb.Append($e).Append('[0m')
    [Console]::Out.Write($sb.ToString())
    [Console]::Out.Flush()
}

function Format-BtBoxRow {
    param([string]$Content, [int]$Inner, [string]$BorderColor, [string]$SideChar = '│')
    $e = [char]27
    $clipped = Limit-BtAnsiLine $Content $Inner
    $len = Get-BtAnsiVisibleLength $clipped
    $pad = ''
    if($len -lt $Inner){ $pad = ' ' * ($Inner - $len) }
    return $BorderColor + $SideChar + $e + '[0m ' + $clipped + $pad + ' ' + $BorderColor + $SideChar + $e + '[0m'
}

function Show-BtTuiBox {
    param(
        [string]$Title,
        [string]$Subtitle = '',
        [string[]]$Content = @(),
        [string]$Help = '',
        [string]$Message = '',
        [string]$Accent = '207;170;255',
        [string]$Fg = '225;227;250',
        [string]$ScrollInfo = ''
    )
    $size = Get-BtTuiSize
    $w = $size[0] - 1
    $h = $size[1]
    if($w -lt 38){ $w = 38 }
    $inner = $w - 4
    $contentHeight = [Math]::Max(5, $h - 8)
    $e = [char]27
    $acc = $e + '[38;2;' + $Accent + 'm'
    $fgSeq = $e + '[38;2;' + $Fg + 'm'
    $dim = $e + '[2m'
    $reset = $e + '[0m'

    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add($acc + '╭' + ('─' * ($w - 2)) + '╮' + $reset)
    $titleLine = $e + '[1;38;2;' + $Accent + 'm' + [string]$Title + $reset
    $lines.Add((Format-BtBoxRow $titleLine $inner $acc))
    $lines.Add((Format-BtBoxRow ([string]$Subtitle) $inner $acc))
    $lines.Add($acc + '├' + ('─' * ($w - 2)) + '┤' + $reset)

    for($i = 0; $i -lt $contentHeight; $i++){
        $cl = ''
        if($i -lt $Content.Count -and $Content[$i]){ $cl = [string]$Content[$i] }
        $lines.Add((Format-BtBoxRow $cl $inner $acc))
    }

    $lines.Add($acc + '├' + ('─' * ($w - 2)) + '┤' + $reset)
    $helpLine = $dim + [string]$Help + $reset
    if($ScrollInfo){ $helpLine += '  ' + $dim + [string]$ScrollInfo + $reset }
    $lines.Add((Format-BtBoxRow $helpLine $inner $acc))
    $msgLine = $acc + [string]$Message + $reset
    $lines.Add((Format-BtBoxRow $msgLine $inner $acc))
    $lines.Add($acc + '╰' + ('─' * ($w - 2)) + '╯' + $reset)

    Show-BtTuiFrame -Lines $lines.ToArray()
}

function Read-BtInputLine {
    param([string]$Title = 'Input', [string]$Hint = '', [string]$Help = 'Type a value and press Enter', [string]$Accent = '207;170;255', [string]$Fg = '225;227;250')
    $size = Get-BtTuiSize
    $content = @('', ('  ' + $Hint))
    Show-BtTuiBox -Title $Title -Subtitle '' -Content $content -Help $Help -Message '' -Accent $Accent -Fg $Fg
    $e = [char]27
    $row = [Math]::Max(2, $size[1] - 2)
    try { [Console]::CursorVisible = $true } catch {}
    [Console]::Out.Write($e + '[' + $row + ';3H' + $e + '[?25h')
    [Console]::Out.Flush()
    $value = Read-Host '>'
    try { [Console]::CursorVisible = $false } catch {}
    [Console]::Out.Write($e + '[?25l')
    [Console]::Out.Flush()
    return ([string]$value)
}

function Get-BtTuiScrollTop {
    param([int]$Selected, [int]$Total, [int]$Viewport, [int]$Top)
    if($Total -le $Viewport){ return 0 }
    if($Selected -lt $Top){ $Top = $Selected }
    if($Selected -ge ($Top + $Viewport)){ $Top = $Selected - $Viewport + 1 }
    $maxTop = $Total - $Viewport
    if($Top -gt $maxTop){ $Top = $maxTop }
    if($Top -lt 0){ $Top = 0 }
    return [int]$Top
}
