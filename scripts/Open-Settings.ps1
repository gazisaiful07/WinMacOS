#Requires -Version 5.1
[CmdletBinding()]
param([switch]$ValidateOnly)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') { throw 'Start this panel with Windows PowerShell -STA.' }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
$xaml = Join-Path $root 'ui/Settings.xaml'
$reader = [System.Xml.XmlReader]::Create($xaml)
try { $window = [Windows.Markup.XamlReader]::Load($reader) } finally { $reader.Dispose() }
$controlNames = @('Platform','Actions','OriginalPath','Status','SaveTheme','ChooseOriginal','Light','Dark','Restore','Dependencies','SeelenLoad','SeelenUnload','Dock','Explorer','Caption','Guide','Repository','Finder','Spotlight','Launchpad','ControlCenter','Notifications','LayoutPreview','LayoutApply','LayoutRestore','DesktopLight','DesktopDark','DesktopRestore','AutoAppearance','StopAppearance')
$controls = @{}
foreach ($name in $controlNames) {
    $controls[$name] = $window.FindName($name)
    if ($null -eq $controls[$name]) { throw "Missing UI control: $name" }
}
. (Join-Path $PSScriptRoot 'Window-Chrome.ps1')
Add-WinMacWindowChrome $window
if ($ValidateOnly) { Write-Host 'WPF XAML loaded and named controls verified. No window shown or changes made.'; return }
$info = & (Join-Path $PSScriptRoot 'Get-Compatibility.ps1') | ConvertFrom-Json
$supported = $info.CandidateProfile -ne 'unsupported'
$controls.Platform.Text = "Windows build $($info.WindowsBuild) | $($info.Architecture) | $($info.CandidateProfile) | Client testing pending"
$script:original = ''
$statePath = Join-Path $env:LOCALAPPDATA 'WinMacOS\original-theme-path.txt'
$script:job = $null
$script:jobLabel = ''
function Set-ActionState {
    $idle = $null -eq $script:job
    foreach ($name in @('Light','Dark','Restore','Dependencies','SeelenLoad','SeelenUnload','Dock','Explorer','Caption','ChooseOriginal','Spotlight','Launchpad','ControlCenter','Notifications','LayoutPreview','LayoutApply','LayoutRestore','DesktopLight','DesktopDark','DesktopRestore','AutoAppearance','StopAppearance')) {
        $controls[$name].IsEnabled = $idle -and $supported
    }
    $controls.Dependencies.IsEnabled = $idle -and $supported -and $info.WinGetAvailable
    foreach ($name in @('Dock','Explorer')) { $controls[$name].IsEnabled = $idle -and $supported -and ($info.WindowsBuild -in @(26100,26200)) }
    $controls.Caption.IsEnabled = $idle -and $supported -and ($info.WindowsBuild -eq 26200)
    $hasOriginal = $script:original -and (Test-Path -LiteralPath $script:original -PathType Leaf)
    $controls.Light.IsEnabled = $idle -and $supported -and $hasOriginal
    $controls.Dark.IsEnabled = $idle -and $supported -and $hasOriginal
    $controls.DesktopLight.IsEnabled = $idle -and $supported -and $hasOriginal
    $controls.DesktopDark.IsEnabled = $idle -and $supported -and $hasOriginal
    $controls.Restore.IsEnabled = $idle -and $supported -and (Test-Path -LiteralPath $statePath -PathType Leaf)
}
function Set-Status([string]$Text) { $controls.Status.Text = $Text }
function Read-Original {
    if (Test-Path -LiteralPath $statePath -PathType Leaf) {
        $script:original = (Get-Content -LiteralPath $statePath -Raw).Trim()
        $controls.ChooseOriginal.Content = 'Original theme recorded'
    }
    $controls.OriginalPath.Text = if ($script:original) { $script:original } else { 'No original theme selected.' }
    Set-ActionState
    if (Test-Path -LiteralPath $statePath -PathType Leaf) { $controls.ChooseOriginal.IsEnabled = $false }
}
function Start-Task([string]$File,[string[]]$Arguments,[string]$Label) {
    if ($null -ne $script:job) { return }
    if (-not $supported) { Set-Status 'This Windows build is not a candidate target.'; return }
    try {
        $path = Join-Path $PSScriptRoot $File
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing script: $File" }
        $all = @('-NoLogo','-NoProfile','-STA','-File',$path) + $Arguments
        # All arguments are fixed tokens or a .theme file path selected via the OS dialog.
        # A Windows filename cannot contain a quote; reject unexpected quoting and trailing slashes.
        foreach ($arg in $all) { if ($arg.Contains('"') -or $arg.EndsWith('\')) { throw 'Invalid process argument.' } }
        $psi = New-Object Diagnostics.ProcessStartInfo
        $psi.FileName = Join-Path $PSHOME 'powershell.exe'
        $psi.Arguments = (($all | ForEach-Object { '"' + $_ + '"' }) -join ' ')
        $psi.WorkingDirectory = $root
        $psi.UseShellExecute = $true
        $script:job = [Diagnostics.Process]::Start($psi)
        if ($null -eq $script:job) { throw 'Unable to start worker.' }
        $script:jobLabel = $Label
        Set-Status "$Label started in a separate PowerShell process. Follow any prompts there."
        Set-ActionState
    } catch { Set-Status $_.Exception.Message; Read-Original }
}
function Confirm-Task([string]$Text) {
    return [Windows.MessageBox]::Show($window,$Text,'WinMacOS development build',[Windows.MessageBoxButton]::YesNo,[Windows.MessageBoxImage]::Warning) -eq [Windows.MessageBoxResult]::Yes
}
$controls.SaveTheme.Add_Click({ try { Start-Process 'ms-settings:themes' } catch { Set-Status $_.Exception.Message } })
$controls.ChooseOriginal.Add_Click({
    if (Test-Path -LiteralPath $statePath -PathType Leaf) { Read-Original; return }
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Filter = 'Windows theme (*.theme)|*.theme'
    $dlg.CheckFileExists = $true
    $dir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Themes'
    if (Test-Path -LiteralPath $dir) { $dlg.InitialDirectory = $dir }
    if ($dlg.ShowDialog($window) -eq $true) {
        $script:original = $dlg.FileName
        Read-Original
    }
})
$controls.Light.Add_Click({ if (Confirm-Task 'Open the Light theme and back up the supported appearance values? Use a test VM.') { Start-Task 'Apply-NativeTheme.ps1' @('-Mode','Light','-OriginalTheme',$script:original) 'Apply Light' } })
$controls.Dark.Add_Click({ if (Confirm-Task 'Open the Dark theme and back up the supported appearance values? Use a test VM.') { Start-Task 'Apply-NativeTheme.ps1' @('-Mode','Dark','-OriginalTheme',$script:original) 'Apply Dark' } })
$controls.Restore.Add_Click({ if (Confirm-Task 'Open the saved original theme and restore the backed-up appearance values?') { Start-Task 'Apply-NativeTheme.ps1' @('-Mode','Restore') 'Restore theme' } })
$controls.Dependencies.Add_Click({
    $prompt = if ($info.CandidateProfile -eq 'win11-26h2-x64-limited') { 'Install Seelen UI and PowerToys through WinGet? Native Windhawk mods remain unavailable on build 26300.' } else { 'Install Seelen UI, Windhawk and PowerToys through WinGet? Upstream installers may request approval or elevation.' }
    if (Confirm-Task $prompt) { Start-Task 'Setup-Foundation.ps1' @('-Install') 'Dependency setup' } })
$controls.AutoAppearance.Add_Click({
    if (Confirm-Task 'Enable a current-user scheduled task for Windows light/dark preferences at 7 AM, 7 PM and sign-in? Apply an appearance first.') {
        Start-Task 'Set-AppearanceSchedule.ps1' @('-Mode','Enable') 'Enable auto appearance'
    }
})
$controls.StopAppearance.Add_Click({ Start-Task 'Set-AppearanceSchedule.ps1' @('-Mode','Disable') 'Stop auto appearance' })
$controls.DesktopLight.Add_Click({
    if (Confirm-Task 'Exit Seelen and confirm no conflicting dock is enabled. Apply the native Light theme and Seelen layout together?') {
        Start-Task 'Apply-Desktop.ps1' @('-Mode','Light','-OriginalTheme',$script:original,'-ConfirmNoConflict') 'Apply desktop Light'
    }
})
$controls.DesktopDark.Add_Click({
    if (Confirm-Task 'Exit Seelen and confirm no conflicting dock is enabled. Apply the native Dark theme and Seelen layout together?') {
        Start-Task 'Apply-Desktop.ps1' @('-Mode','Dark','-OriginalTheme',$script:original,'-ConfirmNoConflict') 'Apply desktop Dark'
    }
})
$controls.DesktopRestore.Add_Click({
    if (Confirm-Task 'Exit Seelen first. Restore supported desktop preferences from the saved backups?') {
        Start-Task 'Apply-Desktop.ps1' @('-Mode','Restore') 'Restore desktop'
    }
})
$controls.LayoutPreview.Add_Click({
    $layoutArgs=@('-Mode','Preview')
    if ($info.NativeWindhawkPresets) { $layoutArgs+='-ToolbarOnly' }
    Start-Task 'Set-SeelenDesktop.ps1' $layoutArgs 'Preview layout'
})
$controls.LayoutApply.Add_Click({
    if (Confirm-Task 'Exit Seelen from its tray and ensure no conflicting dock is running. Apply the desktop layout with backup?') {
        $layoutArgs=@('-Mode','Apply','-ConfirmNoConflict')
        if ($info.NativeWindhawkPresets) { $layoutArgs+='-ToolbarOnly' }
        Start-Task 'Set-SeelenDesktop.ps1' $layoutArgs 'Apply desktop layout'
    }
})
$controls.LayoutRestore.Add_Click({
    if (Confirm-Task 'Exit Seelen first. Restore the original layout if the settings file has not changed?') {
        Start-Task 'Set-SeelenDesktop.ps1' @('-Mode','Restore') 'Restore desktop layout'
    }
})
$controls.SeelenLoad.Add_Click({ Start-Task 'Load-SeelenTheme.ps1' @() 'Load session theme' })
$controls.SeelenUnload.Add_Click({ Start-Task 'Load-SeelenTheme.ps1' @('-Unload') 'Unload session theme' })
$controls.Dock.Add_Click({ Start-Task 'Open-NativeMods.ps1' @('-Component','Dock') 'Open Dock guide' })
$controls.Explorer.Add_Click({ Start-Task 'Open-NativeMods.ps1' @('-Component','Explorer') 'Open Explorer guide' })
$controls.Caption.Add_Click({ Start-Task 'Open-NativeMods.ps1' @('-Component','Caption') 'Open caption guide' })
$controls.Finder.Add_Click({ Start-Task 'Open-Finder.ps1' @() 'WinMac Finder' })
$controls.Spotlight.Add_Click({ Start-Task 'Open-Companion.ps1' @('-Mode','Spotlight') 'Spotlight' })
$controls.Launchpad.Add_Click({ Start-Task 'Open-Companion.ps1' @('-Mode','Launchpad') 'Launchpad' })
$controls.ControlCenter.Add_Click({ Start-Task 'Open-Companion.ps1' @('-Mode','ControlCenter') 'Control Center' })
$controls.Notifications.Add_Click({ Start-Task 'Open-Companion.ps1' @('-Mode','Notifications') 'Notifications' })
$controls.Guide.Add_Click({ try { Start-Process notepad.exe -ArgumentList ('"' + (Join-Path $root 'docs/setup.md') + '"') } catch { Set-Status $_.Exception.Message } })
$controls.Repository.Add_Click({ try { Start-Process 'https://github.com/gazisaiful07/WinMacOS' } catch { Set-Status $_.Exception.Message } })
$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(500)
$timer.Add_Tick({
    if ($null -ne $script:job -and $script:job.HasExited) {
        $code = $script:job.ExitCode
        $script:job.Dispose()
        $script:job = $null
        Set-Status "$script:jobLabel finished (exit $code). Confirm the result in Windows; a zero exit does not verify a visual change."
        Read-Original
    }
})
$window.Add_Closing({
    param($sender,$eventArgs)
    if ($null -ne $script:job) { $eventArgs.Cancel = $true; Set-Status 'A worker is still running. Finish or close that process before closing Settings.' }
})
$window.Add_Closed({ $timer.Stop() })
Read-Original
if (-not $supported) { Set-Status 'Unsupported build. System-changing actions are disabled.' }
elseif ($info.CandidateProfile -eq 'win11-26h2-x64-limited') { Set-Status 'Build 26300 limited preview: native Dock, Explorer and caption mods remain disabled. Seelen setup is manual; desktop testing is pending.' }
$timer.Start()
[void]$window.ShowDialog()
