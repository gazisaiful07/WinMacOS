#Requires -Version 5.1
function New-CompanionItem([string]$Name,[string]$Kind,[string]$Target) {
    [pscustomobject]@{Name=$Name;Kind=$Kind;Target=$Target;Label="$Name  [$Kind]"}
}
function Get-CompanionCatalog {
    $items = @(
        (New-CompanionItem 'Windows Settings' 'Settings' 'ms-settings:'),
        (New-CompanionItem 'Wi-Fi' 'Settings' 'ms-settings:network-wifi'),
        (New-CompanionItem 'Bluetooth' 'Settings' 'ms-settings:bluetooth'),
        (New-CompanionItem 'Notifications' 'Settings' 'ms-settings:notifications'),
        (New-CompanionItem 'Display' 'Settings' 'ms-settings:display'),
        (New-CompanionItem 'Sound' 'Settings' 'ms-settings:sound'),
        (New-CompanionItem 'Personalization' 'Settings' 'ms-settings:personalization'),
        (New-CompanionItem 'File Explorer' 'App' 'shell:MyComputerFolder')
    )
    if (Get-Command Get-StartApps -ErrorAction SilentlyContinue) {
        try {
            foreach ($app in Get-StartApps -ErrorAction Stop) {
                if ($app.Name -and $app.AppID -and $app.AppID -notmatch '["\r\n]') {
                    $items += New-CompanionItem ([string]$app.Name) 'App' ('shell:AppsFolder\'+$app.AppID)
                }
            }
        } catch { Write-Verbose 'Start app catalog unavailable.' }
    }
    foreach ($folder in @([Environment]::GetFolderPath('DesktopDirectory'),[Environment]::GetFolderPath('MyDocuments'),[Environment]::GetFolderPath('MyPictures'),(Join-Path $env:USERPROFILE 'Downloads'))) {
        if ($folder -and (Test-Path -LiteralPath $folder -PathType Container)) {
            $items += New-CompanionItem (Split-Path -Leaf $folder) 'Folder' $folder
            # Bounded, local, top-level search only. Never traverse recursive trees or read document contents.
            foreach ($entry in Get-ChildItem -LiteralPath $folder -ErrorAction SilentlyContinue | Select-Object -First 150) {
                if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
                if ($entry.PSIsContainer) { $items += New-CompanionItem $entry.Name 'Folder' $entry.FullName }
                elseif ($entry.Extension -in @('.pdf','.docx','.xlsx','.pptx','.txt','.md','.jpg','.jpeg','.png','.webp','.mp4','.mp3','.csv')) {
                    $items += New-CompanionItem $entry.Name 'File' $entry.FullName
                }
            }
        }
    }
    $items | Sort-Object -Property Kind,Name,Target -Unique
}
function Find-CompanionItems($Items,[string]$Query,[switch]$AppsOnly) {
    $terms=@($Query.Trim() -split '\s+' | Where-Object { $_ })
    $result=foreach ($item in $Items) {
        if ($AppsOnly -and $item.Kind -ne 'App') { continue }
        $matches=$true
        foreach ($term in $terms) { if ($item.Name.IndexOf($term,[StringComparison]::OrdinalIgnoreCase) -lt 0) { $matches=$false;break } }
        if ($matches) { $item }
    }
    $result | Sort-Object @{Expression={if ($_.Name.StartsWith($Query,[StringComparison]::OrdinalIgnoreCase)) {0}else{1}}},Name,Kind
}
function Invoke-CompanionItem($Item) {
    if ($null -eq $Item) { return }
    if ($Item.Kind -eq 'App' -and $Item.Target -match '^shell:(AppsFolder\\[^"\r\n]+|MyComputerFolder)$') {
        Start-Process explorer.exe -ArgumentList ('"'+$Item.Target+'"')
    } elseif ($Item.Kind -eq 'Settings' -and $Item.Target -match '^ms-settings:[a-z-]*$') {
        Start-Process -FilePath $Item.Target
    } elseif ($Item.Kind -eq 'Folder' -and (Test-Path -LiteralPath $Item.Target -PathType Container)) {
        Start-Process explorer.exe -ArgumentList ('"'+$Item.Target+'"')
    } elseif ($Item.Kind -eq 'File' -and (Test-Path -LiteralPath $Item.Target -PathType Leaf) -and [IO.Path]::GetExtension($Item.Target) -in @('.pdf','.docx','.xlsx','.pptx','.txt','.md','.jpg','.jpeg','.png','.webp','.mp4','.mp3','.csv')) {
        Start-Process -FilePath $Item.Target
    } else { throw 'This item is no longer available or has an unsupported target.' }
}
