#Requires -Version 5.1
[CmdletBinding()]
param([ValidateSet('Spotlight','Launchpad','ControlCenter','Notifications')][string]$Mode='Spotlight',[switch]$ValidateOnly)
if ($Mode -eq 'Launchpad' -and -not $ValidateOnly) {
    $launcher=Join-Path $PSScriptRoot 'Open-Launchpad.ps1'
    if (Test-Path -LiteralPath $launcher -PathType Leaf) { & $launcher; return }
}
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') { throw 'Start with Windows PowerShell -STA.' }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
if (-not ('WinMacOS.AudioEndpoint' -as [type])) { Add-Type -Path (Join-Path $root 'src/AudioEndpoint.cs') }
. (Join-Path $PSScriptRoot 'CompanionCatalog.ps1')
$reader=[Xml.XmlReader]::Create((Join-Path $root 'ui/Companion.xaml'))
try { $window=[Windows.Markup.XamlReader]::Load($reader) } finally { $reader.Dispose() }
$c=@{}
foreach ($name in @('Tabs','SearchTab','AppsTab','ControlTab','NotificationTab','Query','SearchCount','Results','OpenSearch','AppQuery','Apps','OpenApp','AudioState','Volume','SetVolume','Mute','RefreshAudio','Wifi','Bluetooth','Display','Sound','Power','Focus','NotificationHint','NotificationSettings','Status','Brightness','BrightnessState','SetBrightness','RefreshBrightness','MotionEnable','MotionReduce','MotionRestore','LockScreen')) {
    $c[$name]=$window.FindName($name)
    if ($null -eq $c[$name]) { throw "Missing companion control $name" }
}
. (Join-Path $PSScriptRoot 'Window-Chrome.ps1')
Add-WinMacWindowChrome $window
if ($ValidateOnly) { Write-Host 'Companion WPF and audio code loaded. No audio changes or app launches.'; return }
$catalog=@(Get-CompanionCatalog)
$build=[int](Get-CimInstance Win32_OperatingSystem).BuildNumber
$c.NotificationHint.Text=if ($build -ge 22000) { 'Press Windows + N to view native notifications.' } else { 'Press Windows + A to view native notifications and quick actions.' }
function Status([string]$Message) { $c.Status.Text=$Message }
function Refresh-Search {
    $results=@(Find-CompanionItems $catalog $c.Query.Text | Select-Object -First 120)
    $c.Results.ItemsSource=$results
    if ($results.Count -gt 0) { $c.Results.SelectedIndex=0 }
    $c.SearchCount.Text="$($results.Count) results (up to 120 shown)"
}
function Refresh-Apps {
    $items=@(Find-CompanionItems $catalog $c.AppQuery.Text -AppsOnly)
    $c.Apps.ItemsSource=$items
    if ($items.Count -gt 0) { $c.Apps.SelectedIndex=0 }
}
function Open-Selection($List) {
    if ($null -eq $List.SelectedItem) { return }
    try { Invoke-CompanionItem $List.SelectedItem; Status 'Open request sent to Windows.' }
    catch { Status $_.Exception.Message }
}
function Update-Audio($Snapshot) {
    $c.Volume.Value=$Snapshot.Percent
    $state=if ($Snapshot.Muted) { 'Muted' } else { 'Unmuted' }
    $c.AudioState.Text="Default output: $($Snapshot.Percent)% | $state"
    $c.SetVolume.IsEnabled=$true
    $c.Mute.IsEnabled=$true
}
function Refresh-Audio {
    try { Update-Audio ([WinMacOS.AudioEndpoint]::Get()) }
    catch {
        $c.AudioState.Text='Audio endpoint unavailable. Open Windows Sound settings or try Refresh.'
        $c.SetVolume.IsEnabled=$false; $c.Mute.IsEnabled=$false
        Status $_.Exception.Message
    }
}
function Open-SystemSettings([string]$Uri) {
    try { Start-Process -FilePath $Uri; Status 'Windows settings requested.' } catch { Status $_.Exception.Message }
}
$c.Query.Add_TextChanged({ Refresh-Search })
$c.AppQuery.Add_TextChanged({ Refresh-Apps })
$c.OpenSearch.Add_Click({ Open-Selection $c.Results })
$c.OpenApp.Add_Click({ Open-Selection $c.Apps })
$c.Results.Add_MouseDoubleClick({ Open-Selection $c.Results })
$c.Apps.Add_MouseDoubleClick({ Open-Selection $c.Apps })
$c.Query.Add_PreviewKeyDown({param($sender,$e) if ($e.Key -eq 'Enter') {Open-Selection $c.Results;$e.Handled=$true} elseif ($e.Key -eq 'Down') {[void]$c.Results.Focus();$e.Handled=$true}})
$c.AppQuery.Add_PreviewKeyDown({param($sender,$e) if ($e.Key -eq 'Enter') {Open-Selection $c.Apps;$e.Handled=$true} elseif ($e.Key -eq 'Down') {[void]$c.Apps.Focus();$e.Handled=$true}})
$c.Results.Add_PreviewKeyDown({param($sender,$e) if ($e.Key -eq 'Enter') {Open-Selection $c.Results;$e.Handled=$true}})
$c.Apps.Add_PreviewKeyDown({param($sender,$e) if ($e.Key -eq 'Enter') {Open-Selection $c.Apps;$e.Handled=$true}})
$c.SetVolume.Add_Click({try {Update-Audio ([WinMacOS.AudioEndpoint]::SetPercent([int]$c.Volume.Value));Status 'Volume updated.'}catch{Status $_.Exception.Message}})
$c.Mute.Add_Click({try {Update-Audio ([WinMacOS.AudioEndpoint]::ToggleMute());Status 'Mute state updated.'}catch{Status $_.Exception.Message}})
$c.RefreshAudio.Add_Click({Refresh-Audio})
$c.Wifi.Add_Click({Open-SystemSettings 'ms-settings:network-wifi'})
$c.Bluetooth.Add_Click({Open-SystemSettings 'ms-settings:bluetooth'})
$c.Display.Add_Click({Open-SystemSettings 'ms-settings:display'})
$c.Sound.Add_Click({Open-SystemSettings 'ms-settings:sound'})
$c.Power.Add_Click({Open-SystemSettings 'ms-settings:powersleep'})
$c.Focus.Add_Click({Open-SystemSettings 'ms-settings:quiethours'})
function Read-Brightness {
    try {
        $value=& (Join-Path $PSScriptRoot 'Set-DisplayBrightness.ps1') -Mode Status
        $c.Brightness.Value=$value
        $c.BrightnessState.Text="Current brightness: $value%"
        $c.SetBrightness.IsEnabled=$true
    } catch { $c.BrightnessState.Text='Direct brightness unavailable on this display.'; $c.SetBrightness.IsEnabled=$false; Status $_.Exception.Message }
}
$c.RefreshBrightness.Add_Click({Read-Brightness})
$c.SetBrightness.Add_Click({
    try {
        $value=& (Join-Path $PSScriptRoot 'Set-DisplayBrightness.ps1') -Mode Set -Percent ([int]$c.Brightness.Value)
        $c.BrightnessState.Text="Reported brightness: $value%"
    } catch {Status $_.Exception.Message}
})
function Change-Motion([string]$Mode) {
    try { & (Join-Path $PSScriptRoot 'Set-WindowMotion.ps1') -Mode $Mode; Status "Native motion operation: $Mode. Check Windows appearance." }
    catch { Status $_.Exception.Message }
}
$c.MotionEnable.Add_Click({Change-Motion 'Enable'})
$c.MotionReduce.Add_Click({Change-Motion 'Reduce'})
$c.MotionRestore.Add_Click({Change-Motion 'Restore'})
$c.LockScreen.Add_Click({Open-SystemSettings 'ms-settings:lockscreen'})
$c.NotificationSettings.Add_Click({Open-SystemSettings 'ms-settings:notifications'})
$window.Add_PreviewKeyDown({param($sender,$e) if ($e.Key -eq 'Escape') {$window.Close();$e.Handled=$true}})
Refresh-Search; Refresh-Apps; Refresh-Audio
switch ($Mode) {
    'Spotlight' {$c.Tabs.SelectedItem=$c.SearchTab; $window.Add_ContentRendered({[void]$c.Query.Focus()})}
    'Launchpad' {$c.Tabs.SelectedItem=$c.AppsTab; $window.Add_ContentRendered({[void]$c.AppQuery.Focus()})}
    'ControlCenter' {$c.Tabs.SelectedItem=$c.ControlTab}
    'Notifications' {$c.Tabs.SelectedItem=$c.NotificationTab}
}
[void]$window.ShowDialog()
