@echo off
setlocal
powershell.exe -NoLogo -NoProfile -STA -File "%~dp0scripts\Open-Companion.ps1" -Mode Spotlight
if errorlevel 1 (
  echo Desktop Companion failed. Review the error above.
  pause
  exit /b 1
)
exit /b 0
