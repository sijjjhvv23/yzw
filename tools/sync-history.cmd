@echo off
setlocal
title Yzw History Sync
echo Starting Yzw History Sync...
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0sync-history.ps1" %*
set "result=%errorlevel%"
echo.
if "%result%"=="0" (
    echo Done.
) else (
    echo Sync exited with code %result%.
)
pause
exit /b %result%
