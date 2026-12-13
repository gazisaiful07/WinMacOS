#Requires -Version 5.1
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$os = Get-CimInstance Win32_OperatingSystem
$build = [int]$os.BuildNumber
$arch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
$profile = 'unsupported'
if ($os.ProductType -eq 1 -and $arch -eq 'AMD64') {
    switch ($build) {
        19045 { $profile = 'win10-22h2-x64' }
        26100 { $profile = 'win11-24h2-25h2-x64' }
        26200 { $profile = 'win11-24h2-25h2-x64' }
    }
}
[pscustomobject]@{
    WindowsBuild = $build
    Architecture = $arch
    Client = ($os.ProductType -eq 1)
    CandidateProfile = $profile
    WinGetAvailable = [bool](Get-Command winget.exe -ErrorAction SilentlyContinue)
    WindowsClientValidation = 'pending'
    ChangesMade = $false
} | ConvertTo-Json
