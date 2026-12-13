@echo off
setlocal
echo WinMacOS development build - not a full release.
echo This installs upstream dependencies only after confirmation.
choice /C YN /M "Install the free dependencies via WinGet"
if errorlevel 2 exit /b 0
powershell.exe -NoLogo -NoProfile -File "%~dp0scripts\Setup-Foundation.ps1" -Install
if errorlevel 1 goto fail
echo Dependencies ready. Read docs\setup.md before applying any native mods.
pause
exit /b 0
:fail
echo Setup stopped. Review the error above. No security settings were changed.
pause
exit /b 1
