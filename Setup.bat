@echo off
setlocal
echo WinMacOS development installer. Use a disposable Windows test VM.
echo No Windows system files will be patched.
choice /C YN /M "Install WinMacOS and the free upstream dependencies"
if errorlevel 2 exit /b 0
powershell.exe -NoLogo -NoProfile -File "%~dp0scripts\Install-WinMacOS.ps1" -InstallDependencies
if errorlevel 1 goto fail
echo Open WinMacOS Settings from the Start menu.
pause
exit /b 0
:fail
echo Setup failed. Review the error above. Upstream packages are not automatically removed.
pause
exit /b 1
