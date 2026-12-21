@echo off
if not exist "%~dp0uninstall.ps1" (
  echo Please extract the whole zip first, then run this again.
  pause
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0uninstall.ps1"
pause
