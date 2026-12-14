@echo off
powershell.exe -NoLogo -NoProfile -STA -File "%~dp0scripts\Open-Finder.ps1"
if errorlevel 1 pause
