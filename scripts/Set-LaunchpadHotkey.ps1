#Requires -Version 5.1
[CmdletBinding()]
param([ValidateSet('Install','Remove')][string]$Mode='Install')
$ErrorActionPreference='Stop'
$app=Join-Path $env:LOCALAPPDATA 'WinMacOS\App\scripts'
$launcher=Join-Path $app 'Open-Launchpad.ps1'
$hotkey=Join-Path $app 'Launchpad-Hotkey.ahk'
$startup=[Environment]::GetFolderPath('Startup')
if (-not $startup) { throw 'Current-user Startup folder unavailable.' }
$link=Join-Path $startup 'WinMacOS Launchpad.lnk'
$arguments='"'+$hotkey+'"'
$shell=New-Object -ComObject WScript.Shell
try {
    if (Test-Path -LiteralPath $link) {
        $existing=$shell.CreateShortcut($link)
        if ($existing.Arguments -ne $arguments -or $existing.TargetPath -notmatch '(?i)\\AutoHotkey(64|32)?\.exe$') {
            throw 'An unrelated Startup shortcut already uses this name. Nothing overwritten.'
        }
    }
    if ($Mode -eq 'Remove') {
        if (Test-Path -LiteralPath $link) { Remove-Item -LiteralPath $link }
        Write-Host 'WinMacOS Startup shortcut removed. Exit Launchpad-Hotkey from the AutoHotkey tray icon to restore normal Win key behavior immediately.'
        return
    }
    if (-not (Test-Path -LiteralPath $launcher -PathType Leaf)) { throw 'Approved fullscreen Launchpad not found. Install it first.' }
    $source=Join-Path $PSScriptRoot 'Launchpad-Hotkey.ahk'
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { throw 'Launchpad-Hotkey.ahk is missing beside this setup script.' }
    $candidates=@()
    foreach ($root in @($env:ProgramFiles,([Environment]::GetEnvironmentVariable('ProgramFiles(x86)')),(Join-Path $env:LOCALAPPDATA 'Programs'))) {
        if ($root) {
            $candidates+=Join-Path $root 'AutoHotkey\v2\AutoHotkey64.exe'
            $candidates+=Join-Path $root 'AutoHotkey\v2\AutoHotkey32.exe'
        }
    }
    $exe=$candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    if (-not $exe) { throw 'AutoHotkey v2 executable not found at its standard installation paths. No shortcut created.' }
    if (([IO.Path]::GetFullPath($source)) -ne ([IO.Path]::GetFullPath($hotkey))) {
        Copy-Item -LiteralPath $source -Destination $hotkey -Force
    }
    Unblock-File -LiteralPath $hotkey
    $shortcut=$shell.CreateShortcut($link)
    $shortcut.TargetPath=$exe
    $shortcut.Arguments=$arguments
    $shortcut.WorkingDirectory=$app
    $shortcut.Description='WinMacOS Launchpad keyboard shortcut'
    $shortcut.Save()
    Start-Process -FilePath $exe -ArgumentList $arguments
    Write-Host 'Shortcut saved and hotkey launch requested. Test Ctrl+Alt+L, then Win, Win+E and Win+R.'
    Write-Host 'To disable, exit the AutoHotkey tray icon and run this setup with -Mode Remove.'
} finally { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($shell) }
