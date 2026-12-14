#Requires -Version 5.1
[CmdletBinding()]
param([ValidateSet('Preview','Apply','Restore')][string]$Mode='Preview',[switch]$ToolbarOnly,[switch]$ConfirmNoConflict)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'SeelenPreset.ps1')
$info=& (Join-Path $PSScriptRoot 'Get-Compatibility.ps1') | ConvertFrom-Json
if ($info.CandidateProfile -eq 'unsupported') { throw 'Unsupported Windows platform.' }
$path=Join-Path $env:APPDATA 'com.seelen.seelen-ui\settings.json'
$base=Join-Path $env:LOCALAPPDATA 'WinMacOS\Seelen'
$backup=Join-Path $base 'original-settings.json'
$hashFile=Join-Path $base 'applied.sha256'
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw 'Open Seelen UI, complete its first setup and save settings. Expected settings.json was not found.' }
if ($Mode -ne 'Preview') {
    if (Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^(seelen[-_]?ui|seelen[-_]?ui[-_]?service|slu[-_]?service|slu)$' }) { throw 'Exit Seelen UI from its tray before changing settings. No process will be killed.' }
}
if ($Mode -eq 'Restore') {
    if (-not (Test-Path -LiteralPath $backup) -or -not (Test-Path -LiteralPath $hashFile)) { throw 'No complete Seelen settings backup.' }
    $currentHash=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    $originalHash=(Get-FileHash -LiteralPath $backup -Algorithm SHA256).Hash
    if ($currentHash -ne $originalHash -and $currentHash -ne (Get-Content -LiteralPath $hashFile -Raw).Trim()) { throw 'Seelen settings changed after apply; refusing to overwrite newer preferences. Original backup is available for manual review.' }
    $tmp=Join-Path (Split-Path -Parent $path) ('winmac-restore-'+[guid]::NewGuid().ToString('N')+'.tmp')
    try {
        Copy-Item -LiteralPath $backup -Destination $tmp
        [IO.File]::Replace($tmp,$path,$null)
        if ((Get-FileHash -LiteralPath $path).Hash -ne (Get-FileHash -LiteralPath $backup).Hash) { throw 'Restore verification failed.' }
    } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp } }
    $history=Join-Path $base ('history-'+[guid]::NewGuid().ToString('N'))
    [void](New-Item -ItemType Directory -Path $history)
    Move-Item -LiteralPath $backup -Destination $history
    Move-Item -LiteralPath $hashFile -Destination $history
    Write-Host 'Original Seelen settings restored. Historical backup retained. Restart Seelen UI manually.'
    return
}
$beforeHash=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
$new=New-WinMacSeelenPreset ([IO.File]::ReadAllText($path)) -ToolbarOnly:$ToolbarOnly
if ($Mode -eq 'Preview') {
    $parsed=$new | ConvertFrom-Json
    $parsed.byWidget.'@seelen/weg' | ConvertTo-Json -Depth 10
    $parsed.byWidget.'@seelen/fancy-toolbar' | ConvertTo-Json -Depth 10
    Write-Host 'Preview only; no settings written.'
    return
}
if (-not $ConfirmNoConflict) { throw 'Review existing dock mods and confirm there is no second dock before applying.' }
if ((Test-Path -LiteralPath $backup) -or (Test-Path -LiteralPath $hashFile)) { throw 'Existing transaction backup found. Review it before applying another preset.' }
[void](New-Item -ItemType Directory -Path $base -Force)
$tmp=Join-Path (Split-Path -Parent $path) ('winmac-'+[guid]::NewGuid().ToString('N')+'.tmp')
try {
    [IO.File]::WriteAllText($tmp,$new,[Text.UTF8Encoding]::new($false))
    if ((Get-FileHash -LiteralPath $path).Hash -ne $beforeHash) { throw 'Settings changed during preparation. Try again after exiting Seelen.' }
    Copy-Item -LiteralPath $path -Destination $backup
    if ((Get-FileHash -LiteralPath $backup).Hash -ne $beforeHash) { throw 'Backup verification failed.' }
    [IO.File]::WriteAllText($hashFile,(Get-FileHash -LiteralPath $tmp).Hash)
    [IO.File]::Replace($tmp,$path,$null)
    if ((Get-FileHash -LiteralPath $path).Hash -ne (Get-Content -LiteralPath $hashFile -Raw).Trim()) { throw 'Settings write verification failed.' }
    Write-Host 'Dock and toolbar settings saved. Restart Seelen UI manually; select WinMac Glass in its settings.'
} finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp } }
