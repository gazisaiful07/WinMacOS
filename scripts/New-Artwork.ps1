#Requires -Version 5.1
[CmdletBinding()]
param([string]$OutputDirectory = (Join-Path (Split-Path -Parent $PSScriptRoot) 'artwork-generated'))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
[void](New-Item -ItemType Directory -Path $OutputDirectory -Force)
function Color([string]$Hex) { [Drawing.ColorTranslator]::FromHtml($Hex) }
function Gradient($G,$Rect,[string]$A,[string]$B,[single]$Angle) {
    $brush = [Drawing.Drawing2D.LinearGradientBrush]::new($Rect,(Color $A),(Color $B),$Angle)
    try { $G.FillRectangle($brush,$Rect) } finally { $brush.Dispose() }
}
function Ribbon($G,[Drawing.PointF[]]$Points,[string]$A,[string]$B) {
    $path = [Drawing.Drawing2D.GraphicsPath]::new()
    try {
        $path.AddBeziers($Points)
        $path.CloseFigure()
        $brush = [Drawing.Drawing2D.LinearGradientBrush]::new($path.GetBounds(),(Color $A),(Color $B),65)
        try { $G.FillPath($brush,$path) } finally { $brush.Dispose() }
    } finally { $path.Dispose() }
}
function P([single]$X,[single]$Y) { [Drawing.PointF]::new($X,$Y) }
foreach ($mode in @('Light','Dark')) {
    $bmp = [Drawing.Bitmap]::new(3840,2160)
    $g = [Drawing.Graphics]::FromImage($bmp)
    try {
        $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
        if ($mode -eq 'Light') { $palette = @('#E8F5FF','#8AAEE8','#91C7F0','#F1DBFF','#CBE6FF','#6587D9','#B0A7E9','#F9EEFE') }
        else { $palette = @('#080F27','#203D70','#214980','#72509D','#24356E','#0C173A','#424D91','#A284CB') }
        Gradient $g ([Drawing.Rectangle]::new(0,0,3840,2160)) $palette[0] $palette[1] 42
        Ribbon $g @((P -300 1500),(P 650 250),(P 1750 2700),(P 4140 180),(P 4700 1900),(P 3500 2600),(P -300 2500)) $palette[2] $palette[3]
        Ribbon $g @((P -250 1840),(P 1000 750),(P 2050 2600),(P 4140 610),(P 4750 2100),(P 3400 2600),(P -250 2600)) $palette[4] $palette[5]
        Ribbon $g @((P -300 2270),(P 1100 1000),(P 2450 2600),(P 4140 1100),(P 4500 2400),(P 3700 2900),(P -300 2900)) $palette[6] $palette[7]
        $bmp.Save((Join-Path $OutputDirectory "Glass-$mode.jpg"),[Drawing.Imaging.ImageFormat]::Jpeg)
    } finally { $g.Dispose(); $bmp.Dispose() }
}
# Original icon design: a gradient blue folder. PNG-backed ICO (Vista and newer).
$bmp = [Drawing.Bitmap]::new(256,256,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [Drawing.Graphics]::FromImage($bmp)
try {
    $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([Drawing.Color]::Transparent)
    $back = [Drawing.SolidBrush]::new((Color '#2E7DC9'))
    $front = [Drawing.Drawing2D.LinearGradientBrush]::new([Drawing.Rectangle]::new(15,75,226,148),(Color '#A3DBFF'),(Color '#398DDC'),90)
    try {
        $g.FillRectangle($back,15,42,106,56)
        $g.FillRectangle($back,15,64,226,135)
        $g.FillRectangle($front,15,75,226,148)
    } finally { $back.Dispose(); $front.Dispose() }
    $memory = [IO.MemoryStream]::new()
    try {
        $bmp.Save($memory,[Drawing.Imaging.ImageFormat]::Png)
        $bytes = $memory.ToArray()
        [IO.File]::WriteAllBytes((Join-Path $OutputDirectory 'Folder.png'),$bytes)
        $stream = [IO.File]::Create((Join-Path $OutputDirectory 'Folder.ico'))
        $writer = [IO.BinaryWriter]::new($stream)
        try {
            $writer.Write([uint16]0); $writer.Write([uint16]1); $writer.Write([uint16]1)
            $writer.Write([byte]0); $writer.Write([byte]0); $writer.Write([byte]0); $writer.Write([byte]0)
            $writer.Write([uint16]1); $writer.Write([uint16]32)
            $writer.Write([uint32]$bytes.Length); $writer.Write([uint32]22)
            $writer.Write([byte[]]$bytes)
        } finally { $writer.Dispose() }
    } finally { $memory.Dispose() }
} finally { $g.Dispose(); $bmp.Dispose() }
Write-Host "Original artwork generated in $OutputDirectory. No desktop settings changed."
