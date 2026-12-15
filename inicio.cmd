@setlocal EnableDelayedExpansion
@set "lainLine=!cmdcmdline!"
@if not "!lainLine:/c=!"=="!lainLine!" exit /b
@endlocal
@prompt $E[48;2;100;66;160;97m$S%USERNAME%$S$E[0m$E[38;2;255;140;206m$S/$S$E[96m$G$G$E[0m$S
@doskey gs=git status -sb $*
@doskey gd=git diff $*
@doskey gb=git branch $*
@doskey glog=git log --graph --oneline --decorate -15 $*
@doskey ruta=cd
@doskey ..=cd ..
@doskey ayudaGit=type "%~dp0ayuda.txt"
@cls
@type "%~dp0lain.txt"
@echo.
