$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'scripts/SeelenPreset.ps1')
$fixture=@'
{"unrelated":{"keep":123},"byWidget":{"@seelen/weg":{"enabled":false,"position":"Left","mode":"FullWidth","hideMode":"Never","size":30,"margin":4,"padding":4,"spaceBetweenItems":2,"showWindowTitle":true,"splitWindows":true,"extra":17},"@seelen/fancy-toolbar":{"enabled":false,"position":"Bottom","hideMode":"Always","itemSize":12,"padding":2,"margin":3}}}
'@
$r=New-WinMacSeelenPreset $fixture | ConvertFrom-Json
if (-not $r.byWidget.'@seelen/weg'.enabled -or $r.byWidget.'@seelen/weg'.position -ne 'Bottom' -or $r.byWidget.'@seelen/weg'.mode -ne 'MinContent' -or $r.byWidget.'@seelen/fancy-toolbar'.position -ne 'Top') { throw 'Unexpected layout' }
if ($r.unrelated.keep -ne 123 -or $r.byWidget.'@seelen/weg'.extra -ne 17) { throw 'Unrelated settings lost' }
$r=New-WinMacSeelenPreset $fixture -ToolbarOnly | ConvertFrom-Json
if ($r.byWidget.'@seelen/weg'.enabled) { throw 'Second dock enabled' }
try { New-WinMacSeelenPreset '{}' ; throw 'Invalid schema accepted' } catch { if ($_.Exception.Message -eq 'Invalid schema accepted') { throw } }
$tokens=$null;$errors=$null
[void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'scripts/Set-SeelenDesktop.ps1'),[ref]$tokens,[ref]$errors)
if ($errors.Count) { throw ($errors | Out-String) }
Write-Host 'Seelen preset transformation, unrelated settings and schema checks passed. No live Seelen process tested.'

[void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'scripts/Apply-Desktop.ps1'),[ref]$tokens,[ref]$errors)
if ($errors.Count) { throw ($errors | Out-String) }
