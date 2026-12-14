#Requires -Version 5.1
[CmdletBinding()]
param([ValidateSet('Status','Enable','Reduce','Restore')][string]$Mode='Status')
$ErrorActionPreference='Stop'
if (-not ('WinMacOS.Motion' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
namespace WinMacOS {
 public static class Motion {
  [StructLayout(LayoutKind.Sequential)] private struct Animation {public uint Size; public int Enabled;}
  [DllImport("user32.dll", SetLastError=true, EntryPoint="SystemParametersInfoW")]
  [return: MarshalAs(UnmanagedType.Bool)] private static extern bool Spi(uint action,uint size,ref Animation value,uint flags);
  public static bool Get() {
   Animation a=new Animation();a.Size=(uint)Marshal.SizeOf(typeof(Animation));
   if(!Spi(0x48,a.Size,ref a,0))throw new Win32Exception(Marshal.GetLastWin32Error());
   return a.Enabled!=0;
  }
  public static void Set(bool enabled) {
   Animation a=new Animation();a.Size=(uint)Marshal.SizeOf(typeof(Animation));a.Enabled=enabled?1:0;
   if(!Spi(0x49,a.Size,ref a,3))throw new Win32Exception(Marshal.GetLastWin32Error());
  }
 }
}
'@
}
if ($Mode -eq 'Status') { [WinMacOS.Motion]::Get(); return }
$info=& (Join-Path $PSScriptRoot 'Get-Compatibility.ps1') | ConvertFrom-Json
if ($info.CandidateProfile -eq 'unsupported') { throw 'Unsupported Windows client.' }
$base=Join-Path $env:LOCALAPPDATA 'WinMacOS'
$backup=Join-Path $base 'motion-original.txt'
if ($Mode -eq 'Restore') {
 if (-not (Test-Path -LiteralPath $backup)) { return }
 $value=(Get-Content -LiteralPath $backup -Raw).Trim()
 if ($value -notin @('True','False')) { throw 'Invalid motion backup.' }
 [WinMacOS.Motion]::Set([bool]::Parse($value))
 if ([WinMacOS.Motion]::Get() -ne [bool]::Parse($value)) { throw 'Restore not verified.' }
 Remove-Item -LiteralPath $backup
 return
}
[void](New-Item -ItemType Directory -Path $base -Force)
if (-not (Test-Path -LiteralPath $backup)) { [IO.File]::WriteAllText($backup,([WinMacOS.Motion]::Get()).ToString()) }
$enabled=$Mode -eq 'Enable'
[WinMacOS.Motion]::Set($enabled)
if ([WinMacOS.Motion]::Get() -ne $enabled) { throw 'Windows did not report requested animation state.' }
Write-Host 'Native Windows minimize/restore animation setting updated. This is not the macOS Genie effect.'
