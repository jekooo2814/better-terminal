$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
$Root = Get-LainRoot
$e = [char]27

if([Console]::IsInputRedirected -or [Console]::IsOutputRedirected){
    Write-Host 'The welcome media selector needs an interactive terminal.'
    return
}

$items = @(
    [pscustomobject]@{ Key='clipboard'; Label='Paste ASCII / ANSI from clipboard'; Desc='Uses the text currently on your clipboard' },
    [pscustomobject]@{ Key='multiline'; Label='Type or paste multiline ASCII / ANSI'; Desc='Finish with a line containing ::END::' },
    [pscustomobject]@{ Key='file'; Label='Choose a text, ASCII or image file'; Desc='Opens Explorer; images become truecolor ANSI art' },
    [pscustomobject]@{ Key='url'; Label='Load ASCII text or image from a URL'; Desc='Downloads and caches the content once' },
    [pscustomobject]@{ Key='clear'; Label='Clear custom welcome media'; Desc='Show only the built-in Lain card' },
    [pscustomobject]@{ Key='back'; Label='Back'; Desc='Return to the previous menu' }
)

$selected = 0
$message = ''
$savedCursor = $true
$quit = $false

function Get-MediaSummary {
    $cfg = Get-LainConfig $Root
    $text = ''
    $art = ''
    if($cfg.shell.PSObject.Properties.Name -contains 'welcomeText' -and $cfg.shell.welcomeText){ $text = [string]$cfg.shell.welcomeText }
    if($cfg.shell.PSObject.Properties.Name -contains 'welcomeArtFile' -and $cfg.shell.welcomeArtFile){ $art = [string]$cfg.shell.welcomeArtFile }
    if($text){
        $lines = ($text -split "`r?`n").Count
        return ('Inline text (' + $lines + ' lines, ' + $text.Length + ' chars)')
    }
    if($art){ return ('Source: ' + $art) }
    return 'None (built-in card only)'
}

function Show-MediaMenu {
    $cfg = Get-LainConfig $Root
    $theme = Find-LainTheme $Root $cfg.theme
    if(!$theme){ $themes = @(Get-LainThemes $Root); if($themes.Count){ $theme = $themes[0] } }
    $accent = ConvertTo-LainRgbString $theme.prompt.user
    $fg = ConvertTo-LainRgbString $theme.scheme.foreground

    [Console]::Clear()
    Write-Host ''
    Write-Host ('  ' + $e + '[1mWelcome media' + $e + '[0m  ' + $e + '[2mASCII art, URL or image' + $e + '[0m')
    Write-Host ('  ' + $e + '[2mCurrent: ' + (Get-MediaSummary) + $e + '[0m')
    Write-Host ''
    for($i = 0; $i -lt $items.Count; $i++){
        $item = $items[$i]
        $isSelected = ($i -eq $selected)
        $label = ([string]$item.Label).PadRight(41)
        if($isSelected){
            Write-Host ('  ' + $e + '[1;38;2;' + $accent + 'm> ' + $label + $e + '[0;38;2;' + $accent + 'm' + [string]$item.Desc + $e + '[0m')
        } else {
            Write-Host ('    ' + $e + '[2m' + $label + $e + '[0m' + $e + '[38;2;' + $fg + 'm' + [string]$item.Desc + $e + '[0m')
        }
    }
    Write-Host ''
    Write-Host ('  ' + $e + '[2mUp/Down move   Enter select   Esc back' + $e + '[0m')
    Write-Host ('  ' + $e + '[38;2;' + $accent + 'm' + $message + $e + '[0m')
}

function Wait-MediaKey {
    Write-Host ''
    Write-Host ('  ' + $e + '[2mPress any key to continue...' + $e + '[0m')
    try { $null = [Console]::ReadKey($true) } catch {}
}

function Read-MediaLine {
    param([string]$Title, [string]$Hint)
    try { [Console]::CursorVisible = $true } catch {}
    [Console]::Clear()
    Write-Host ''
    Write-Host ('  ' + $e + '[1m' + $Title + $e + '[0m')
    Write-Host ('  ' + $e + '[2m' + $Hint + $e + '[0m')
    $value = Read-Host '  '
    try { [Console]::CursorVisible = $false } catch {}
    return $value
}

function Read-MediaMultiline {
    try { [Console]::CursorVisible = $true } catch {}
    [Console]::Clear()
    Write-Host ''
    Write-Host ('  ' + $e + '[1mMultiline ASCII / ANSI art' + $e + '[0m')
    Write-Host ('  ' + $e + '[2mType each line and press Enter. Finish with a line containing only ::END::' + $e + '[0m')
    Write-Host ('  ' + $e + '[2mTip: copy an ASCII art block first and use the clipboard option for multiline.' + $e + '[0m')
    Write-Host ''
    $lines = New-Object System.Collections.Generic.List[string]
    while($true){
        $line = Read-Host
        if($line -eq '::END::'){ break }
        $lines.Add($line)
    }
    try { [Console]::CursorVisible = $false } catch {}
    return ($lines -join "`r`n")
}

try {
    try { $savedCursor = [Console]::CursorVisible; [Console]::CursorVisible = $false } catch {}

    while(!$quit){
        Show-MediaMenu
        $key = [Console]::ReadKey($true)
        $k = [string]$key.Key
        if($k -eq 'UpArrow'){
            $selected = ($selected - 1 + $items.Count) % $items.Count
            $message = ''
            continue
        }
        if($k -eq 'DownArrow'){
            $selected = ($selected + 1) % $items.Count
            $message = ''
            continue
        }
        if($k -eq 'Escape'){
            $quit = $true
            break
        }
        if($k -ne 'Enter'){ continue }

        $item = $items[$selected]
        $message = ''
        $cfg = Get-LainConfig $Root
        switch($item.Key){
            'clipboard' {
                try {
                    $text = ''
                    try { $text = Get-Clipboard -Raw -ErrorAction Stop } catch { $text = Get-Clipboard }
                    if(!$text -or !([string]$text).Trim()){ $message = 'Clipboard has no text. Copy ASCII art or an ANSI file first.' }
                    else {
                        Set-LainWelcomeText $Root $cfg ([string]$text)
                        $message = ('Pasted from clipboard (' + ([string]$text).Length + ' chars).')
                    }
                } catch { $message = 'Clipboard error: ' + $_.Exception.Message }
            }
            'multiline' {
                $text = Read-MediaMultiline
                if($text -and $text.Trim()){
                    Set-LainWelcomeText $Root $cfg $text
                    $message = 'Custom multiline welcome art saved.'
                } else {
                    $message = 'Nothing saved (empty input).'
                }
            }
            'file' {
                $file = Select-LainOpenFile 'Welcome art or image' 'Text and ANSI art (*.txt;*.ans;*.ascii;*.nfo)|*.txt;*.ans;*.ascii;*.nfo|Images (*.png;*.jpg;*.jpeg;*.gif;*.bmp)|*.png;*.jpg;*.jpeg;*.gif;*.bmp|All files (*.*)|*.*'
                if($file){
                    try {
                        Set-LainWelcomeSource $Root $cfg $file
                        $message = 'Welcome media loaded from file.'
                    } catch { $message = 'Error: ' + $_.Exception.Message }
                }
            }
            'url' {
                $url = Read-MediaLine 'Welcome media from URL' 'Paste an ASCII/ANSI text URL or an image URL (PNG/JPG/GIF).'
                $url = ([string]$url).Trim()
                if($url){
                    try {
                        Set-LainWelcomeSource $Root $cfg $url
                        $message = 'Welcome media downloaded and cached.'
                    } catch { $message = 'Error: ' + $_.Exception.Message }
                }
            }
            'clear' {
                Clear-LainWelcomeMedia $Root $cfg
                $message = 'Custom welcome media cleared.'
            }
            'back' {
                $quit = $true
            }
        }
        if($message -and $item.Key -in @('clipboard','multiline','file','url','clear')){
            Wait-MediaKey
        }
    }
} finally {
    try { [Console]::CursorVisible = $savedCursor } catch {}
    [Console]::Clear()
}
