#Requires -Version 5.1
[CmdletBinding()]
param([ValidateSet('Apply','Restore','Preview')][string]$Mode='Preview')
$ErrorActionPreference='Stop'
if (-not [Environment]::Is64BitProcess) { throw 'Use 64-bit Windows PowerShell.' }
$base=Join-Path $env:LOCALAPPDATA 'WinMacOS\ExplorerIcons'
$backup=Join-Path $base 'original.json'
$folder=Join-Path $base 'Folder.ico'
$disk=Join-Path $base 'Drive.ico'
$systemDisk=Join-Path $base 'SystemDrive.ico'
$root='SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer'
$targets=@(
    [pscustomobject]@{Key="$root\Shell Icons";Name='3';Value=$folder},
    [pscustomobject]@{Key="$root\Shell Icons";Name='4';Value=$folder}
)
foreach ($drive in [IO.DriveInfo]::GetDrives()) {
    if ($drive.DriveType -ne [IO.DriveType]::Fixed -or $drive.Name -notmatch '^[A-Z]:\\$') { continue }
    $letter=$drive.Name.Substring(0,1)
    $icon=if (($letter+':') -eq $env:SystemDrive) { $systemDisk } else { $disk }
    $targets += [pscustomobject]@{Key="$root\DriveIcons\$letter\DefaultIcon";Name='';Value=$icon}
}
if ($Mode -eq 'Preview') { $targets | Format-Table -AutoSize; return }
$admin=[Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $admin.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Run 64-bit Windows PowerShell as administrator.' }
[void](New-Item -ItemType Directory -Path $base -Force)
$hklm=[Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine,[Microsoft.Win32.RegistryView]::Registry64)
function Get-Original($item) {
    $key=$hklm.OpenSubKey($item.Key)
    try {
        $exists=$null -ne $key -and $key.GetValueNames() -contains $item.Name
        $kind=if ($exists) { $key.GetValueKind($item.Name).ToString() } else { 'String' }
        if ($exists -and $kind -notin @('String','ExpandString')) { throw "Unexpected original registry value type at $($item.Key); no changes made." }
        [pscustomobject]@{Key=$item.Key;Name=$item.Name;Value=$item.Value;Exists=$exists;Kind=$kind;Original=if ($exists) { $key.GetValue($item.Name,$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) } else { $null }}
    } finally { if ($null -ne $key) { $key.Dispose() } }
}
function Write-IconValue($item) {
    $key=$hklm.CreateSubKey($item.Key)
    try { $key.SetValue([string]$item.Name,[string]$item.Value,[Microsoft.Win32.RegistryValueKind]::String) }
    finally { $key.Dispose() }
}
function Restore-Value($item) {
    $key=$hklm.OpenSubKey([string]$item.Key,$true)
    if ($null -eq $key) {
        if ($item.Exists) { throw "Original key missing: $($item.Key)" }
        return
    }
    try {
        if ($key.GetValue([string]$item.Name,$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) -ne [string]$item.Value) { return }
        if ($item.Exists) { $key.SetValue([string]$item.Name,[string]$item.Original,[Microsoft.Win32.RegistryValueKind]$item.Kind) }
        else { $key.DeleteValue([string]$item.Name,$false) }
    } finally { $key.Dispose() }
}
function Refresh-Icons {
    if (-not ('WinMacOS.IconNotify' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
namespace WinMacOS {
 public static class IconNotify {
  [DllImport("shell32.dll")] public static extern void SHChangeNotify(uint e,uint f,IntPtr a,IntPtr b);
 }
}
'@
    }
    [WinMacOS.IconNotify]::SHChangeNotify(0x08000000,0,[IntPtr]::Zero,[IntPtr]::Zero)
}
function New-Icon([string]$Path,[string]$Kind) {
    $bmp=[Drawing.Bitmap]::new(256,256,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g=[Drawing.Graphics]::FromImage($bmp)
    function Fill-Round([int]$X,[int]$Y,[int]$W,[int]$H,[int]$R,[string]$A,[string]$B) {
        $shape=[Drawing.Drawing2D.GraphicsPath]::new()
        $brush=[Drawing.Drawing2D.LinearGradientBrush]::new([Drawing.Rectangle]::new($X,$Y,$W,$H),[Drawing.ColorTranslator]::FromHtml($A),[Drawing.ColorTranslator]::FromHtml($B),[single]90)
        try {
            $d=$R*2
            $shape.AddArc($X,$Y,$d,$d,180,90)
            $shape.AddArc(($X+$W-$d),$Y,$d,$d,270,90)
            $shape.AddArc(($X+$W-$d),($Y+$H-$d),$d,$d,0,90)
            $shape.AddArc($X,($Y+$H-$d),$d,$d,90,90)
            $shape.CloseFigure()
            $g.FillPath($brush,$shape)
        } finally { $shape.Dispose(); $brush.Dispose() }
    }
    try {
        $g.SmoothingMode=[Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $g.Clear([Drawing.Color]::Transparent)
        if ($Kind -eq 'Folder') {
            Fill-Round 15 45 105 57 16 '#83CFFF' '#368ED9'
            Fill-Round 15 68 226 152 18 '#6FC3FC' '#267DC9'
            Fill-Round 15 82 226 138 18 '#B3E6FF' '#429CE5'
        } else {
            Fill-Round 22 45 212 175 25 '#9BA8B4' '#465565'
            Fill-Round 22 42 212 151 25 '#F3F7FA' '#A7B4C1'
            Fill-Round 38 157 180 17 8 '#A0ACB8' '#657687'
            Fill-Round 181 201 20 8 4 '#87F5AA' '#3AB86A'
            if ($Kind -eq 'System') { Fill-Round 96 82 64 54 15 '#86CFFF' '#358DDC' }
        }
        $memory=[IO.MemoryStream]::new()
        try {
            $bmp.Save($memory,[Drawing.Imaging.ImageFormat]::Png)
            $bytes=$memory.ToArray()
            $writer=[IO.BinaryWriter]::new([IO.File]::Create($Path))
            try {
                $writer.Write([uint16]0);$writer.Write([uint16]1);$writer.Write([uint16]1)
                $writer.Write([byte]0);$writer.Write([byte]0);$writer.Write([byte]0);$writer.Write([byte]0)
                $writer.Write([uint16]1);$writer.Write([uint16]32)
                $writer.Write([uint32]$bytes.Length);$writer.Write([uint32]22);$writer.Write([byte[]]$bytes)
            } finally { $writer.Dispose() }
        } finally { $memory.Dispose() }
    } finally { $g.Dispose();$bmp.Dispose() }
}
try {
    if ($Mode -eq 'Restore') {
        if (-not (Test-Path -LiteralPath $backup)) { throw 'No icon backup found.' }
        $saved=@(Get-Content -LiteralPath $backup -Raw | ConvertFrom-Json)
        foreach ($item in $saved) { Restore-Value $item }
        Move-Item -LiteralPath $backup -Destination (Join-Path $base ('restored-'+[guid]::NewGuid().ToString('N')+'.json'))
        Refresh-Icons
        Write-Host 'Original icon values restored where the WinMacOS value was still active.'
        return
    }
    if (Test-Path -LiteralPath $backup) { throw 'An icon backup already exists. Restore it before applying again.' }
    $saved=@(foreach ($item in $targets) { Get-Original $item })
    Add-Type -AssemblyName System.Drawing
    New-Icon $folder Folder
    New-Icon $disk Drive
    New-Icon $systemDisk System
    ConvertTo-Json -InputObject $saved -Depth 4 | Set-Content -LiteralPath $backup -Encoding UTF8
    try { foreach ($item in $saved) { Write-IconValue $item } }
    catch { foreach ($item in $saved) { Restore-Value $item }; throw }
    Refresh-Icons
    Write-Host 'Icon overrides applied. Sign out and in if old icons remain cached. Folder thumbnails, special folders and drive overlays may retain Windows artwork.'
} finally { $hklm.Dispose() }
