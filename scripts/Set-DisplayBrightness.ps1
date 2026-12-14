#Requires -Version 5.1
[CmdletBinding()]
param([ValidateSet('Status','Set')][string]$Mode='Status',[ValidateRange(10,100)][int]$Percent=50)
$ErrorActionPreference='Stop'
$displays=@(Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorBrightness | Where-Object Active)
if ($displays.Count -ne 1) { throw 'Exactly one active WMI brightness-capable display is required. Use Windows display settings for other displays.' }
$display=$displays[0]
if ($Mode -eq 'Status') { [int]$display.CurrentBrightness; return }
$methods=@(Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorBrightnessMethods | Where-Object { $_.Active -and $_.InstanceName -eq $display.InstanceName })
if ($methods.Count -ne 1) { throw 'Brightness control is not available for this display.' }
$result=Invoke-CimMethod -InputObject $methods[0] -MethodName WmiSetBrightness -Arguments @{Timeout=[uint32]1;Brightness=[byte]$Percent}
if ($result.ReturnValue -ne 0) { throw "Brightness API returned $($result.ReturnValue)." }
$updated=@(Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorBrightness | Where-Object { $_.Active -and $_.InstanceName -eq $display.InstanceName })
if ($updated.Count -ne 1) { throw 'Cannot verify updated brightness.' }
[int]$updated[0].CurrentBrightness
