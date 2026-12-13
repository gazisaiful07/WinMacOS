#Requires -Version 5.1
[CmdletBinding()]
param([ValidateSet('Light','Dark','Restore')][string]$Mode = 'Light')
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$os = Get-CimInstance Win32_OperatingSystem
if ($os.ProductType -ne 1 -or [int]$os.BuildNumber -lt 19045) { throw 'Requires Windows 10 22H2 or Windows 11 client.' }
$folder = Join-Path $env:LOCALAPPDATA 'WinMacOS'
$backup = Join-Path $folder 'appearance-backup.clixml'
$regPath = 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$names = @('AppsUseLightTheme','SystemUsesLightTheme','EnableTransparency')
$key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($regPath)
try {
    if ($Mode -eq 'Restore') {
        if (-not (Test-Path -LiteralPath $backup)) { Write-Host 'No saved appearance changes.'; return }
        $entries = @(Import-Clixml -LiteralPath $backup)
        foreach ($name in $names) {
            $entry = @($entries | Where-Object { $_.Name -eq $name })
            if ($entry.Count -ne 1) { throw 'Invalid backup. No further values changed.' }
        }
        foreach ($entry in $entries) {
            if ($names -notcontains $entry.Name) { continue }
            if ($entry.Exists) {
                $key.SetValue($entry.Name,$entry.Value,[Microsoft.Win32.RegistryValueKind]$entry.Kind)
            } else { $key.DeleteValue($entry.Name,$false) }
        }
        Remove-Item -LiteralPath $backup
        Write-Host 'Original personalization values restored. Sign out and back in if needed.'
        return
    }
    if (-not (Test-Path -LiteralPath $backup)) {
        [void](New-Item -ItemType Directory -Path $folder -Force)
        $entries = foreach ($name in $names) {
            $exists = $key.GetValueNames() -contains $name
            [pscustomobject]@{Name=$name;Exists=$exists;Value= $(if ($exists) { $key.GetValue($name,$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) });Kind= $(if ($exists) { [string]$key.GetValueKind($name) })}
        }
        $tmp = "$backup.tmp"
        $entries | Export-Clixml -LiteralPath $tmp
        Move-Item -LiteralPath $tmp -Destination $backup
    }
    $light = if ($Mode -eq 'Light') { 1 } else { 0 }
    try {
        $key.SetValue('AppsUseLightTheme',$light,[Microsoft.Win32.RegistryValueKind]::DWord)
        $key.SetValue('SystemUsesLightTheme',$light,[Microsoft.Win32.RegistryValueKind]::DWord)
        $key.SetValue('EnableTransparency',1,[Microsoft.Win32.RegistryValueKind]::DWord)
    } catch {
        Write-Warning "Appearance update incomplete; run Restore. Backup: $backup"
        throw
    }
    Write-Host "Applied $Mode personalization values. Sign out and back in if needed."
} finally { $key.Dispose() }
