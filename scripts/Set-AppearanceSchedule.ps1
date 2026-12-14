#Requires -Version 5.1
[CmdletBinding()]
param([ValidateSet('Status','Enable','Disable')][string]$Mode='Status')
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$base=Join-Path $env:LOCALAPPDATA 'WinMacOS'
$app=Join-Path $base 'App'
$taskName='WinMacOS-Appearance'
$description='WinMacOS managed appearance schedule v1'
$existing=Get-ScheduledTask -TaskName $taskName -TaskPath '\' -ErrorAction SilentlyContinue
if ($existing -and $existing.Description -ne $description) { throw 'A task with this name is not owned by WinMacOS.' }
if ($Mode -eq 'Status') {
    [pscustomobject]@{Enabled=[bool]$existing;LightAt='07:00';DarkAt='19:00';NativeAppearanceOnly=$true} | ConvertTo-Json
    return
}
if ($Mode -eq 'Disable') {
    if ($existing) {
        Disable-ScheduledTask -TaskName $taskName -TaskPath '\' | Out-Null
        if ($existing.State -eq 'Running') { Stop-ScheduledTask -TaskName $taskName -TaskPath '\' }
        Unregister-ScheduledTask -TaskName $taskName -TaskPath '\' -Confirm:$false
    }
    return
}
if ($existing) { Write-Host 'Appearance schedule is already registered.'; return }
if (-not (Test-Path -LiteralPath (Join-Path $app '.winmacos-install.json'))) { throw 'Install WinMacOS first; a downloaded source folder is not a persistent schedule target.' }
if (-not (Test-Path -LiteralPath (Join-Path $base 'appearance-backup.clixml'))) { throw 'Apply a Light or Dark theme first to preserve original preferences.' }
$worker=Join-Path $app 'scripts\Sync-Appearance.ps1'
if (-not (Test-Path -LiteralPath $worker -PathType Leaf)) { throw 'Installed appearance worker missing.' }
$user=[Security.Principal.WindowsIdentity]::GetCurrent().Name
$action=New-ScheduledTaskAction -Execute (Join-Path $PSHOME 'powershell.exe') -Argument ('-NoLogo -NoProfile -WindowStyle Hidden -File "'+$worker+'"')
$triggers=@((New-ScheduledTaskTrigger -Daily -At '07:00'),(New-ScheduledTaskTrigger -Daily -At '19:00'),(New-ScheduledTaskTrigger -AtLogOn -User $user))
$principal=New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
$settings=New-ScheduledTaskSettingsSet -MultipleInstances IgnoreNew -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
Register-ScheduledTask -TaskName $taskName -TaskPath '\' -Description $description -Action $action -Trigger $triggers -Principal $principal -Settings $settings | Out-Null
Write-Host 'Automatic Windows appearance registered. Light 07:00; Dark 19:00 local time. No elevation or execution policy bypass.'
