#Requires -Version 5.1
[CmdletBinding()]
param([switch]$InstallDependencies,[switch]$PlanOnly,[switch]$EnableSpotlightHotkey)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$plan=[ordered]@{
    directories=@('scripts','src','ui','profiles','themes','docs')
    files=@('Settings.bat','Companion.bat','Finder.bat','Restore-Appearance.bat','Uninstall.bat','README.md','LICENSE','THIRD-PARTY.md')
    shortcuts=@('Settings','Companion','Finder','Uninstall')
}
if ($PlanOnly) { [pscustomobject]$plan | ConvertTo-Json; return }
$info=& (Join-Path $PSScriptRoot 'Get-Compatibility.ps1') | ConvertFrom-Json
if ($info.CandidateProfile -eq 'unsupported') { throw 'Unsupported Windows build or architecture.' }
$base=Join-Path $env:LOCALAPPDATA 'WinMacOS'
$app=Join-Path $base 'App'
$marker=Join-Path $app '.winmacos-install.json'
$programs=[Environment]::GetFolderPath('Programs')
if (-not $programs) { throw 'Start menu directory unavailable.' }
$links=Join-Path $programs 'WinMacOS'
if ((Test-Path -LiteralPath $app) -or (Test-Path -LiteralPath $links)) { throw 'WinMacOS app or Start menu directory already exists. Review the existing installation; do not overwrite it.' }
foreach ($name in $plan.directories) { if (-not (Test-Path -LiteralPath (Join-Path $root $name) -PathType Container)) { throw "Missing source directory: $name" } }
foreach ($name in $plan.files) { if (-not (Test-Path -LiteralPath (Join-Path $root $name) -PathType Leaf)) { throw "Missing source file: $name" } }
if ($InstallDependencies) {
    & (Join-Path $PSScriptRoot 'Setup-Foundation.ps1') -Install
}
# Re-check after upstream installers, which may take some time.
if ((Test-Path -LiteralPath $app) -or (Test-Path -LiteralPath $links)) { throw 'A WinMacOS installation appeared during dependency setup.' }
[void](New-Item -ItemType Directory -Path $base -Force)
$stage=Join-Path $base ('Stage-'+[guid]::NewGuid().ToString('N'))
$stageOwned=$false
$linksOwned=$false
$appOwned=$false
try {
    [void](New-Item -ItemType Directory -Path $stage)
    $stageOwned=$true
    foreach ($name in ($plan.directories+$plan.files)) {
        Copy-Item -LiteralPath (Join-Path $root $name) -Destination $stage -Recurse
    }
    [pscustomobject]@{schemaVersion=1; product='WinMacOS'; installedUtc=[DateTime]::UtcNow.ToString('o')} |
        ConvertTo-Json | Set-Content -LiteralPath (Join-Path $stage '.winmacos-install.json') -Encoding UTF8
    [IO.Directory]::Move($stage,$app)
    $stageOwned=$false
    $appOwned=$true
    [void](New-Item -ItemType Directory -Path $links)
    $linksOwned=$true
    $shell=New-Object -ComObject WScript.Shell
    try {
        foreach ($name in $plan.shortcuts) {
            $shortcut=$shell.CreateShortcut((Join-Path $links "$name.lnk"))
            $shortcut.TargetPath=Join-Path $app "$name.bat"
            $shortcut.WorkingDirectory=$app
            $shortcut.Description="WinMacOS $name (development)"
            if ($name -eq 'Companion' -and $EnableSpotlightHotkey) { $shortcut.Hotkey='CTRL+ALT+F12' }
            $shortcut.Save()
        }
    } finally { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($shell) }
    Write-Host "WinMacOS application installed at $app."
    Write-Host 'Open Settings from Start. Theme application requires choosing a saved original Windows theme.'
    Write-Host 'Third-party setup, enablement and verification remain separate; no theme was applied.'
} catch {
    if ($linksOwned -and (Test-Path -LiteralPath $links)) { Remove-Item -LiteralPath $links -Recurse -Force }
    if ($appOwned -and (Test-Path -LiteralPath $marker)) { Remove-Item -LiteralPath $app -Recurse -Force }
    if ($stageOwned -and (Test-Path -LiteralPath $stage)) { Remove-Item -LiteralPath $stage -Recurse -Force }
    throw
}
