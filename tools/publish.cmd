@echo off
setlocal
title Yzw Website Publisher
echo Starting Yzw Website Publisher...
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0publish.ps1" %*
set "result=%errorlevel%"
echo.
if "%result%"=="0" (
    echo Done.
) else (
    echo Publish exited with code %result%.
)
pause
exit /b %result%
