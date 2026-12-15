@setlocal EnableDelayedExpansion
@set "lainLine=!cmdcmdline!"
@if not "!lainLine:/c=!"=="!lainLine!" exit /b
@endlocal
@prompt $E[101;30m$S%USERNAME%$S$E[0m$S$G$S
@doskey gs=git status -sb $*
@doskey gd=git diff $*
@doskey gb=git branch $*
@doskey glog=git log --graph --oneline --decorate -15 $*
@doskey ruta=cd
@doskey ..=cd ..
@doskey ayudaGit=type "%~dp0ayuda.txt"
@cls
@powershell.exe -NoLogo -NoProfile -File "%~dp0banner.ps1"
@"%~dp0clink\clink_x64.exe" inject --quiet --nolog --profile "%~dp0profile" --scripts "%~dp0scripts"
