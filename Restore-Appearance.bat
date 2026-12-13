@echo off
powershell.exe -NoLogo -NoProfile -File "%~dp0scripts\Apply-Appearance.ps1" -Mode Restore
if errorlevel 1 echo Restore did not complete. Keep your backup and review the error.
pause
