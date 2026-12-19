# Lain Terminal

A Windows Terminal theme with Monocraft and Wired Pixel fonts, a Lain pixel-art welcome card, Powerline prompts for PowerShell and Command Prompt, Git shortcuts, a theme picker and a full personalization menu. It applies to the current user.

## Install on another PC

Open Windows Terminal once. You need Git and GitHub CLI with access to this private repository. From PowerShell run:

```powershell
gh auth login
gh repo clone jekooo2814/lain-terminal
cd lain-terminal
.\install.ps1
```

Skip the first command if you are already signed in. Close and reopen Windows Terminal. If the font takes a while to appear, sign out of Windows and sign back in. Run the installer with Windows PowerShell 5.1 on Windows x64. It downloads Clink for Command Prompt and verifies its SHA-256. The initial window is 105 columns by 38 rows. PowerShell must allow local profiles and `settings.json` must be valid JSON without comments.

Running `.\install.ps1` again updates an existing installation. It keeps `config.json`, `themes.user.json` and the original backups in `%LOCALAPPDATA%\LainTerminal\backup`.

## Themes

```powershell
ttheme             # interactive picker with preview (Up/Down, Enter, Esc)
ttheme -List       # list themes and mark the current one
ttheme Sakura      # switch directly by name
```

Included themes: **Lain Glass** (default), **Sakura**, **Mint**, **Amber**, **Ocean**, **Crimson**, **Mono** and **Paper**. The picker changes the Windows Terminal color scheme, window frame, tab colors, prompt colors, welcome card colors and Lain portrait color. Windows Terminal reloads its settings automatically, and both shells pick up the new prompt palette on the next prompt.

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

Use Up/Down to select, Left/Right to change, Enter to edit or toggle, and Esc to save and close. The menu includes:

- **Appearance**: theme, font family, font size, cursor shape and padding presets.
- **Window**: launch mode (`Window`, `Focus (no tabs)`, `Maximized`, `Maximized focus`, `Fullscreen`), tab visibility, window opacity, wallpaper on/off, custom wallpaper image path, wallpaper opacity, acrylic transparency, scrollbar visibility, initial window size, always on top, animations, copy on select and focus follows mouse.
- **Shell prompt**: welcome banner, username segment, Git branch segment, folder segment, folder style (folder name or full path), clock segment and status segment.
- **Maintenance**: reset all settings to defaults.

Settings live in `%LOCALAPPDATA%\LainTerminal\config.json` and are separate from the repository. You can edit that file directly if you prefer.

### Hiding tabs and chrome

The default launch mode is **focus**: Windows Terminal opens without a title bar or tab row, and the scrollbar is hidden. Press **Ctrl + Alt + F** to toggle focus mode whenever you need the frame or tabs. Press it again, drag the window, and toggle back if you want to move it. In `tcustomice` you can switch the launch mode or choose whether tabs appear when you leave focus mode (by default tabs only appear with two or more tabs open).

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

Both shells show the Git branch in repositories. The status segment shows `$` and switches to `$!` with the failure color when the last command fails. The welcome card appears next to Lain on windows of at least 74 columns and 23 rows. To refresh the card data after changing hardware or Windows version, run `& "$env:LOCALAPPDATA\LainTerminal\card.ps1"`. Card data is stored outside the repository. Git shortcuts accept Git arguments.

## Wallpaper

The installer downloads the [Minecraft cherry grove wallpaper by PLAICraft](https://plaicraft.ai/bg_cherry_grove_frame.png), verifies its SHA-256 and creates a blurred copy with `background.ps1`. The window uses 65% opacity and the blurred wallpaper uses 36% opacity by default. Drag the free area of the transparent top row when the frame is visible to move the window. Ctrl + Alt + F toggles focus mode.

## Roll back

Backups of the original `settings.json` and PowerShell profiles are stored in `%LOCALAPPDATA%\LainTerminal\backup`. Compare the copies before restoring if you have made later edits. Remove the line that loads `LainTerminal\shell.ps1` from each PowerShell profile and delete the `AutoRun` value under `HKCU\Software\Microsoft\Command Processor` only if it points to `LainTerminal\startup.cmd` (or the legacy `inicio.cmd`). Restore `settings.json` into the Windows Terminal settings folder and delete `%LOCALAPPDATA%\LainTerminal`. Fonts can stay installed.

## Fonts

Wired Pixel is derived from [Monocraft Nerd Fonts 4.2.1](https://github.com/IdreesInc/Monocraft/releases/tag/v4.2.1). It includes Powerline separators and a braille character set added for the portraits. SIL OFL 1.1 license in `OFL.txt`.
