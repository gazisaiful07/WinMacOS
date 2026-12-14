#Requires -Version 5.1
[CmdletBinding()]
param([switch]$Install)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Platform.ps1')
$info = & (Join-Path $PSScriptRoot 'Get-Compatibility.ps1') | ConvertFrom-Json
$packages = @(Get-WinMacDependencies $info.CandidateProfile)
if ($info.CandidateProfile -eq 'win11-26h2-x64-limited') {
    Write-Warning 'Build 26300 limited preview: Seelen and PowerToys only. Windhawk native mods are not installed or enabled.'
}
$winget = Get-Command winget.exe -ErrorAction SilentlyContinue
if (-not $winget) { throw 'Microsoft App Installer (WinGet) is required.' }
Write-Host "Detected Windows build $($info.WindowsBuild)."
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
