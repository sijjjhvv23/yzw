@echo off
setlocal
title PNG to JPG
echo Starting PNG to JPG...
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0png-to-jpg.ps1" %*
set "result=%errorlevel%"
if not "%result%"=="0" (
    echo Conversion tool exited with error %result%.
    pause
)
exit /b %result%
