@echo off
chcp 65001 >nul
cd /d "%~dp0"
powershell -ExecutionPolicy Bypass -NoProfile -Command ". .\powershell\env.ps1; .\powershell\check.ps1; if ($LASTEXITCODE -eq 0) { .\powershell\run-demo.ps1 }"
pause
