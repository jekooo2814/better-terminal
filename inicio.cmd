@setlocal EnableDelayedExpansion
@set "lainLine=!cmdcmdline!"
@if not "!lainLine:/c=!"=="!lainLine!" exit /b
@endlocal
@prompt $E[101;30m$S%USERNAME%$S$E[0m$S$G$S
@doskey /macrofile="%~dp0macros.txt"
@doskey ayudaGit=type "%~dp0ayuda.txt"
@cls
@"%~dp0clink\clink_x64.exe" inject --quiet --nolog --profile "%~dp0profile" --scripts "%~dp0scripts"
