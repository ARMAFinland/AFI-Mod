@echo off
powershell.exe -NoProfile -File "%~dp0generate.ps1"
set "exitCode=%ERRORLEVEL%"
pause
exit /b %exitCode%
