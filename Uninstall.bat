@echo off
setlocal
echo Close WinMacOS Settings and Companion before continuing.
echo This restores saved appearance when available and archives the installed app.
echo Windhawk mods and Seelen settings need separate recovery. Backups and upstream apps are retained.
choice /C YN /M "Restore appearance and deactivate WinMacOS app"
if errorlevel 2 exit /b 0
cd /d "%TEMP%"
powershell.exe -NoLogo -NoProfile -File "%~dp0scripts\Uninstall-WinMacOS.ps1" -RemoveApp
