#Requires -Version 5.1
[CmdletBinding()]
param([switch]$Unload)
$ErrorActionPreference = 'Stop'
$command = Get-Command slu.exe -ErrorAction SilentlyContinue
if (-not $command) { throw 'Seelen UI CLI (slu.exe) is not on PATH. Install and start the official Seelen UI first.' }
$path = Join-Path (Split-Path -Parent $PSScriptRoot) 'themes/seelen/winmac-glass'
$verb = if ($Unload) { 'unload' } else { 'load' }
& $command.Source resource $verb theme $path
if ($LASTEXITCODE -ne 0) { throw "Seelen CLI returned $LASTEXITCODE" }
if (-not $Unload) { Write-Host 'Theme registered for this session. Select WinMac Glass in Seelen settings; permanent installation requires the Seelen settings panel.' }
