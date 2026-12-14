#Requires -Version 5.1
[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
$os=Get-CimInstance Win32_OperatingSystem
$cv=Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$dwmFile=Join-Path $env:windir 'System32\dwm.exe'
$udwmFile=Join-Path $env:windir 'System32\uDWM.dll'
$whRoot='HKLM:\SOFTWARE\Windhawk'
$whMod=Join-Path $whRoot 'Engine\Mods\caption-buttons-customizer'
$mod=Get-ItemProperty -LiteralPath $whMod -ErrorAction SilentlyContinue
$modStatus=if($null -eq $mod){'Not found at standard registry path; check Windhawk UI'}elseif($mod.Disabled -eq 1){'Disabled'}else{'Registry entry found; actual load not proven'}
[pscustomobject]@{
 Build="$($os.BuildNumber).$($cv.UBR)"
 Architecture=$os.OSArchitecture
 DwmVersion=(Get-Item -LiteralPath $dwmFile).VersionInfo.FileVersion
 UDwmVersion=(Get-Item -LiteralPath $udwmFile).VersionInfo.FileVersion
 CaptionMod=$modStatus
 UpstreamTestedBuild='26200.9457 x64'
 LiveLoadVerified=$false
 ChangesMade=$false
} | ConvertTo-Json
