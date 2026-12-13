#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][ValidateSet('Dock','Explorer','Caption')][string]$Component,
    [ValidateSet('Preview','Apply','Restore')][string]$Mode='Preview',
    [string]$CliPath,
    [switch]$ConfirmNoConflict,
    [switch]$ConfirmCaptionRisk
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$profile=Get-Content -LiteralPath (Join-Path $root 'profiles/native-mods.json') -Raw | ConvertFrom-Json
$mod=@($profile.mods | Where-Object { $_.component -eq $Component })[0]
$os=Get-CimInstance Win32_OperatingSystem
$arch=if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
if ($os.ProductType -ne 1 -or $arch -ne 'AMD64' -or [int]$os.BuildNumber -notin $mod.builds) { throw 'This integration is not available on this Windows build.' }
if (-not $CliPath) {
    $cmd=Get-Command windhawk-cli.exe -CommandType Application -ErrorAction SilentlyContinue
    if ($cmd) { $CliPath=$cmd.Source }
    else { $CliPath=Join-Path $env:ProgramFiles 'Windhawk\windhawk-cli.exe' }
}
if (-not (Test-Path -LiteralPath $CliPath -PathType Leaf)) { throw 'Optional Windhawk 2 CLI not found. Install the mod through official Windhawk and configure it manually, or use a test VM with the official CLI.' }
$CliPath=(Resolve-Path -LiteralPath $CliPath).ProviderPath
if ([IO.Path]::GetFileName($CliPath) -ne 'windhawk-cli.exe') { throw 'Select the official windhawk-cli.exe.' }
function Invoke-Cli([string[]]$Arguments) {
    $output=& $CliPath @Arguments
    $exit=$LASTEXITCODE
    if ($exit -ne 0) { throw "Windhawk CLI exited $exit. No further actions attempted." }
    return ($output -join [Environment]::NewLine)
}
function Get-Settings {
    $raw=Invoke-Cli @('--json','mod','settings','get',$mod.id)
    $obj=$raw | ConvertFrom-Json
    if ($obj.PSObject.Properties['data']) { $obj=$obj.data }
    if (-not $obj.PSObject.Properties['id'] -or $obj.id -ne $mod.id -or -not $obj.PSObject.Properties['settings'] -or $obj.settings -isnot [pscustomobject]) { throw 'Unrecognized Windhawk CLI output; no settings changed.' }
    return $obj.settings
}
function Write-Json([string]$Path,$Value) {
    [IO.File]::WriteAllText($Path,(ConvertTo-Json -InputObject $Value -Depth 32),[Text.UTF8Encoding]::new($false))
}
$state=Join-Path $env:LOCALAPPDATA "WinMacOS\Windhawk\$($mod.id)"
$backup=Join-Path $state 'original.json'
if ($Mode -ne 'Preview') {
    $identity=[Security.Principal.WindowsIdentity]::GetCurrent()
    $principal=[Security.Principal.WindowsPrincipal]::new($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Run this optional integration in an explicitly elevated PowerShell in the test VM.' }
}
if ($Mode -eq 'Apply') {
    if (-not $ConfirmNoConflict) { throw 'Confirm no conflicting mods or second dock are enabled with -ConfirmNoConflict.' }
    if ($Component -eq 'Caption' -and -not $ConfirmCaptionRisk) { throw 'Caption integration is experimental. Review DWM risks and upstream setup before using -ConfirmCaptionRisk.' }
}
$current=Get-Settings
if ($Mode -eq 'Restore') {
    if (-not (Test-Path -LiteralPath $backup -PathType Leaf)) { throw 'No saved mod settings.' }
    # Restore only settings, not enablement or global configuration.
    Write-Host (Invoke-Cli @('mod','settings','write',$mod.id,$backup,'--dry-run'))
    Write-Host (Invoke-Cli @('mod','settings','write',$mod.id,$backup))
    Write-Host "Original settings submitted. Backup retained at $backup."
    return
}
$merged=[ordered]@{}
foreach ($p in $current.PSObject.Properties) { $merged[$p.Name]=$p.Value }
foreach ($p in $mod.settings.PSObject.Properties) { $merged[$p.Name]=$p.Value }
$temp=Join-Path ([IO.Path]::GetTempPath()) ('WinMacMod-'+[guid]::NewGuid().ToString('N')+'.json')
try {
    Write-Json $temp $merged
    Write-Host (Invoke-Cli @('mod','settings','write',$mod.id,$temp,'--dry-run'))
    if ($Mode -eq 'Preview') { Write-Host 'Preview only. No mod settings changed.'; return }
    if (Test-Path -LiteralPath $backup) { throw 'An original backup already exists. Restore/review it before starting a new transaction.' }
    [void](New-Item -ItemType Directory -Path $state -Force)
    Write-Json $backup $current
    try {
        Write-Host (Invoke-Cli @('mod','settings','write',$mod.id,$temp))
        Write-Host 'Preset settings submitted. Confirm actual appearance in the test VM.'
    } catch {
        Write-Warning "Apply failed. Original settings retained: $backup. Use Restore after reviewing the error."
        throw
    }
} finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force } }
