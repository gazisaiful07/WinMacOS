#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
foreach ($file in @('New-NativeTheme.ps1','Apply-NativeTheme.ps1')) {
    $tokens=$null; $errors=$null
    [void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root "scripts/$file"),[ref]$tokens,[ref]$errors)
    if ($errors.Count -gt 0) { throw ($errors | Out-String) }
}
$out = Join-Path ([IO.Path]::GetTempPath()) ('WinMac-native-' + [guid]::NewGuid().ToString('N'))
try {
    & (Join-Path $root 'scripts/New-NativeTheme.ps1') -OutputDirectory $out
    $cursors = @(Get-ChildItem -LiteralPath $out -Filter '*.cur')
    if ($cursors.Count -ne 15) { throw 'Expected 15 cursor roles' }
    foreach ($f in $cursors) {
        $b = [IO.File]::ReadAllBytes($f.FullName)
        if ($b.Length -ne 4286 -or [BitConverter]::ToUInt16($b,2) -ne 2 -or [BitConverter]::ToUInt16($b,4) -ne 1) { throw "Bad CUR container: $f" }
        if ([BitConverter]::ToUInt16($b,10) -ge 32 -or [BitConverter]::ToUInt16($b,12) -ge 32) { throw "Invalid cursor hotspot: $f" }
        if ([BitConverter]::ToUInt32($b,18) -ne 22 -or [BitConverter]::ToUInt32($b,14) -ne ($b.Length-22)) { throw "Invalid CUR data length: $f" }
        if ([BitConverter]::ToUInt32($b,22) -ne 40 -or [BitConverter]::ToInt32($b,30) -ne 64) { throw "Bad cursor DIB: $f" }
    }
    $icons = @(Get-ChildItem -LiteralPath $out -Filter '*.ico')
    if ($icons.Count -ne 6) { throw 'Expected five desktop icons plus folder icon' }
    foreach ($f in $icons) {
        $b = [IO.File]::ReadAllBytes($f.FullName)
        if ([BitConverter]::ToUInt16($b,2) -ne 1 -or [BitConverter]::ToUInt32($b,14) -ne ($b.Length-22) -or $b[22] -ne 137) { throw "Bad ICO: $f" }
    }
    $sounds = @(Get-ChildItem -LiteralPath $out -Filter '*.wav')
    if ($sounds.Count -ne 4) { throw 'Expected four sounds' }
    foreach ($f in $sounds) {
        $b = [IO.File]::ReadAllBytes($f.FullName)
        if ([Text.Encoding]::ASCII.GetString($b,0,4) -ne 'RIFF' -or [Text.Encoding]::ASCII.GetString($b,8,4) -ne 'WAVE') { throw "Bad WAV: $f" }
        if ([BitConverter]::ToInt32($b,4) -ne ($b.Length-8) -or [BitConverter]::ToInt32($b,40) -ne ($b.Length-44)) { throw "Invalid WAV lengths: $f" }
    }
    foreach ($mode in @('Light','Dark')) {
        $theme = Get-Content -LiteralPath (Join-Path $out "WinMac-$mode.theme") -Raw
        foreach ($section in @('[Theme]','[Control Panel\Desktop]','[Control Panel\Cursors]','[VisualStyles]','[MasterThemeSelector]')) {
            if (-not $theme.Contains($section)) { throw "Missing section: $section" }
        }
        foreach ($line in ($theme -split '\r?\n')) {
            if ($line -match '^[^=]+=(.+\.(jpg|ico|cur|wav))(,0)?$') {
                if (-not (Test-Path -LiteralPath $Matches[1] -PathType Leaf)) { throw "Missing theme resource: $line" }
            }
        }
    }
} finally { if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Recurse -Force } }
Write-Host 'Native asset generation and file format checks passed. No desktop changes or visual tests performed.'
