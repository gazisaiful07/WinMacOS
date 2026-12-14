#Requires -Version 5.1
[CmdletBinding()]
param([ValidateSet('Preview','Apply','Restore')][string]$Mode='Preview',[string]$CliPath,[switch]$IncludeCaption,[switch]$ConfirmNoConflict,[switch]$ConfirmCaptionRisk)
$ErrorActionPreference='Stop'
$info=& (Join-Path $PSScriptRoot 'Get-Compatibility.ps1') | ConvertFrom-Json
if ($info.WindowsBuild -notin @(26100,26200) -or $info.CandidateProfile -eq 'unsupported') { throw 'Native presets require supported Windows 11 x64. Use Seelen dock on Windows 10.' }
$components=@('Dock','Explorer')
if ($IncludeCaption) {
 if ($info.WindowsBuild -ne 26200) { throw 'Caption preset is limited to build 26200.' }
 $components+= 'Caption'
}
$script=Join-Path $PSScriptRoot 'Set-NativeModPreset.ps1'
$argsMap=@{}
if ($CliPath) { $argsMap.CliPath=$CliPath }
if ($Mode -eq 'Apply') {
 if (-not $ConfirmNoConflict) { throw 'Confirm there is no second dock or conflicting mod.' }
 if ($IncludeCaption -and -not $ConfirmCaptionRisk) { throw 'Caption risk confirmation required.' }
 foreach ($component in $components) { & $script -Component $component -Mode Preview @argsMap }
 $applied=New-Object 'System.Collections.Generic.List[string]'
 try {
  foreach ($component in $components) {
   & $script -Component $component -Mode Apply -ConfirmNoConflict -ConfirmCaptionRisk:$ConfirmCaptionRisk @argsMap
   $applied.Add($component)
  }
 } catch {
  Write-Warning 'Apply stopped. Attempting to restore previously completed components; preserve all backups.'
  for ($i=$applied.Count-1;$i -ge 0;$i--) {
   try { & $script -Component $applied[$i] -Mode Restore @argsMap } catch { Write-Warning $_ }
  }
  throw
 }
} else {
 if ($Mode -eq 'Restore') { [array]::Reverse($components) }
 foreach ($component in $components) { & $script -Component $component -Mode $Mode @argsMap }
}
