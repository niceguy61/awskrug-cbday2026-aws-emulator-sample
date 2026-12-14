@echo off
chcp 65001 >nul
cd /d "%~dp0"
powershell -ExecutionPolicy Bypass -NoProfile -Command ". .\powershell\env.ps1; .\powershell\cleanup.ps1"
pause
