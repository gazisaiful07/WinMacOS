#Requires -Version 5.1
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
foreach ($file in @('Install-WinMacOS.ps1','Uninstall-WinMacOS.ps1')) {
    $tokens=$null;$errors=$null
    [void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root "scripts/$file"),[ref]$tokens,[ref]$errors)
    if ($errors.Count) { throw ($errors | Out-String) }
}
$p=& (Join-Path $root 'scripts/Install-WinMacOS.ps1') -PlanOnly | ConvertFrom-Json
foreach ($dir in $p.directories) { if (-not (Test-Path -LiteralPath (Join-Path $root $dir) -PathType Container)) { throw "Missing directory $dir" } }
foreach ($file in $p.files) { if (-not (Test-Path -LiteralPath (Join-Path $root $file) -PathType Leaf)) { throw "Missing file $file" } }
foreach ($name in $p.shortcuts) { if ($p.files -notcontains "$name.bat") { throw "Missing shortcut target $name" } }
Write-Host 'Installer syntax and deployment manifest checks passed. No live install or rollback executed.'
