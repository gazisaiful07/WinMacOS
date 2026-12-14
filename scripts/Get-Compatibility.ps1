#Requires -Version 5.1
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$os = Get-CimInstance Win32_OperatingSystem
$build = [int]$os.BuildNumber
$arch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
. (Join-Path $PSScriptRoot 'Platform.ps1')
$profile = Get-WinMacPlatform -Build $build -Architecture $arch -Client ($os.ProductType -eq 1)
[pscustomobject]@{
    WindowsBuild = $build
    Architecture = $arch
    Client = ($os.ProductType -eq 1)
    CandidateProfile = $profile
    WinGetAvailable = [bool](Get-Command winget.exe -ErrorAction SilentlyContinue)
    WindowsClientValidation = 'pending'
    NativeWindhawkPresets = ($profile -eq 'win11-24h2-25h2-x64')
    ChangesMade = $false
} | ConvertTo-Json
