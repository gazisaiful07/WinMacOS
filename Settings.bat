@echo off
setlocal
powershell.exe -NoLogo -NoProfile -STA -File "%~dp0scripts\Open-Settings.ps1"
if errorlevel 1 (
  echo Settings did not start. Review the error above. Execution policy was not changed.
  pause
  exit /b 1
)
exit /b 0
