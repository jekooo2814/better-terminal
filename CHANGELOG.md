# Changelog

All notable changes to Better Terminal are documented here.

## v1.2.1`n`n- Renamed npm package to `better-terminal-cli` because npm rejects `better-terminal` as too similar to the existing `better_terminal` package.`n- Updated README, CLI help and contributing docs to use `npx better-terminal-cli` (installed shell command remains `better-terminal`).`n- Normalized repository URL in package.json.`n`n## v1.2.0

- Added dedicated **Oh My Posh settings** TUI for prompt engine, segments, folder style and time/date format.
- Added **Widgets** TUI: weather widget (wttr.in, city or AUTO location), refresh, custom PowerShell command widgets, remove and refresh controls.
- Added universal welcome stat placeholders: environment variables (`%VAR%`, `$env:VAR`, `{env:NAME}`), system/hardware (`{os}`, `{build}`, `{cpu}`, `{ram}`, `{freeram}`, `{disk:C}`, `{uptime}`, `{battery}`, `{threads}`, `{git}`, `{arch}`, `{psversion}`), user/host (`{user}`, `{host}`, `{domain}`, `{home}`, `{temp}`), dates/times with custom formats, `{weather}` and `{cmd:...}`.
- Interactive welcome stats editor is now fully TUI-based and supports up to 8 card stat lines.
- Added boxed TUI system with alternate screen, scrolling, PgUp/PgDn/Home/End and status footer for settings, control center, media, stats, fonts, widgets and Oh My Posh menus.

## v1.1.0

- Added interactive welcome stats editor (`stats.txt` with `Label=Value` lines, Notepad and in-terminal modes, automatic restore).
- Added custom font installer from `.ttf/.otf/.ttc/.otc` file or direct URL with family detection and Windows Terminal/WezTerm/card sync.
- Added `npx better-terminal-cli stats` and `npx better-terminal-cli font` commands.
- Rebuilt menus as TUI with fixed headers/footers and scroll-safe rendering.

## v1.0.0

- Renamed install folder to `%LOCALAPPDATA%\BetterTerminal` with automatic migration from `LainTerminal`.
- Added portable pinned Oh My Posh prompt with time/date and removed clock/date from welcome screen.
- Added welcome media picker: clipboard ASCII, multiline ASCII, file/image (truecolor ANSI half-block), URL download, clear.
- Background picker opens Explorer and supports images, GIFs and video frame extraction.
- Default window mode made movable/resizable with tab shortcuts (Ctrl+T, Ctrl+Shift+T).
- Added npm package `better-terminal`, npx installer/selector, themes, WezTerm sync and English docs.
