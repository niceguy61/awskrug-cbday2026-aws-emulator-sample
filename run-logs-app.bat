@echo off
chcp 65001 >nul
cd /d "%~dp0"
docker logs -f aws-emulator-sample-app
pause
