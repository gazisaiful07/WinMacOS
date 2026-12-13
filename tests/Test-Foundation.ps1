#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$tokens = $null
$errors = $null
[void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'scripts/Setup-Foundation.ps1'),[ref]$tokens,[ref]$errors)
if ($errors.Count -gt 0) { throw ($errors | Out-String) }
$p = Get-Content (Join-Path $root 'profiles/caption-buttons.json') -Raw | ConvertFrom-Json
if ($p.modId -ne 'caption-buttons-customizer') { throw 'Unexpected mod ID' }
if ($p.settings.'buttons.order' -ne 'closeMinMax' -or $p.settings.'buttons.moveButtons' -ne 1) { throw 'Wrong caption layout' }
if ($p.settings.'buttonStyle.style' -ne 'macos') { throw 'Wrong style' }
foreach ($key in @('closeColor','minimizeColor','maximizeColor')) {
    $name = "buttonStyle.$key"
    if ($p.settings.$name -notmatch '^#[0-9A-Fa-f]{6}$') { throw "Invalid color: $name" }
}
Write-Host 'Foundation syntax and profile checks passed. No UI tests performed.'
