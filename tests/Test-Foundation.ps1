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

[void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'scripts/Get-Compatibility.ps1'),[ref]$tokens,[ref]$errors)
if ($errors.Count -gt 0) { throw ($errors | Out-String) }
$platforms = Get-Content (Join-Path $root 'profiles/platforms.json') -Raw | ConvertFrom-Json
if ($platforms.profiles.Count -ne 2) { throw 'Expected two candidate profiles' }
if (($platforms.profiles | Where-Object { $_.id -like 'win11*' }).dock -ne 'windhawk-macos-style-dock') { throw 'Unexpected Windows 11 dock' }

foreach ($file in @('Apply-Appearance.ps1','Load-SeelenTheme.ps1','Open-NativeMods.ps1','New-Artwork.ps1')) {
    [void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root "scripts/$file"),[ref]$tokens,[ref]$errors)
    if ($errors.Count -gt 0) { throw ($errors | Out-String) }
}
$theme = Get-Content (Join-Path $root 'themes/seelen/winmac-glass/metadata.yml') -Raw
foreach ($id in @('@seelen/fancy-toolbar','@seelen/weg')) {
    if (-not $theme.Contains($id)) { throw "Missing theme target $id" }
}
$out = Join-Path ([IO.Path]::GetTempPath()) ('WinMacOS-test-' + [guid]::NewGuid().ToString('N'))
try {
    & (Join-Path $root 'scripts/New-Artwork.ps1') -OutputDirectory $out
    Add-Type -AssemblyName System.Drawing
    foreach ($mode in @('Light','Dark')) {
        $img = [Drawing.Image]::FromFile((Join-Path $out "Glass-$mode.jpg"))
        try {
            if ($img.Width -ne 3840 -or $img.Height -ne 2160) { throw "Wrong wallpaper dimensions: $mode" }
        } finally { $img.Dispose() }
    }
    $ico = [IO.File]::ReadAllBytes((Join-Path $out 'Folder.ico'))
    if ([BitConverter]::ToUInt16($ico,2) -ne 1 -or [BitConverter]::ToUInt16($ico,4) -ne 1) { throw 'Invalid icon header' }
    if ([BitConverter]::ToUInt32($ico,18) -ne 22 -or [BitConverter]::ToUInt32($ico,14) -ne ($ico.Length - 22)) { throw 'Invalid icon data offset or size' }
    if ($ico[22] -ne 137 -or $ico[23] -ne 80 -or $ico[24] -ne 78 -or $ico[25] -ne 71) { throw 'Missing PNG signature in ICO' }
} finally {
    if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Recurse -Force }
}
Write-Host 'Script syntax and original artwork generation checks complete. Client UI tests still pending.'
