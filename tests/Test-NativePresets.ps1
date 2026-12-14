#Requires -Version 5.1
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$tokens=$null;$errors=$null
[void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'scripts/Set-NativeModPreset.ps1'),[ref]$tokens,[ref]$errors)
if ($errors.Count -gt 0) { throw ($errors | Out-String) }
$p=Get-Content -LiteralPath (Join-Path $root 'profiles/native-mods.json') -Raw | ConvertFrom-Json
if ($p.schemaVersion -ne 1 -or $p.mods.Count -ne 3) { throw 'Invalid native integration profile' }
$dock=@($p.mods | Where-Object component -eq 'Dock')[0]
$exp=@($p.mods | Where-Object component -eq 'Explorer')[0]
$cap=@($p.mods | Where-Object component -eq 'Caption')[0]
if ($dock.id -ne 'macos-style-dock' -or $dock.settings.'dockSize.magnification' -notin (0..100)) { throw 'Invalid dock preset' }
if ($exp.id -ne 'windows-11-file-explorer-styler' -or $exp.settings.theme -ne 'OS26 Liquid Glass') { throw 'Invalid Explorer preset' }
if ($cap.id -ne 'caption-buttons-customizer' -or $cap.builds.Count -ne 1 -or $cap.builds[0] -ne 26200) { throw 'Unsafe caption build gate' }
if ($cap.settings.'buttons.order' -ne 'closeMinMax' -or $cap.settings.'buttonStyle.restartDwmOnUnload' -ne 0) { throw 'Unexpected caption options' }
foreach ($m in $p.mods) { if ($m.builds -contains 19045 -or $m.builds -contains 26300) { throw 'Native Windhawk presets must not target Windows 10 or build 26300' } }
Write-Host 'Native preset syntax and profile checks passed. No live Windhawk installation or desktop changes tested.'
