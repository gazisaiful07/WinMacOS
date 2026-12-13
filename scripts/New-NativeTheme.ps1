#Requires -Version 5.1
[CmdletBinding()]
param([string]$OutputDirectory = (Join-Path $env:LOCALAPPDATA 'WinMacOS\NativeTheme'))
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$out = [IO.Path]::GetFullPath($OutputDirectory)
if ($out -match '[\r\n]') { throw 'Invalid output path.' }
[void](New-Item -ItemType Directory -Path $out -Force)
& (Join-Path $PSScriptRoot 'New-Artwork.ps1') -OutputDirectory $out
Add-Type -AssemblyName System.Drawing
if (-not ('WinMacOS.Artwork.NativeAssets' -as [type])) {
    Add-Type -Path (Join-Path $root 'src/NativeAssets.cs') -ReferencedAssemblies 'System.Drawing.dll'
}
[WinMacOS.Artwork.NativeAssets]::Generate($out)
$cursors = @('Arrow','Help','AppStarting','Wait','NWPen','No','SizeNS','SizeWE','Crosshair','IBeam','SizeNWSE','SizeNESW','SizeAll','UpArrow','Hand')
foreach ($mode in @('Light','Dark')) {
    $lines = @('[Theme]', "DisplayName=WinMac Glass $mode", '',
        '[CLSID\{20D04FE0-3AEA-1069-A2D8-08002B30309D}\DefaultIcon]', "DefaultValue=$out\Computer.ico,0", '',
        '[CLSID\{59031A47-3F72-44A7-89C5-5595FE6B30EE}\DefaultIcon]', "DefaultValue=$out\User.ico,0", '',
        '[CLSID\{F02C1A0D-BE21-4350-88B0-7367FC96EF3C}\DefaultIcon]', "DefaultValue=$out\Network.ico,0", '',
        '[CLSID\{645FF040-5081-101B-9F08-00AA002F954E}\DefaultIcon]', "Full=$out\TrashFull.ico,0", "Empty=$out\TrashEmpty.ico,0", '',
        '[Control Panel\Desktop]', "Wallpaper=$out\Glass-$mode.jpg", 'TileWallpaper=0','WallpaperStyle=10','',
        '[Control Panel\Cursors]','DefaultValue=WinMac Glass')
    foreach ($role in $cursors) { $lines += "$role=$out\$role.cur" }
    $events = [ordered]@{'.Default\SystemAsterisk'='Notice';'.Default\SystemExclamation'='Warning';'.Default\SystemHand'='Warning';'.Default\SystemQuestion'='Question';'Explorer\EmptyRecycleBin'='Trash'}
    foreach ($event in $events.Keys) { $lines += @('',"[AppEvents\Schemes\Apps\$event]","DefaultValue=$out\$($events[$event]).wav") }
    $lines += @('','[VisualStyles]','Path=%SystemRoot%\Resources\Themes\Aero\Aero.msstyles','ColorStyle=NormalColor','Size=NormalSize','ColorizationColor=0xFF6FA9E8','Transparency=1','','[MasterThemeSelector]','MTSM=DABJDKT')
    $lines | Set-Content -LiteralPath (Join-Path $out "WinMac-$mode.theme") -Encoding Unicode
}
Write-Host "Native theme files created at $out. Nothing was applied. Save your current Windows theme before opening either file."
