#Requires -Version 5.1
$ErrorActionPreference='Stop'
$backup=Join-Path $env:LOCALAPPDATA 'WinMacOS\appearance-backup.clixml'
# Never create a fresh transaction during background switching.
if (-not (Test-Path -LiteralPath $backup -PathType Leaf)) { return }
$hour=(Get-Date).Hour
$mode=if ($hour -ge 7 -and $hour -lt 19) { 'Light' } else { 'Dark' }
& (Join-Path $PSScriptRoot 'Apply-Appearance.ps1') -Mode $mode
