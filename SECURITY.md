# Security Policy

## Reporting a vulnerability

Please do not open a public issue for security problems. Report them privately with GitHub Security Advisories on `jekooo2814/better-terminal` or contact the maintainer directly.

Include:

- Affected version and Windows / PowerShell / terminal versions
- Clear reproduction steps
- Potential impact and any suggested fix

## Scope and safety notes

- Better Terminal runs PowerShell scripts from `%LOCALAPPDATA%\BetterTerminal` and modifies your Windows Terminal settings, PowerShell profiles, CMD `AutoRun`, WezTerm config and user fonts. Backups are stored in `%LOCALAPPDATA%\BetterTerminal\backup`.
- Custom `stats.txt` `{cmd:...}` widgets execute PowerShell commands you enter yourself. Only add commands you trust.
- The installer downloads pinned font, Clink, Oh My Posh and wallpaper assets over HTTPS and checks hashes for bundled downloads. Review the scripts before running custom forks.
- Never commit tokens, npm credentials, personal paths or private data.
