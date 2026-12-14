@echo off
setlocal
echo Close WinMacOS Settings and Companion before continuing.
echo This restores saved appearance when available and removes only the installed WinMacOS app and its shortcuts.
echo Windhawk mods and Seelen settings need separate recovery. Backups and upstream apps are retained.
choice /C YN /M "Restore appearance and remove WinMacOS app"
if errorlevel 2 exit /b 0
rem Move out of the installed app folder before removal.
cd /d "%TEMP%"
powershell.exe -NoLogo -NoProfile -File "%~dp0scripts\Uninstall-WinMacOS.ps1" -RemoveApp
if errorlevel 1 (
  echo Recovery or removal stopped. Review the error above.
  pause
  exit /b 1
)
pause
exit /b 0
