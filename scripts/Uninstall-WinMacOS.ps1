#Requires -Version 5.1
[CmdletBinding()]
param([switch]$RemoveApp,[switch]$SkipThemeRestore)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$base=Join-Path $env:LOCALAPPDATA 'WinMacOS'
$app=Join-Path $base 'App'
$marker=Join-Path $app '.winmacos-install.json'
$state=Join-Path $base 'original-theme-path.txt'
$appearance=Join-Path $base 'appearance-backup.clixml'
if (-not $SkipThemeRestore) {
    if (Test-Path -LiteralPath (Join-Path $base 'motion-original.txt')) { & (Join-Path $PSScriptRoot 'Set-WindowMotion.ps1') -Mode Restore }
    if (Test-Path -LiteralPath $state -PathType Leaf) {
        & (Join-Path $PSScriptRoot 'Apply-NativeTheme.ps1') -Mode Restore
        Write-Host 'Verify that the original theme is active before removing the app.'
    } elseif (Test-Path -LiteralPath $appearance -PathType Leaf) {
        & (Join-Path $PSScriptRoot 'Apply-Appearance.ps1') -Mode Restore
    } else { Write-Host 'No saved appearance transaction found.' }
}
Write-Host 'For any enabled Windhawk mods, restore their saved presets or disable them in Windhawk; undo Seelen settings using Seelen UI. Upstream dependencies are intentionally not uninstalled.'
Write-Host 'Recovery backups and generated theme assets will be retained.'
if (-not $RemoveApp) { Write-Host 'Recovery only; app files unchanged.'; return }
if (-not (Test-Path -LiteralPath $marker -PathType Leaf)) { throw 'No recognized WinMacOS app installation. Nothing removed.' }
$record=Get-Content -LiteralPath $marker -Raw | ConvertFrom-Json
if ($record.product -ne 'WinMacOS' -or $record.schemaVersion -ne 1) { throw 'Unrecognized installation marker.' }
$programs=[Environment]::GetFolderPath('Programs')
if (-not $programs) { throw 'Start menu directory unavailable.' }
$links=Join-Path $programs 'WinMacOS'
if (Test-Path -LiteralPath $links -PathType Container) {
    $shell=New-Object -ComObject WScript.Shell
    try {
        foreach ($name in @('Settings','Companion','Uninstall')) {
            $path=Join-Path $links "$name.lnk"
            if (Test-Path -LiteralPath $path -PathType Leaf) {
                $shortcut=$shell.CreateShortcut($path)
                if ($shortcut.TargetPath -eq (Join-Path $app "$name.bat")) { Remove-Item -LiteralPath $path -Force }
            }
        }
    } finally { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($shell) }
    if (@(Get-ChildItem -LiteralPath $links -Force).Count -eq 0) { Remove-Item -LiteralPath $links }
}
# Archive, rather than recursively delete, the app; preserve any user-added files.
if ((Get-Item -LiteralPath $app -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Refusing redirected app directory.' }
Set-Location -LiteralPath $base
$archive=Join-Path $base ('RemovedApp-'+[guid]::NewGuid().ToString('N'))
[IO.Directory]::Move($app,$archive)
Write-Host "WinMacOS app deactivated and archived at $archive. Backups and third-party applications retained."
