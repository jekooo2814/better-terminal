# Better Terminal

[![npm version](https://img.shields.io/npm/v/better-terminal-cli?color=cf5aa0)](https://www.npmjs.com/package/better-terminal-cli)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Platform: Windows](https://img.shields.io/badge/platform-Windows-0078D6)

A theme, TUI control center and personalization pack for **Windows Terminal** and **WezTerm**, with Monocraft and Wired Pixel fonts, Lain pixel-art welcome card, custom welcome media (ASCII/ANSI, URLs, images), editable system stats and dynamic widgets (weather and custom PowerShell commands), portable **Oh My Posh** prompt with time/date, custom font installer (file or URL), Powerline prompts for PowerShell and Command Prompt, Git shortcuts, a theme picker and a full boxed TUI personalization menu. It applies to the current user. Older installs in `%LOCALAPPDATA%\LainTerminal` are migrated automatically to `%LOCALAPPDATA%\BetterTerminal`.

## Install with npx (easiest)

Published on npm as **[better-terminal-cli](https://www.npmjs.com/package/better-terminal-cli)**. Anyone with Node.js 18+ on Windows can install or update everything with one command:

```powershell
npx better-terminal-cli
```

It opens the TUI selector on existing installs and installs automatically on a new PC.

> **Windows note:** run `npx better-terminal-cli` from any folder **outside** this repository checkout (for example `cd $env:USERPROFILE`). Inside the cloned repo, Windows CMD's npx resolves the local source package instead of the published package; use `.\install.ps1` there or run npx from another directory.

Other CLI shortcuts:

```powershell
npx better-terminal-cli theme            # theme picker
npx better-terminal-cli theme Sakura     # switch theme by name
npx better-terminal-cli customize        # full personalization menu
npx better-terminal-cli art <file|url>      # welcome media: file, image, or URL
npx better-terminal-cli stats               # welcome system stats editor
npx better-terminal-cli widgets             # weather and custom command widgets
npx better-terminal-cli omp                 # Oh My Posh prompt settings
npx better-terminal-cli font <file|url>     # install a custom font
npx better-terminal-cli wallpaper <file>     # background image/GIF/video (Explorer picker in app)
npx better-terminal-cli show                 # print current config
npx better-terminal-cli reset                # restore defaults
npx better-terminal-cli doctor               # show install and config locations
```

Releases are tagged on GitHub (`v1.0.0`, `v1.1.0`, `v1.2.0`, `v1.2.1`) with a `better-terminal.tgz` asset on each release. The npm package is currently **1.2.1** (`npx better-terminal-cli@latest`).

The same commands work from a local checkout with `npm pack` or `npm link`.

If npx shows an old `0.0.0-stage` placeholder or `ETARGET`, npm cached the staged first publish while it was processing; clear the npm cache and retry:

```powershell
npm cache clean --force
npx better-terminal-cli@latest --version
```

Close and reopen Windows Terminal and WezTerm after installing. The npm installer sets up Windows Terminal, PowerShell, Command Prompt (Clink), WezTerm and the bundled fonts; it still needs internet access for the first Monocraft, Clink and wallpaper downloads. It creates `%LOCALAPPDATA%\BetterTerminal`, keeping your `config.json`, `themes.user.json` and backups on updates.

## Install from the repo (manual)

Open Windows Terminal once. You need Git. From PowerShell run:

```powershell
git clone https://github.com/jekooo2814/better-terminal
cd better-terminal
.\install.ps1
```

Close and reopen Windows Terminal. If the font takes a while to appear, sign out of Windows and sign back in. Run the installer with Windows PowerShell 5.1 on Windows x64. It downloads Clink for Command Prompt and verifies its SHA-256. The initial window is 105 columns by 38 rows. PowerShell must allow local profiles and `settings.json` must be valid JSON without comments. WezTerm is optional and can be installed with `winget install wez.wezterm`.

Running `.\install.ps1` again updates an existing installation. It keeps `config.json`, `themes.user.json` and the original backups in `%LOCALAPPDATA%\BetterTerminal\backup`.

## Control center selector

Run `better-terminal` in PowerShell or Command Prompt for an arrow-key menu that brings everything together:

```powershell
better-terminal
```

The selector shows your current theme and launch mode and lets you open the theme picker, personalization menu, custom font installer (file/URL), welcome media (ASCII, URL or image), welcome stats editor, background image/GIF/video picker, config viewer, installer/updater, reset and doctor. `npx better-terminal-cli` opens the same selector after the first install.

## Themes

```powershell
ttheme             # interactive picker with preview (Up/Down, Enter, Esc)
ttheme -List       # list themes and mark the current one
ttheme Sakura      # switch directly by name
```

Included themes: **Lain Glass** (default), **Sakura**, **Mint**, **Amber**, **Ocean**, **Crimson**, **Mono** and **Paper**. The picker changes the Windows Terminal color scheme, window frame, tab colors, prompt colors, welcome card colors, Lain portrait color and the generated WezTerm theme in `%LOCALAPPDATA%\BetterTerminal\wezterm-theme.lua`. Windows Terminal reloads its settings automatically, and both shells pick up the new prompt palette on the next prompt. WezTerm reads the new theme when it reloads its config or opens a new window.

You can add your own themes. Create `%LOCALAPPDATA%\BetterTerminal\themes.user.json` with the same structure as `themes.json`:

```json
{
  "themes": [
    {
      "name": "My Theme",
      "description": "My custom palette",
      "scheme": { "name": "My Theme", "...": "same fields as themes.json" },
      "window": { "name": "My Theme", "...": "same fields as themes.json" },
      "prompt": { "...": "same fields as themes.json" },
      "card": { "...": "same fields as themes.json" }
    }
  ]
}
```

Copy an existing entry from `themes.json` and edit the colors. A custom theme with the same name replaces the built-in one; new names are appended to the picker.

## Personalization

```powershell
tcustomice          # interactive menu, changes are applied live
tcustomice -Show    # print the active config
tcustomice -Reset   # restore every option to defaults
```

Use Up/Down to select, Left/Right to change, Enter to edit or toggle, and Esc to save and close. Everything is saved in `%LOCALAPPDATA%\BetterTerminal\config.json` and mirrored into both Windows Terminal and WezTerm when supported. The menu includes:

- **Appearance**: theme, font family, custom font from file/URL, font size, cursor shape and padding presets.
- **Window**: launch mode (`Window`, `Focus (no tabs)`, `Maximized`, `Maximized focus`, `Fullscreen`), tab visibility, window opacity, wallpaper on/off, wallpaper image/GIF/video via the Explorer picker, wallpaper opacity, acrylic transparency, scrollbar visibility, initial window size, always on top, animations, copy on select and focus follows mouse.
- **Welcome screen**: welcome banner on/off, Lain card on/off, system stats on/off, welcome stats editor, and welcome media (ASCII text, URL or image).
- **Shell prompt**: Oh My Posh engine on/off, username segment, Git branch segment, folder segment, folder style (folder name or full path), time/date segment, time/date format and status segment.
- **Maintenance**: reset all settings to defaults.

All menus use a full-screen TUI with a bordered panel, fixed header/footer, smooth scrolling (PgUp/PgDn, Home/End) and the terminal alternate screen, so the welcome screen and scrollback are restored when you close it.

### Welcome system stats

The stats shown next to the Lain card come from `%LOCALAPPDATA%\BetterTerminal\stats.txt`, one `Label=Value` line per stat (up to 8 lines in the card; any number in the standalone block):

```text
System=Windows 11 26H2
Build=26300
Shell={shell}
Git=2.54.0
Font=Monocraft, Wired Pixel
CPU=AMD Ryzen 7 5800H with Radeon Graphics
Threads=16
RAM=15.3 GiB
```

`{shell}` is replaced with `CMD` or `PowerShell`. `%CD%`, `{cwd}` and `{folder}` are expanded live at each shell startup (current working directory / folder name). Values can also use Windows environment variables and dynamic variables anywhere in `stats.txt`:

```text
Environment:  {env:USERNAME}   {env:USERPROFILE}   %PATH%   $env:TEMP
System:       {os} {osversion} {build} {user} {host} {domain} {arch}
Hardware:     {cpu} {threads} {ram} {freeram} {disk:C} {uptime} {battery}
Date / time:  {date:yyyy-MM-dd}  {time:HH:mm}  {datetime:yyyy-MM-dd HH:mm}
Apps:         {git} {psversion} {shell}
Weather:      {weather}
Custom:       {cmd:(Get-Process).Count}   {cmd:(Get-Date).ToString("HH:mm")}
```

Unknown or malformed variables are left visible in the output. All placeholders are resolved automatically every time the welcome card is regenerated. Edit the file from `better-terminal` → **Welcome stats (edit lines)** or `tcustomice` → **Welcome: edit stats**: open it in Notepad, edit lines in the terminal, or restore automatic hardware stats. The card and welcome screen refresh automatically.

### Custom fonts from a file or URL

`better-terminal` → **Custom font (file / URL)** or `tcustomice` → **Custom font (file/URL)** lets you:

- Choose a `.ttf`, `.otf`, `.ttc` or `.otc` file via Explorer.
- Download a font from a direct URL.
- Restore the default Monocraft font.

The font is copied to `%LOCALAPPDATA%\Microsoft\Windows\Fonts`, registered for your user, activated immediately, detected by family name, and synced to Windows Terminal, WezTerm, the welcome card and the TUI. From the CLI:

```powershell
npx better-terminal-cli font .\MyFont.ttf
npx better-terminal-cli font https://example.com/MyFont.ttf
```

Settings live in `%LOCALAPPDATA%\BetterTerminal\config.json` and are separate from the repository. You can edit that file directly if you prefer.

### Oh My Posh prompt

Oh My Posh is installed automatically by the installer as a pinned portable build in `%LOCALAPPDATA%\Programs\oh-my-posh\bin\oh-my-posh.exe` (faster than the MSIX alias), with the official installer/winget as fallback. The active theme is converted into `%LOCALAPPDATA%\BetterTerminal\omp.json`, including user, Git branch, folder/path, **time & date** and status segments. PowerShell loads it through `shell.ps1`; Command Prompt loads it through Clink and `startup.cmd`.

Time and date live in the Oh My Posh prompt, not in the welcome screen. Toggle them with **Prompt: time & date** and change the Go date layout with **Time/date format** in `tcustomice` (default `Mon 02 Jan 15:04` displays something like `Sat 19 Dec 16:39`). Theme changes regenerate `omp.json` and keep colors in sync. Set **Prompt engine: Oh My Posh** to Off to fall back to the built-in prompt. Reopen PowerShell/CMD after switching the prompt engine.

### Oh My Posh settings menu

A dedicated TUI is available from `better-terminal` → **Oh My Posh settings**, `tcustomice` → **Oh My Posh settings**, or `npx better-terminal-cli omp`. It toggles and edits every prompt segment with arrow keys: engine on/off, username, Git branch, folder/path, folder style, time/date, time/date format and status. Changes regenerate `%LOCALAPPDATA%\BetterTerminal\omp.json`; reopen PowerShell/CMD to apply prompt engine changes.

### Widgets: weather and custom commands

`better-terminal` → **Widgets (weather, custom command)**, `tcustomice` → **Welcome: widgets**, or `npx better-terminal-cli widgets` opens a TUI to:

- Enable/disable the **Weather** widget (uses wttr.in, cache in `weather.txt`).
- Set weather location to a city or `AUTO` for IP-based location.
- Refresh weather now.
- Add a custom widget: a label plus any PowerShell command, e.g. `(Get-Process).Count` or `(Get-Date).ToString("HH:mm")`.
- Remove a custom widget.
- Refresh widgets and redraw the card.

Widgets are stored as dynamic lines in `stats.txt`: `Weather={weather}` and `Label={cmd:...}`.

### Lightweight design

Better Terminal does not run a background process or daemon. The installed runtime is native PowerShell and Clink Lua, the welcome screen is pre-rendered ANSI text, and the prompt caches the Git executable path and skips launching Git outside repositories. Oh My Posh uses the portable single executable; Node.js is only used transiently when you run `npx better-terminal-cli` and exits immediately after launching the PowerShell installer or menu. If you want the Rust-based terminal host as well, install WezTerm (`winget install wez.wezterm`); the same theme and settings are synced to it automatically.

### Welcome screen, ASCII art, URLs and images

The welcome screen appears at the start of a new PowerShell or Command Prompt session on windows of at least 74 columns and 23 rows. It supports:

- **Lain card**: pixel-art portrait with username, OS, build, shell, Git, font, CPU, threads and RAM.
- **System stats**: if the Lain card is off, stats are shown as a standalone block.
- **Custom welcome media**: any of the following, shown at the top of the welcome screen and cached as ANSI/text in `%LOCALAPPDATA%\BetterTerminal\welcome.ans`:
  - Paste ASCII/ANSI text directly from your clipboard (**Welcome media → Paste from clipboard**).
  - Type or paste multiline ASCII/ANSI (**Welcome media → Multiline**, finish with `::END::`).
  - Pick a `.txt`, `.ans` or image file with the Explorer dialog (**Welcome media → File**). PNG, JPG, GIF and BMP images are converted to truecolor ANSI half-block art that works in Windows Terminal and WezTerm.
  - Load ASCII/ANSI text or an image from a URL (**Welcome media → URL**); it is downloaded once and cached.
  - Clear it anytime (**Welcome media → Clear**).

Use `better-terminal` → **Welcome media (ASCII, URL, image)** or `tcustomice` → **Welcome: ASCII/URL/image**. The configuration keys are:

```json
"shell": {
  "showBanner": true,
  "welcomeShowLain": true,
  "welcomeShowStats": true,
  "welcomeArtFile": "",
  "welcomeText": ""
}
```

`welcomeText` holds inline ASCII/ANSI; `welcomeArtFile` holds a file path or URL. You can also pass `tcustomice -ArtFile <path-or-url>` (and `npx better-terminal-cli art <path-or-url>` with the npm CLI).

### Moving windows, tabs and focus mode

The default Windows Terminal launch mode is **Window**, so the window can be moved and resized normally from the title bar and corners, and the scrollbar stays hidden.

- **Create a new tab**: **Ctrl + Shift + T** or **Ctrl + T**. Switch tabs with **Ctrl + Tab** / **Ctrl + Shift + Tab**; close a tab with **Ctrl + Shift + W**. With one tab open, the tab strip stays hidden to keep things clean; it appears automatically when you open a second tab (set **Show tabs** to **Always** in `tcustomice` to keep it visible).
- **Move the window**: drag the title bar, or press **Alt + Space**, then **M**, use the arrow keys and press **Enter**. Windows snap shortcuts work too: **Win + Left/Right** snap, **Win + Up** maximizes, **Win + Shift + Left/Right** moves to another monitor.
- **Resize the window**: drag any window edge or corner. For precise size, set **Window width** / **Window height** in `tcustomice`.
- **Focus mode**: press **Ctrl + Alt + F** to hide the title bar and tabs for a clean screenshot/full-screen look; press it again to bring the frame and tabs back. Set **Launch mode** to `Focus (no tabs)` in `tcustomice` if you want focus mode on every start.

## WezTerm compatibility

The installer configures WezTerm automatically when no existing config is present:

```text
%USERPROFILE%\.config\wezterm\wezterm.lua
```

The template in the repo is `wezterm.lua`; it loads the generated theme from `%LOCALAPPDATA%\BetterTerminal\wezterm-theme.lua`, so `ttheme`, theme colors, font family, font size, opacity, wallpaper, window size, padding, cursor style, scrollbar visibility, tabs/focus behavior and window movement stay synchronized. PowerShell uses the same `shell.ps1` prompt, and CMD uses the same `startup.cmd` + Clink setup through the Windows `AutoRun`.

If you already have a custom WezTerm config, the installer keeps it, saves a backup at `%LOCALAPPDATA%\BetterTerminal\backup\wezterm.lua`, and does not overwrite it. You can try Better Terminal with:

```powershell
wezterm --config-file "$env:LOCALAPPDATA\BetterTerminal\wezterm.lua"
```

In WezTerm, tabs use **Ctrl + Shift + T** and **Ctrl + Tab** / **Ctrl + Shift + Tab**; move the window with **Alt + Space** or your OS snap shortcuts. When focus mode is on, WezTerm launches decoration-free with the tab bar hidden; change **Launch mode** in `tcustomice` to get the title bar and tabs back.

## Shortcuts

| Command | Action |
| --- | --- |
| `gs` | Short Git status and branch |
| `gd` | Unstaged diff |
| `gb` | Branch list |
| `glog` | Graph log of the last 15 commits |
| `cwd` | Current directory (PowerShell) |
| `pwd` | Current directory (Command Prompt) |
| `..` | Up one level (Command Prompt) |
| `gitHelp` | Shortcut reminder |
| `ttheme` | Theme picker |
| `tcustomice` | Personalization menu (`tcustomize` also works) |
| `better-terminal` | Control center selector menu |

Both shells show the Git branch in repositories. The Oh My Posh prompt shows the time/date segment and the status segment switches to `$!` with the failure color when the last command fails. The welcome card appears next to Lain on windows of at least 74 columns and 23 rows. To refresh static card and stats data after changing hardware or Windows version, run `& "$env:LOCALAPPDATA\BetterTerminal\card.ps1"`. Card data is stored outside the repository. Git shortcuts accept Git arguments.

## Wallpaper

The installer downloads the [Minecraft cherry grove wallpaper by PLAICraft](https://plaicraft.ai/bg_cherry_grove_frame.png), verifies its SHA-256 and creates a blurred copy with `background.ps1`. The window uses 65% opacity and the blurred wallpaper uses 36% opacity by default.

Choose any custom background with **better-terminal** → **Background image / GIF / video** or `tcustomice` → **Wallpaper image**: it opens Windows Explorer's file picker. PNG, JPG, GIF and BMP images and animated GIFs are used directly and animate in Windows Terminal and WezTerm. Videos (MP4, WebM, MOV, MKV, AVI) are converted with ffmpeg into a looping animated GIF at `%LOCALAPPDATA%\BetterTerminal\media\wallpaper-animation.gif` so the background moves in both terminals. If ffmpeg is unavailable, the installer tries to install it with winget (`Gyan.FFmpeg`), and a static high-resolution frame is used as fallback. Background image, opacity and animation settings are synced to both Windows Terminal and WezTerm. Clear the custom image with Left Arrow on the **Wallpaper image** row in `tcustomice` to return to the default cherry grove.

## Roll back

Backups of the original `settings.json`, PowerShell profiles and any existing WezTerm config are stored in `%LOCALAPPDATA%\BetterTerminal\backup`. Compare the copies before restoring if you have made later edits. Remove the line that loads `BetterTerminal\shell.ps1` from each PowerShell profile and delete the `AutoRun` value under `HKCU\Software\Microsoft\Command Processor` only if it points to `BetterTerminal\startup.cmd` (or the legacy `inicio.cmd`). Restore `settings.json` into the Windows Terminal settings folder, remove `%USERPROFILE%\.config\wezterm\wezterm.lua` if it is the Better Terminal config, and delete `%LOCALAPPDATA%\BetterTerminal`. Fonts can stay installed; the portable Oh My Posh binary lives in `%LOCALAPPDATA%\Programs\oh-my-posh`.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for setup, testing, commit conventions and pull request guidelines. Changes are documented in [CHANGELOG.md](CHANGELOG.md), security reporting is covered in [SECURITY.md](SECURITY.md), and maintainer release/Trusted Publishing steps are in [PUBLISHING.md](PUBLISHING.md).

Inspired by [26zl/PowerShellPerfect](https://github.com/26zl/PowerShellPerfect) for the Oh My Posh prompt, portable Oh My Posh binary and personalization ideas.

## Fonts

Wired Pixel is derived from [Monocraft Nerd Fonts 4.2.1](https://github.com/IdreesInc/Monocraft/releases/tag/v4.2.1). It includes Powerline separators and a braille character set added for the portraits. SIL OFL 1.1 license in `OFL.txt`.
