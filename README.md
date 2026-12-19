# Better Terminal

A theme and personalization pack for **Windows Terminal** and **WezTerm**, with Monocraft and Wired Pixel fonts, a Lain pixel-art welcome card, welcome widgets (clock, date, system stats and custom ASCII/ANSI art), Powerline prompts for PowerShell and Command Prompt, Git shortcuts, a theme picker and a full personalization menu. It applies to the current user. The install folder keeps the legacy name `%LOCALAPPDATA%\LainTerminal` for compatibility.

## Install with npx (easiest)

Anyone with Node.js 18+ on Windows can install or update everything with one command once the npm package is published:

```powershell
npx better-terminal
```

Other CLI shortcuts:

```powershell
npx better-terminal theme            # theme picker
npx better-terminal theme Sakura     # switch theme by name
npx better-terminal customize        # full personalization menu
npx better-terminal art .\art.txt    # set custom ASCII/ANSI welcome art
npx better-terminal wallpaper .\bg.png # set custom background image
npx better-terminal show             # print current config
npx better-terminal reset            # restore defaults
npx better-terminal doctor           # show install and config locations
```

The same commands work from a local checkout with `npm pack` or `npm link`. While the npm package is not yet published, use the manual install below.

Close and reopen Windows Terminal and WezTerm after installing. The npm installer sets up Windows Terminal, PowerShell, Command Prompt (Clink), WezTerm and the bundled fonts; it still needs internet access for the first Monocraft, Clink and wallpaper downloads. It creates `%LOCALAPPDATA%\LainTerminal`, keeping your `config.json`, `themes.user.json` and backups on updates.

## Install from the repo (manual)

Open Windows Terminal once. You need Git. From PowerShell run:

```powershell
git clone https://github.com/jekooo2814/better-terminal
cd better-terminal
.\install.ps1
```

Close and reopen Windows Terminal. If the font takes a while to appear, sign out of Windows and sign back in. Run the installer with Windows PowerShell 5.1 on Windows x64. It downloads Clink for Command Prompt and verifies its SHA-256. The initial window is 105 columns by 38 rows. PowerShell must allow local profiles and `settings.json` must be valid JSON without comments. WezTerm is optional and can be installed with `winget install wez.wezterm`.

Running `.\install.ps1` again updates an existing installation. It keeps `config.json`, `themes.user.json` and the original backups in `%LOCALAPPDATA%\LainTerminal\backup`.

## Control center selector

Run `better-terminal` in PowerShell or Command Prompt for an arrow-key menu that brings everything together:

```powershell
better-terminal
```

The selector shows your current theme and launch mode and lets you open the theme picker, personalization menu, custom ASCII/ANSI art, custom background image, config viewer, WezTerm launcher, installer/updater, reset and doctor. `npx better-terminal` opens the same selector after the first install.

## Themes

```powershell
ttheme             # interactive picker with preview (Up/Down, Enter, Esc)
ttheme -List       # list themes and mark the current one
ttheme Sakura      # switch directly by name
```

Included themes: **Lain Glass** (default), **Sakura**, **Mint**, **Amber**, **Ocean**, **Crimson**, **Mono** and **Paper**. The picker changes the Windows Terminal color scheme, window frame, tab colors, prompt colors, welcome card colors, Lain portrait color and the generated WezTerm theme in `%LOCALAPPDATA%\LainTerminal\wezterm-theme.lua`. Windows Terminal reloads its settings automatically, and both shells pick up the new prompt palette on the next prompt. WezTerm reads the new theme when it reloads its config or opens a new window.

You can add your own themes. Create `%LOCALAPPDATA%\LainTerminal\themes.user.json` with the same structure as `themes.json`:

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

Use Up/Down to select, Left/Right to change, Enter to edit or toggle, and Esc to save and close. Everything is saved in `%LOCALAPPDATA%\LainTerminal\config.json` and mirrored into both Windows Terminal and WezTerm when supported. The menu includes:

- **Appearance**: theme, font family, font size, cursor shape and padding presets.
- **Window**: launch mode (`Window`, `Focus (no tabs)`, `Maximized`, `Maximized focus`, `Fullscreen`), tab visibility, window opacity, wallpaper on/off, custom wallpaper image path, wallpaper opacity, acrylic transparency, scrollbar visibility, initial window size, always on top, animations, copy on select and focus follows mouse.
- **Welcome screen**: welcome banner on/off, Lain card on/off, system stats on/off, clock widget on/off, date widget on/off and custom ASCII/ANSI art file.
- **Shell prompt**: username segment, Git branch segment, folder segment, folder style (folder name or full path), prompt clock segment and status segment.
- **Maintenance**: reset all settings to defaults.

Settings live in `%LOCALAPPDATA%\LainTerminal\config.json` and are separate from the repository. You can edit that file directly if you prefer.

### Lightweight design

Better Terminal does not run a background process or daemon. The installed runtime is native PowerShell and Clink Lua, the welcome screen is pre-rendered ANSI text and two optional lines for clock/date, and the prompt caches the Git executable path and skips launching Git outside repositories. Node.js is only used transiently when you run `npx better-terminal`; it exits immediately after launching the PowerShell installer or menu. If you want the Rust-based terminal host as well, install WezTerm (`winget install wez.wezterm`); the same theme and settings are synced to it automatically.

### Welcome screen, ASCII art and widgets

The welcome screen appears at the start of a new PowerShell or Command Prompt session on windows of at least 74 columns and 23 rows. It supports these widgets independently:

- **Lain card**: pixel-art portrait with username, OS, build, shell, Git, font, CPU, threads and RAM.
- **System stats**: if the Lain card is off, stats are shown as a standalone block.
- **Clock**: current local time.
- **Date**: current date.
- **Custom art**: any text, ASCII art or ANSI-colored file shown at the top of the welcome screen.

To add ASCII art or your own widget text, create a `.txt` or `.ans` file (for example with `figlet`, or paste art with ANSI colors from a generator) and select it with `tcustomice` → **Welcome: custom art** → Enter. The file content is printed as-is in both PowerShell and CMD. In `%LOCALAPPDATA%\LainTerminal\config.json` the keys are:

```json
"shell": {
  "showBanner": true,
  "welcomeShowLain": true,
  "welcomeShowStats": true,
  "welcomeShowClock": true,
  "welcomeShowDate": true,
  "welcomeArtFile": "C:\\path\\to\\art.txt"
}
```

The prompt itself can also show widgets: username, Git branch, folder, full path or folder name, clock and status segment. Toggle them in `tcustomice` under **Shell prompt**. Prompt colors come from the active theme (or `themes.user.json`).

### Moving windows, tabs and focus mode

The default Windows Terminal launch mode is **focus**: it opens without a title bar or tab row, and the scrollbar is hidden.

- **Show the frame/tabs**: press **Ctrl + Alt + F** to leave focus mode; press it again to hide everything.
- **Move the window**: leave focus mode with **Ctrl + Alt + F**, then drag the title bar. You can also press **Alt + Space**, then **M**, use the arrow keys and press **Enter**. Windows snap shortcuts work too: **Win + Left/Right** snap, **Win + Up** maximizes, **Win + Shift + Left/Right** moves to another monitor.
- **Create a new tab**: **Ctrl + Shift + T**. Switch tabs with **Ctrl + Tab** (or **Ctrl + Shift + Tab**); close a tab with **Ctrl + Shift + W**. Tabs created while in focus mode still exist; press **Ctrl + Alt + F** to reveal the tab row. To keep tabs visible whenever you leave focus mode, set **Show tabs** to **Always** in `tcustomice`.
- **Restore/edit window**: choose another launch mode in `tcustomice` if you prefer a visible title bar and tabs on every start.

## WezTerm compatibility

The installer configures WezTerm automatically when no existing config is present:

```text
%USERPROFILE%\.config\wezterm\wezterm.lua
```

The template in the repo is `wezterm.lua`; it loads the generated theme from `%LOCALAPPDATA%\LainTerminal\wezterm-theme.lua`, so `ttheme`, theme colors, font family, font size, opacity, wallpaper, window size, padding, cursor style, scrollbar visibility, tabs/focus behavior and window movement stay synchronized. PowerShell uses the same `shell.ps1` prompt, and CMD uses the same `startup.cmd` + Clink setup through the Windows `AutoRun`.

If you already have a custom WezTerm config, the installer keeps it, saves a backup at `%LOCALAPPDATA%\LainTerminal\backup\wezterm.lua`, and does not overwrite it. You can try Better Terminal with:

```powershell
wezterm --config-file "$env:LOCALAPPDATA\LainTerminal\wezterm.lua"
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

Both shells show the Git branch in repositories. The status segment shows `$` and switches to `$!` with the failure color when the last command fails. The welcome card appears next to Lain on windows of at least 74 columns and 23 rows. To refresh static card and stats data after changing hardware or Windows version, run `& "$env:LOCALAPPDATA\LainTerminal\card.ps1"`. Card data is stored outside the repository. Git shortcuts accept Git arguments.

## Wallpaper

The installer downloads the [Minecraft cherry grove wallpaper by PLAICraft](https://plaicraft.ai/bg_cherry_grove_frame.png), verifies its SHA-256 and creates a blurred copy with `background.ps1`. The window uses 65% opacity and the blurred wallpaper uses 36% opacity by default. Drag the free area of the transparent top row when the frame is visible to move the window. Ctrl + Alt + F toggles focus mode.

## Roll back

Backups of the original `settings.json`, PowerShell profiles and any existing WezTerm config are stored in `%LOCALAPPDATA%\LainTerminal\backup`. Compare the copies before restoring if you have made later edits. Remove the line that loads `LainTerminal\shell.ps1` from each PowerShell profile and delete the `AutoRun` value under `HKCU\Software\Microsoft\Command Processor` only if it points to `LainTerminal\startup.cmd` (or the legacy `inicio.cmd`). Restore `settings.json` into the Windows Terminal settings folder, remove `%USERPROFILE%\.config\wezterm\wezterm.lua` if it is the Better Terminal config, and delete `%LOCALAPPDATA%\LainTerminal`. Fonts can stay installed.

## Fonts

Wired Pixel is derived from [Monocraft Nerd Fonts 4.2.1](https://github.com/IdreesInc/Monocraft/releases/tag/v4.2.1). It includes Powerline separators and a braille character set added for the portraits. SIL OFL 1.1 license in `OFL.txt`.
