@setlocal EnableDelayedExpansion
@set "lainLine=!cmdcmdline!"
@if not "!lainLine:/c=!"=="!lainLine!" exit /b
@endlocal
@prompt $E[101;30m$S%USERNAME%$S$E[0m$S$G$S
@doskey /macrofile="%~dp0macros.txt"
@doskey gitHelp=type "%~dp0help.txt"
@doskey ttheme=powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0theme.ps1" $*
@doskey tcustomice=powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0customize.ps1" $*
@doskey tcustomize=powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0customize.ps1" $*
@doskey better-terminal=powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0better-terminal.ps1" $*
@cls
@"%~dp0clink\clink_x64.exe" inject --quiet --nolog --profile "%~dp0profile" --scripts "%~dp0scripts"
