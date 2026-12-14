$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
foreach($name in @('Set-WindowMotion','Set-DisplayBrightness','Apply-DesktopPresets')){
 $tokens=$null;$errors=$null
 [void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root "scripts/$name.ps1"),[ref]$tokens,[ref]$errors)
 if($errors.Count){throw ($errors | Out-String)}
}
Write-Host 'Desktop extras syntax checks passed. No live desktop settings were modified.'
