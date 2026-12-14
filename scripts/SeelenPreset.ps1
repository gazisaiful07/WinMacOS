#Requires -Version 5.1
function New-WinMacSeelenPreset([string]$Json,[switch]$ToolbarOnly) {
    $settings=ConvertFrom-Json -InputObject $Json -ErrorAction Stop
    if ($null -eq $settings -or -not $settings.PSObject.Properties['byWidget']) { throw 'Unsupported Seelen settings schema.' }
    $widgets=$settings.byWidget
    foreach ($id in @('@seelen/weg','@seelen/fancy-toolbar')) {
        if ($null -eq $widgets -or -not $widgets.PSObject.Properties[$id]) { throw "Missing widget $id. Open Seelen settings and save once." }
    }
    $dock=$widgets.'@seelen/weg'
    $bar=$widgets.'@seelen/fancy-toolbar'
    $dockChanges=[ordered]@{enabled=(-not $ToolbarOnly);position='Bottom';mode='MinContent';hideMode='OnOverlap';size=46;margin=10;padding=8;spaceBetweenItems=7;showWindowTitle=$false;splitWindows=$false}
    $barChanges=[ordered]@{enabled=$true;position='Top';hideMode='Never';itemSize=16;padding=6;margin=0}
    foreach ($pair in @(@{Target=$dock;Values=$dockChanges},@{Target=$bar;Values=$barChanges})) {
        foreach ($name in $pair.Values.Keys) {
            if (-not $pair.Target.PSObject.Properties[$name]) { throw "Unsupported Seelen settings field: $name" }
        }
    }
    foreach ($pair in @(@{Target=$dock;Values=$dockChanges},@{Target=$bar;Values=$barChanges})) {
        foreach ($name in $pair.Values.Keys) { $pair.Target.$name=$pair.Values[$name] }
    }
    ConvertTo-Json -InputObject $settings -Depth 100
}
