@echo off
setlocal
echo WinMacOS development installer. Use a disposable Windows test VM.
echo No Windows system files will be patched.
choice /C YN /M "Install WinMacOS and the free upstream dependencies"
if errorlevel 2 exit /b 0
set "WM_HOTKEY="
choice /C YN /M "Add Ctrl+Alt+F12 Spotlight shortcut (choose No if already in use)"
if errorlevel 2 goto install
set "WM_HOTKEY=-EnableSpotlightHotkey"
:install
powershell.exe -NoLogo -NoProfile -File "%~dp0scripts\Install-WinMacOS.ps1" -InstallDependencies %WM_HOTKEY%
if errorlevel 1 goto fail
echo Opening WinMacOS Settings. Save your original Windows theme before applying changes.
start "" "%LOCALAPPDATA%\WinMacOS\App\Settings.bat"
pause
exit /b 0
:fail
echo Setup failed. Review the error above. Upstream packages are not automatically removed.
pause
exit /b 1
