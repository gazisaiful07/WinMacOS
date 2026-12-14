#Requires -Version 5.1
[CmdletBinding()]
param([ValidateSet('Light','Dark','Restore','Status')][string]$Mode='Status',[string]$OriginalTheme,[switch]$ConfirmNoConflict)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$info=& (Join-Path $PSScriptRoot 'Get-Compatibility.ps1') | ConvertFrom-Json
if ($info.CandidateProfile -eq 'unsupported') { throw 'Unsupported Windows client.' }
$base=Join-Path $env:LOCALAPPDATA 'WinMacOS'
$themeState=Join-Path $base 'original-theme-path.txt'
$appearanceBackup=Join-Path $base 'appearance-backup.clixml'
$layoutBackup=Join-Path $base 'Seelen\original-settings.json'
$layoutHash=Join-Path $base 'Seelen\applied.sha256'
$layoutScript=Join-Path $PSScriptRoot 'Set-SeelenDesktop.ps1'
$appearanceScript=Join-Path $PSScriptRoot 'Apply-NativeTheme.ps1'
$seelenPath=Join-Path $env:APPDATA 'com.seelen.seelen-ui\settings.json'
if ($Mode -eq 'Status') {
 [pscustomobject]@{Build=$info.WindowsBuild;Profile=$info.CandidateProfile;OriginalThemeRecorded=(Test-Path -LiteralPath $themeState);AppearanceBackup=(Test-Path -LiteralPath $appearanceBackup);SeelenSettings=(Test-Path -LiteralPath $seelenPath);SeelenBackup=(Test-Path -LiteralPath $layoutBackup);NativeModsAvailable=$info.NativeWindhawkPresets;ClientValidation='pending'} | ConvertTo-Json
 return
}
if ($Mode -eq 'Restore') {
 & (Join-Path $PSScriptRoot 'Set-AppearanceSchedule.ps1') -Mode Disable
 $failures=New-Object 'System.Collections.Generic.List[string]'
 if (Test-Path -LiteralPath $layoutBackup) {
    try { & $layoutScript -Mode Restore } catch { $failures.Add("Layout: $($_.Exception.Message)") }
 }
 try {
   if (Test-Path -LiteralPath $themeState) { & $appearanceScript -Mode Restore }
   elseif (Test-Path -LiteralPath $appearanceBackup) { & (Join-Path $PSScriptRoot 'Apply-Appearance.ps1') -Mode Restore }
 } catch { $failures.Add("Appearance: $($_.Exception.Message)") }
 try {
   if (Test-Path -LiteralPath (Join-Path $base 'motion-original.txt')) { & (Join-Path $PSScriptRoot 'Set-WindowMotion.ps1') -Mode Restore }
 } catch { $failures.Add("Motion: $($_.Exception.Message)") }
 if ($failures.Count) { throw ($failures -join [Environment]::NewLine) }
 Write-Host 'Supported desktop settings restored or submitted to Windows. Restart Seelen and confirm the original appearance. Native mods require separate recovery.'
 return
}
if (-not $ConfirmNoConflict) { throw 'Confirm that Seelen is closed and no other dock or conflicting mod is enabled.' }
if (Test-Path -LiteralPath $themeState) { $OriginalTheme=(Get-Content -LiteralPath $themeState -Raw).Trim() }
if (-not $OriginalTheme -or -not (Test-Path -LiteralPath $OriginalTheme -PathType Leaf) -or [IO.Path]::GetExtension($OriginalTheme) -ne '.theme') { throw 'Select an existing saved original Windows theme first.' }
if (Test-Path -LiteralPath $layoutBackup) { throw 'Existing Seelen layout transaction. Restore/review it before starting another combined apply; use Light/Dark controls to change color only.' }
# Preflight the schema before touching Windows appearance.
& $layoutScript -Mode Preview -ToolbarOnly:$info.NativeWindhawkPresets
$layoutApplied=$false
try {
 & $layoutScript -Mode Apply -ToolbarOnly:$info.NativeWindhawkPresets -ConfirmNoConflict
 $layoutApplied=$true
 & $appearanceScript -Mode $Mode -OriginalTheme $OriginalTheme
 Write-Host 'Desktop preset saved and native theme submitted. Restart Seelen, load/select WinMac Glass, and verify the result. No native mods were enabled.'
} catch {
 if ($layoutApplied -or ((Test-Path -LiteralPath $layoutBackup) -and (Test-Path -LiteralPath $layoutHash))) {
   try { & $layoutScript -Mode Restore } catch { Write-Warning "Layout rollback incomplete: $_" }
 }
 if (Test-Path -LiteralPath $appearanceBackup) {
   try { & $appearanceScript -Mode Restore } catch { Write-Warning "Appearance rollback incomplete: $_" }
 }
 throw
}
