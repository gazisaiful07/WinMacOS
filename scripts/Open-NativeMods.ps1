#Requires -Version 5.1
[CmdletBinding()]
param([ValidateSet('Dock','Explorer','Caption')][string]$Component = 'Dock')
$ErrorActionPreference = 'Stop'
$os = Get-CimInstance Win32_OperatingSystem
$build = [int]$os.BuildNumber
if ($os.ProductType -ne 1 -or $build -notin @(26100,26200)) { throw 'Native mod guide is limited to Windows 11 24H2/25H2. Use Seelen for Windows 10.' }
if ($Component -eq 'Caption' -and $build -ne 26200) { throw 'Caption mod upstream tested only on Windows 11 25H2 x64; do not enable on this build.' }
$urls = @{Dock='https://windhawk.net/mods/macos-style-dock';Explorer='https://windhawk.net/mods/windows-11-file-explorer-styler';Caption='https://windhawk.net/mods/caption-buttons-customizer'}
Write-Host 'Review upstream requirements. This script only opens the documentation and does not enable any hooks.'
Start-Process $urls[$Component]
