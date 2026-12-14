#Requires -Version 5.1
function Get-FinderItems([string]$Directory,[string]$Filter='') {
    $folder=Get-Item -LiteralPath $Directory -ErrorAction Stop
    if (-not $folder.PSIsContainer -or $folder.PSProvider.Name -ne 'FileSystem') { throw 'Choose a file-system folder.' }
    Get-ChildItem -LiteralPath $folder.FullName -ErrorAction Stop |
        Where-Object { $_.Name.IndexOf($Filter,[StringComparison]::OrdinalIgnoreCase) -ge 0 } |
        Sort-Object @{Expression={$_.PSIsContainer};Descending=$true},Name |
        Select-Object -First 2000 |
        ForEach-Object {
            [pscustomobject]@{Name=$_.Name;FullName=$_.FullName;IsFolder=$_.PSIsContainer;Kind=$(if($_.PSIsContainer){'Folder'}else{$_.Extension});Size=$(if(-not $_.PSIsContainer){'{0:N0} KB' -f [Math]::Ceiling($_.Length/1024.0)});Modified=$_.LastWriteTime.ToString('yyyy-MM-dd HH:mm')}
        }
}
