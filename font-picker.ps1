$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
. (Join-Path $PSScriptRoot 'tui.ps1')
$Root = Get-LainRoot
if([Console]::IsInputRedirected -or [Console]::IsOutputRedirected){
    Write-Host 'The font picker needs an interactive terminal.'
    return
}

$items = @(
    [pscustomobject]@{ Key='file'; Label='Choose a font file (TTF, OTF, TTC)'; Desc='Opens Explorer and installs it for your user' },
    [pscustomobject]@{ Key='url'; Label='Download a font from a URL'; Desc='Downloads, installs and activates the font' },
    [pscustomobject]@{ Key='default'; Label='Restore default Monocraft font'; Desc='Back to Monocraft, Wired Pixel' },
    [pscustomobject]@{ Key='back'; Label='Back'; Desc='Return to the previous menu' }
)
$selected = 0
$message = ''
$quit = $false

function Show-FontMenu {
    $cfg = Get-LainConfig $Root
    $theme = Find-LainTheme $Root $cfg.theme
    if(!$theme){ $themes = @(Get-LainThemes $Root); if($themes.Count){ $theme = $themes[0] } }
    $accent = ConvertTo-LainRgbString $theme.prompt.user
    $fg = ConvertTo-LainRgbString $theme.scheme.foreground
    $content = New-Object System.Collections.Generic.List[string]
    for($i = 0; $i -lt $items.Count; $i++){
        $item = $items[$i]
        $isSelected = ($i -eq $selected)
        $label = ([string]$item.Label).PadRight(39)
        if($isSelected){
            $content.Add($e + '[1;38;2;' + $accent + 'm▸ ' + $label + $e + '[0;38;2;' + $fg + 'm' + [string]$item.Desc + $e + '[0m')
        } else {
            $content.Add('  ' + $e + '[2m' + $label + $e + '[0m' + $e + '[38;2;' + $fg + 'm' + [string]$item.Desc + $e + '[0m')
        }
    }
    $e = [char]27
    Show-BtTuiBox -Title 'Better Terminal  ·  Fonts' -Subtitle ('Current font: ' + [string]$cfg.terminal.fontFamily) -Content $content.ToArray() -Help '↑↓ move   Enter select   Esc back' -Message $message -Accent $accent -Fg $fg
}

function Read-FontUrl {
    $value = Read-BtInputLine -Title 'Font from URL' -Hint 'Paste a direct .ttf, .otf or .ttc URL' -Help 'Press Enter to download and install'
    return ([string]$value).Trim()
}

Start-BtTui
try {
    while(!$quit){
        Show-FontMenu
        $key = [Console]::ReadKey($true)
        $k = [string]$key.Key
        if($k -eq 'UpArrow'){ $selected = ($selected - 1 + $items.Count) % $items.Count; $message = ''; continue }
        if($k -eq 'DownArrow'){ $selected = ($selected + 1) % $items.Count; $message = ''; continue }
        if($k -eq 'Escape'){ $quit = $true; break }
        if($k -ne 'Enter'){ continue }
        $item = $items[$selected]
        $cfg = Get-LainConfig $Root
        $message = ''
        switch($item.Key){
            'file' {
                $file = Select-LainOpenFile 'Choose a font file' 'Fonts (*.ttf;*.otf;*.ttc;*.otc)|*.ttf;*.otf;*.ttc;*.otc|All files (*.*)|*.*'
                if($file){
                    try {
                        $family = Install-LainFontFromSource $Root $cfg $file
                        $message = 'Font installed and active: ' + $family
                    } catch { $message = 'Font error: ' + $_.Exception.Message }
                }
            }
            'url' {
                $url = Read-FontUrl
                if($url){
                    try {
                        $family = Install-LainFontFromSource $Root $cfg $url
                        $message = 'Font downloaded and active: ' + $family
                    } catch { $message = 'Font error: ' + $_.Exception.Message }
                }
            }
            'default' {
                $cfg.terminal.fontFamily = 'Monocraft, Wired Pixel'
                Save-LainConfig $Root $cfg
                $theme = Find-LainTheme $Root $cfg.theme
                if(!$theme){ $themes = @(Get-LainThemes $Root); $theme = $themes[0] }
                Update-LainPalette $Root $cfg $theme
                Update-BetterTerminal $Root $cfg $theme
                Update-LainCard $Root
                $message = 'Default font restored.'
            }
            'back' { $quit = $true }
        }
    }
} finally {
    Stop-BtTui | Out-Null
}
