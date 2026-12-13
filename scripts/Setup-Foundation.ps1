#Requires -Version 5.1
[CmdletBinding()]
param([switch]$Install)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$packages = @('Seelen.SeelenUI','RamenSoftware.Windhawk','Microsoft.PowerToys')
$os = Get-CimInstance Win32_OperatingSystem
if ($os.ProductType -ne 1 -or [int]$os.BuildNumber -lt 19045) {
    throw 'Target is Windows 10 22H2 or a Windows 11 client build. Other platforms are unvalidated.'
}
if ($env:PROCESSOR_ARCHITECTURE -ne 'AMD64' -and $env:PROCESSOR_ARCHITEW6432 -ne 'AMD64') {
    throw 'This foundation targets x64; ARM64 is not validated.'
}
$winget = Get-Command winget.exe -ErrorAction SilentlyContinue
if (-not $winget) { throw 'Microsoft App Installer (WinGet) is required.' }
Write-Host "Detected Windows build $($os.BuildNumber)."
Write-Host 'Dependency foundation only; this does not enable mods or apply a theme.'
foreach ($id in $packages) {
    Write-Host "Package: $id"
    if ($Install) {
        & $winget.Source install --id $id --exact --source winget
        $code = $LASTEXITCODE
        if ($code -ne 0) { throw "WinGet returned $code for $id. Review installer output; no automatic removals will be attempted." }
    }
}
if (-not $Install) { Write-Host 'Inspection only. Nothing installed. Use -Install to opt in.' }
