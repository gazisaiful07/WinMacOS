#Requires -Version 5.1
function Get-WinMacPlatform([int]$Build,[string]$Architecture,[bool]$Client) {
    if (-not $Client -or $Architecture -ne 'AMD64') { return 'unsupported' }
    switch ($Build) {
        19045 { return 'win10-22h2-x64' }
        26100 { return 'win11-24h2-25h2-x64' }
        26200 { return 'win11-24h2-25h2-x64' }
        26300 { return 'win11-26h2-x64-limited' }
        default { return 'unsupported' }
    }
}
function Get-WinMacDependencies([string]$Profile) {
    switch ($Profile) {
        'win10-22h2-x64' { return @('Seelen.SeelenUI','RamenSoftware.Windhawk','Microsoft.PowerToys') }
        'win11-24h2-25h2-x64' { return @('Seelen.SeelenUI','RamenSoftware.Windhawk','Microsoft.PowerToys') }
        'win11-26h2-x64-limited' { return @('Seelen.SeelenUI','Microsoft.PowerToys') }
        default { throw 'Unsupported platform.' }
    }
}
