$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'scripts/FinderCatalog.ps1')
$tmp=Join-Path ([IO.Path]::GetTempPath()) ('WinMacFinder-'+[guid]::NewGuid().ToString('N'))
try {
 [void](New-Item -ItemType Directory -Path $tmp)
 [void](New-Item -ItemType Directory -Path (Join-Path $tmp 'Folder'))
 Set-Content -LiteralPath (Join-Path $tmp 'example.txt') -Value 'sample'
 $items=@(Get-FinderItems $tmp)
 if($items.Count -ne 2 -or -not $items[0].IsFolder){throw 'Folder ordering failed'}
 $filtered=@(Get-FinderItems $tmp 'EXAMPLE')
 if($filtered.Count -ne 1 -or $filtered[0].Name -ne 'example.txt'){throw 'Literal filter failed'}
}finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Recurse -Force}}
powershell.exe -NoLogo -NoProfile -STA -File (Join-Path $root 'scripts/Open-Finder.ps1') -ValidateOnly
if($LASTEXITCODE -ne 0){throw 'Finder WPF validation failed'}

foreach($file in @('Set-AppearanceSchedule.ps1','Sync-Appearance.ps1')) {
 $tokens=$null;$errors=$null
 [void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root "scripts/$file"),[ref]$tokens,[ref]$errors)
 if($errors.Count){throw ($errors | Out-String)}
}
