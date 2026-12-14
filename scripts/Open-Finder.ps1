#Requires -Version 5.1
[CmdletBinding()]
param([switch]$ValidateOnly)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
. (Join-Path $PSScriptRoot 'FinderCatalog.ps1')
. (Join-Path $PSScriptRoot 'Window-Chrome.ps1')
$reader=[Xml.XmlReader]::Create((Join-Path $root 'ui/Finder.xaml'))
try {$window=[Windows.Markup.XamlReader]::Load($reader)} finally {$reader.Dispose()}
$c=@{}
foreach($name in @('Favorites','Drives','Back','Up','Refresh','Path','Go','Open','NewFolder','Explorer','Filter','Items','Status')){
 $c[$name]=$window.FindName($name)
 if($null -eq $c[$name]){throw "Missing Finder control $name"}
}
Add-WinMacWindowChrome $window
if($ValidateOnly){Write-Host 'Finder view loaded.';return}
$script:current=$null
$history=New-Object 'System.Collections.Generic.Stack[string]'
function Set-FinderStatus([string]$Message){$c.Status.Text=$Message}
function Navigate-Finder([string]$Directory,[bool]$Remember=$true){
 try{
  $folder=Get-Item -LiteralPath $Directory -ErrorAction Stop
  if(-not $folder.PSIsContainer -or $folder.PSProvider.Name -ne 'FileSystem'){throw 'Choose an existing file-system folder.'}
  $items=@(Get-FinderItems $folder.FullName $c.Filter.Text)
  if($Remember -and $script:current -and $script:current -ne $folder.FullName){$history.Push($script:current)}
  $script:current=$folder.FullName
  $c.Path.Text=$script:current
  $c.Items.ItemsSource=$items
  $c.Back.IsEnabled=$history.Count -gt 0
  $c.Up.IsEnabled=$null -ne $folder.Parent
  Set-FinderStatus "$($items.Count) items shown (maximum 2000; hidden files excluded)."
 }catch{Set-FinderStatus $_.Exception.Message}
}
function Open-FinderSelection{
 $item=$c.Items.SelectedItem
 if($null -eq $item){return}
 if($item.IsFolder){Navigate-Finder $item.FullName}
 else {
  try {
   $verified=Get-Item -LiteralPath $item.FullName -ErrorAction Stop
   if($verified.PSIsContainer){throw 'File changed; refresh the folder.'}
   Start-Process -FilePath $verified.FullName
  }catch{Set-FinderStatus $_.Exception.Message}
 }
}
$locations=@([pscustomobject]@{Name='Home';FullName=$env:USERPROFILE},[pscustomobject]@{Name='Desktop';FullName=[Environment]::GetFolderPath('Desktop')},[pscustomobject]@{Name='Documents';FullName=[Environment]::GetFolderPath('MyDocuments')},[pscustomobject]@{Name='Downloads';FullName=(Join-Path $env:USERPROFILE 'Downloads')},[pscustomobject]@{Name='Pictures';FullName=[Environment]::GetFolderPath('MyPictures')})
$c.Favorites.ItemsSource=@($locations | Where-Object {$_.FullName -and (Test-Path -LiteralPath $_.FullName -PathType Container)})
$c.Drives.ItemsSource=@([IO.DriveInfo]::GetDrives() | Where-Object {$_.IsReady} | ForEach-Object {[pscustomobject]@{Name=$_.Name;FullName=$_.RootDirectory.FullName}})
$c.Favorites.Add_SelectionChanged({if($c.Favorites.SelectedItem){Navigate-Finder $c.Favorites.SelectedItem.FullName}})
$c.Drives.Add_SelectionChanged({if($c.Drives.SelectedItem){Navigate-Finder $c.Drives.SelectedItem.FullName}})
$c.Go.Add_Click({Navigate-Finder $c.Path.Text})
$c.Path.Add_KeyDown({param($sender,$e) if($e.Key -eq 'Enter'){Navigate-Finder $c.Path.Text}})
$c.Refresh.Add_Click({if($script:current){Navigate-Finder $script:current $false}})
$c.Filter.Add_TextChanged({if($script:current){Navigate-Finder $script:current $false}})
$c.Back.Add_Click({if($history.Count){Navigate-Finder ($history.Pop()) $false}})
$c.Up.Add_Click({if($script:current){$parent=[IO.Directory]::GetParent($script:current);if($parent){Navigate-Finder $parent.FullName}}})
$c.Open.Add_Click({Open-FinderSelection})
$c.Items.Add_MouseDoubleClick({Open-FinderSelection})
$c.Items.Add_KeyDown({param($sender,$e) if($e.Key -eq 'Enter'){Open-FinderSelection}})
$c.Explorer.Add_Click({if($script:current){try{Start-Process explorer.exe -ArgumentList ('"'+$script:current+'"')}catch{Set-FinderStatus $_.Exception.Message}}})
$c.NewFolder.Add_Click({
 if(-not $script:current){return}
 try{
  Add-Type -AssemblyName Microsoft.VisualBasic
  $name=[Microsoft.VisualBasic.Interaction]::InputBox('Enter a folder name','New folder','New Folder')
  if(-not $name){return}
  if($name -in @('.','..') -or $name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or $name.EndsWith('.') -or $name.EndsWith(' ')){throw 'Invalid folder name.'}
  $target=Join-Path $script:current $name
  if(Test-Path -LiteralPath $target){throw 'An item already exists with that name.'}
  [void](New-Item -ItemType Directory -Path $target -ErrorAction Stop)
  Navigate-Finder $script:current $false
 }catch{Set-FinderStatus $_.Exception.Message}
})
Navigate-Finder $env:USERPROFILE
[void]$window.ShowDialog()
