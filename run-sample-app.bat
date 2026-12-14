@echo off
chcp 65001 >nul
cd /d "%~dp0"
powershell -ExecutionPolicy Bypass -NoProfile -Command ". .\powershell\env.ps1; .\powershell\run-sample-app.ps1"
pause
