#Requires -Version 5.1
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
foreach ($file in @('CompanionCatalog.ps1','Open-Companion.ps1')) {
    $tokens=$null;$errors=$null
    [void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root "scripts/$file"),[ref]$tokens,[ref]$errors)
    if ($errors.Count) { throw ($errors | Out-String) }
}
. (Join-Path $root 'scripts/CompanionCatalog.ps1')
$fixtures=@(
    (New-CompanionItem 'Visual Studio Code' 'App' 'fixture1'),
    (New-CompanionItem 'Code notes.pdf' 'File' 'fixture2'),
    (New-CompanionItem 'Wi-Fi' 'Settings' 'fixture3'),
    (New-CompanionItem 'Code [test].txt' 'File' 'fixture4')
)
if (@(Find-CompanionItems $fixtures 'visual CODE').Count -ne 1) { throw 'Multi-term search failed' }
if (@(Find-CompanionItems $fixtures 'code' -AppsOnly).Count -ne 1) { throw 'App-only filtering failed' }
if (@(Find-CompanionItems $fixtures '[').Count -ne 1) { throw 'Literal query failed' }
if (@(Find-CompanionItems $fixtures '').Count -ne 4) { throw 'Empty search failed' }
if (@(Find-CompanionItems $fixtures 'missing').Count -ne 0) { throw 'Empty result failed' }
try { Invoke-CompanionItem (New-CompanionItem 'Bad target' 'App' 'fixture1'); throw 'Invalid launch accepted' } catch { if ($_.Exception.Message -eq 'Invalid launch accepted') { throw } }
powershell.exe -NoLogo -NoProfile -STA -File (Join-Path $root 'scripts/Open-Companion.ps1') -ValidateOnly
if ($LASTEXITCODE -ne 0) { throw 'Companion compilation/XAML validation failed' }
Write-Host 'Search fixtures, target rejection, audio compilation and WPF load checks completed. No live desktop actions tested.'
