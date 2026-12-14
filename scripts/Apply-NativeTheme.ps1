#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][ValidateSet('Light','Dark','Restore')][string]$Mode,
    [string]$OriginalTheme
)
$ErrorActionPreference = 'Stop'
$info = & (Join-Path $PSScriptRoot 'Get-Compatibility.ps1') | ConvertFrom-Json
if ($info.CandidateProfile -eq 'unsupported') { throw 'Requires a candidate Windows client build.' }
$base = Join-Path $env:LOCALAPPDATA 'WinMacOS'
$state = Join-Path $base 'original-theme-path.txt'
if ($Mode -eq 'Restore') {
    if (-not (Test-Path -LiteralPath $state)) { throw 'No recorded original theme.' }
    $original = (Get-Content -LiteralPath $state -Raw).Trim()
    if (-not (Test-Path -LiteralPath $original -PathType Leaf)) { throw 'Saved original theme is missing. Restore manually in Windows Personalization.' }
    & (Join-Path $PSScriptRoot 'Apply-Appearance.ps1') -Mode Restore
    Start-Process -FilePath $original
    Write-Host 'Original theme opened. Confirm Windows applied it. Saved reference retained for recovery.'
    return
}
if (-not (Test-Path -LiteralPath $state)) {
    if (-not $OriginalTheme) { throw 'Save your existing theme in Windows Personalization, then pass its .theme file path using -OriginalTheme.' }
    $original = (Resolve-Path -LiteralPath $OriginalTheme).ProviderPath
    if ([IO.Path]::GetExtension($original) -ne '.theme' -or -not (Test-Path -LiteralPath $original -PathType Leaf)) { throw 'Expected a saved original .theme file.' }
    if ($original.StartsWith($base+'\',[StringComparison]::OrdinalIgnoreCase)) { throw 'Choose an original theme outside WinMacOS.' }
    [void](New-Item -ItemType Directory -Path $base -Force)
    Set-Content -LiteralPath $state -Value $original -Encoding Unicode
} else {
    $original = (Get-Content -LiteralPath $state -Raw).Trim()
    if (-not (Test-Path -LiteralPath $original -PathType Leaf)) { throw 'Original theme is missing. No theme changes made.' }
}
& (Join-Path $PSScriptRoot 'New-NativeTheme.ps1')
# Snapshot appearance BEFORE Windows opens the new theme.
& (Join-Path $PSScriptRoot 'Apply-Appearance.ps1') -Mode $Mode
$target = Join-Path $base "NativeTheme\WinMac-$Mode.theme"
Start-Process -FilePath $target
Write-Host 'Native theme opened. Confirm application in Personalization; Windows may override the requested app/system color mode.'
Write-Host 'Restore uses the saved original theme plus the appearance backup. No third-party mods are changed.'
