# Contributing to Better Terminal

Thanks for helping improve Better Terminal. It is a Windows-focused PowerShell + Clink Lua + WezTerm project distributed through npm (`npx better-terminal-cli`).

## Ways to help

- Report bugs with Windows version, terminal (Windows Terminal / WezTerm / CMD), theme, and exact steps.
- Suggest features that stay lightweight: no background daemons, no heavy runtime dependencies, native shell prompts.
- Share themes or widget ideas (weather, custom commands, stat placeholders).
- Improve documentation and the TUI wording.

## Local development

Requirements: Windows 10/11, Windows PowerShell 5.1, Git, Node.js 18+, and optionally WezTerm (`winget install wez.wezterm`).

```powershell
git clone https://github.com/jekooo2814/better-terminal
cd better-terminal
.\install.ps1
```

Useful commands:

```powershell
better-terminal        # TUI control center
tcustomice              # full settings TUI
ttheme                  # theme picker
npx better-terminal-cli doctor
```

Runtime files live under `%LOCALAPPDATA%\BetterTerminal`; the installer migrates old `%LOCALAPPDATA%\LainTerminal` folders.

## Testing before a PR

Run these checks from the repository root:

```powershell
# Parse all PowerShell scripts
Get-ChildItem -Filter *.ps1 | ForEach-Object {
  $t = $null; $e = $null
  [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$t, [ref]$e)
  if ($e.Count) { Write-Output "FAIL $($_.Name)"; $e }
}
node --check .\bin\better-terminal.js
npm pack --dry-run
```

Also test the relevant interactive menus in a real terminal (`better-terminal`, `tcustomice`, `ttheme`, `welcome-stats.ps1`, `widgets.ps1`, `omp-settings.ps1`, `font-picker.ps1`, `welcome-media.ps1`) and both PowerShell + CMD prompts.

## Style

- English only for files, comments, command output and UI text.
- Keep PowerShell 5.1 compatible (no `??`, no ternary `?:`, no PS7-only APIs).
- Scripts containing Unicode UI glyphs must be saved as UTF-8 with BOM so Windows PowerShell 5.1 parses them; prefer ASCII + `[char]` codes where possible.
- Prefer native PowerShell and Clink Lua; avoid adding persistent background processes.
- Keep TUI screens responsive: clip long lines, use the shared `tui.ps1` helpers, handle window sizes and scrolling.
- Preserve user data: never overwrite `config.json`, `themes.user.json`, `stats.txt` or backups on update.

## Commits and pull requests

Use conventional commits with clear English messages:

- `feat: ...` new feature
- `fix: ...` bug fix
- `style: ...` visual/theme adjustment
- `docs: ...` documentation
- `refactor: ...` internal restructuring
- `chore: ...` maintenance/release

Keep pull requests focused and describe what changed, why, and how it was tested. Do not include secrets, tokens or machine-specific paths.

## Releases and npm automation

Update `CHANGELOG.md`, bump `package.json` with `npm version patch` (or `minor`/`major`), and push tags with `git push --follow-tags`. The GitHub Actions workflow `.github/workflows/release.yml` publishes tagged versions to npm using OIDC Trusted Publishing (no stored npm token). See [PUBLISHING.md](PUBLISHING.md) for the one-time Trusted Publisher setup on npmjs.com.

## License

By contributing you agree your work is licensed under the MIT License (`LICENSE`). Fonts remain under `OFL.txt`.
