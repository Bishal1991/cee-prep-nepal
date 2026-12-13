# Generates crisp vector SVG, multi-size ICO, and supersampled PNG brand icons
# for CEE Prep Nepal (merged Himalayan peaks + ECG heartbeat pulse + medical cross).
# Usage: .\scripts\generate_brand_assets.ps1

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$webDir = Join-Path $root "web"
$iconsDir = Join-Path $webDir "icons"
New-Item -ItemType Directory -Force -Path $iconsDir | Out-Null

function New-RoundedRectPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

function Render-Logo([int]$size, [bool]$rounded = $true) {
    $hi = 1024
    $s = $hi / 64.0
    $bmpHi = New-Object System.Drawing.Bitmap($hi, $hi, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmpHi)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
    $g.Clear([System.Drawing.Color]::Transparent)

    # Background container (full-bleed for iOS apple-touch-icon, rounded squircle for favicons/PWA)
    if ($rounded) {
        $bgPath = New-RoundedRectPath 0 0 $hi $hi (14.5 * $s)
    } else {
        $bgPath = New-Object System.Drawing.Drawing2D.GraphicsPath
        $bgPath.AddRectangle((New-Object System.Drawing.RectangleF(0, 0, $hi, $hi)))
    }

    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        (New-Object System.Drawing.PointF(0, 0)),
        (New-Object System.Drawing.PointF($hi, $hi)),
        [System.Drawing.Color]::FromArgb(255, 17, 138, 126),
        [System.Drawing.Color]::FromArgb(255, 9, 74, 69)
    )
    $g.FillPath($bgBrush, $bgPath)

    if ($rounded) {
        $borderPath = New-RoundedRectPath (1.0 * $s) (1.0 * $s) (62.0 * $s) (62.0 * $s) (13.6 * $s)
        $borderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(46, 153, 246, 228), (1.1 * $s))
        $g.DrawPath($borderPen, $borderPath)
        $borderPen.Dispose()
        $borderPath.Dispose()
    }

    # Soft Himalayan mountain-mass gradient under the merged ECG peaks (fades smoothly to 0 at base)
    $mtnBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        (New-Object System.Drawing.PointF(0, (14.0 * $s))),
        (New-Object System.Drawing.PointF(0, (44.0 * $s))),
        [System.Drawing.Color]::FromArgb(160, 94, 234, 212),
        [System.Drawing.Color]::FromArgb(0, 20, 184, 166)
    )

    # Left peak fill
    $leftFill = New-Object System.Drawing.Drawing2D.GraphicsPath
    $leftFill.AddPolygon([System.Drawing.PointF[]]@(
        (New-Object System.Drawing.PointF((11.5 * $s), (43.0 * $s))),
        (New-Object System.Drawing.PointF((18.5 * $s), (29.0 * $s))),
        (New-Object System.Drawing.PointF((24.0 * $s), (43.0 * $s)))
    ))
    $g.FillPath($mtnBrush, $leftFill)
    $leftFill.Dispose()

    # Main Everest peak fill
    $mainFill = New-Object System.Drawing.Drawing2D.GraphicsPath
    $mainFill.AddPolygon([System.Drawing.PointF[]]@(
        (New-Object System.Drawing.PointF((24.5 * $s), (43.0 * $s))),
        (New-Object System.Drawing.PointF((32.0 * $s), (14.0 * $s))),
        (New-Object System.Drawing.PointF((39.5 * $s), (43.0 * $s)))
    ))
    $g.FillPath($mtnBrush, $mainFill)
    $mainFill.Dispose()

    # Right ridge peak fill
    $rightFill = New-Object System.Drawing.Drawing2D.GraphicsPath
    $rightFill.AddPolygon([System.Drawing.PointF[]]@(
        (New-Object System.Drawing.PointF((41.5 * $s), (43.0 * $s))),
        (New-Object System.Drawing.PointF((46.5 * $s), (30.5 * $s))),
        (New-Object System.Drawing.PointF((52.2 * $s), (43.0 * $s)))
    ))
    $g.FillPath($mtnBrush, $rightFill)
    $rightFill.Dispose()
    $mtnBrush.Dispose()

    # Crisp faceted snow-cap ridge on the tall Everest peak (makes mountain silhouette unmistakable)
    $snowLeft = New-Object System.Drawing.Drawing2D.GraphicsPath
    $snowLeft.AddPolygon([System.Drawing.PointF[]]@(
        (New-Object System.Drawing.PointF((32.0 * $s), (14.0 * $s))),
        (New-Object System.Drawing.PointF((28.0 * $s), (29.5 * $s))),
        (New-Object System.Drawing.PointF((32.0 * $s), (26.5 * $s)))
    ))
    $snowLeftBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(145, 255, 255, 255))
    $g.FillPath($snowLeftBrush, $snowLeft)
    $snowLeftBrush.Dispose()
    $snowLeft.Dispose()

    $snowRight = New-Object System.Drawing.Drawing2D.GraphicsPath
    $snowRight.AddPolygon([System.Drawing.PointF[]]@(
        (New-Object System.Drawing.PointF((32.0 * $s), (14.0 * $s))),
        (New-Object System.Drawing.PointF((32.0 * $s), (26.5 * $s))),
        (New-Object System.Drawing.PointF((36.0 * $s), (29.5 * $s)))
    ))
    $snowRightBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(75, 153, 246, 228))
    $g.FillPath($snowRightBrush, $snowRight)
    $snowRightBrush.Dispose()
    $snowRight.Dispose()

    # Unified continuous Himalayan Mountain Range = ECG Heartbeat Waveform
    $pulsePen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, (3.9 * $s))
    $pulsePen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pulsePen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pulsePen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round

    $pulsePts = [System.Drawing.PointF[]]@(
        (New-Object System.Drawing.PointF((7.0 * $s),  (43.0 * $s))),
        (New-Object System.Drawing.PointF((11.5 * $s), (43.0 * $s))),
        (New-Object System.Drawing.PointF((18.5 * $s), (29.0 * $s))),
        (New-Object System.Drawing.PointF((24.0 * $s), (46.8 * $s))),
        (New-Object System.Drawing.PointF((32.0 * $s), (14.0 * $s))),
        (New-Object System.Drawing.PointF((40.0 * $s), (51.0 * $s))),
        (New-Object System.Drawing.PointF((46.5 * $s), (30.5 * $s))),
        (New-Object System.Drawing.PointF((52.2 * $s), (43.0 * $s))),
        (New-Object System.Drawing.PointF((57.0 * $s), (43.0 * $s)))
    )
    $g.DrawLines($pulsePen, $pulsePts)
    $pulsePen.Dispose()

    # Crisp mint medical cross (+) badge balanced in the upper-right sky
    $crossBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 94, 234, 212))
    $vBar = New-RoundedRectPath (48.0 * $s) (11.2 * $s) (3.4 * $s) (11.2 * $s) (1.1 * $s)
    $hBar = New-RoundedRectPath (44.1 * $s) (15.1 * $s) (11.2 * $s) (3.4 * $s) (1.1 * $s)
    $g.FillPath($crossBrush, $vBar)
    $g.FillPath($crossBrush, $hBar)
    $vBar.Dispose()
    $hBar.Dispose()
    $crossBrush.Dispose()

    $bgBrush.Dispose()
    $bgPath.Dispose()
    $g.Dispose()

    if ($size -eq $hi) { return $bmpHi }
    $out = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g2 = [System.Drawing.Graphics]::FromImage($out)
    $g2.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g2.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g2.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g2.DrawImage($bmpHi, 0, 0, $size, $size)
    $g2.Dispose()
    $bmpHi.Dispose()
    return $out
}

function Save-Png([int]$size, [string]$path, [bool]$rounded = $true) {
    $bmp = Render-Logo $size $rounded
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

function Write-MultiIco([int[]]$sizes, [string]$outPath) {
    $pngBlobs = @()
    foreach ($sz in $sizes) {
        $bmp = Render-Logo $sz $true
        $ms = New-Object System.IO.MemoryStream
        $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
        $bmp.Dispose()
        $pngBlobs += ,($ms.ToArray())
        $ms.Dispose()
    }

    $fs = [System.IO.File]::Open($outPath, [System.IO.FileMode]::Create)
    $bw = New-Object System.IO.BinaryWriter($fs)
    try {
        $bw.Write([UInt16]0)
        $bw.Write([UInt16]1)
        $bw.Write([UInt16]$sizes.Count)

        $offset = 6 + (16 * $sizes.Count)
        for ($i = 0; $i -lt $sizes.Count; $i++) {
            $sz = $sizes[$i]
            $blob = $pngBlobs[$i]
            $dimByte = if ($sz -ge 256) { [byte]0 } else { [byte]$sz }
            $bw.Write($dimByte)
            $bw.Write($dimByte)
            $bw.Write([byte]0)
            $bw.Write([byte]0)
            $bw.Write([UInt16]1)
            $bw.Write([UInt16]32)
            $bw.Write([UInt32]$blob.Length)
            $bw.Write([UInt32]$offset)
            $offset += $blob.Length
        }
        foreach ($blob in $pngBlobs) {
            $bw.Write($blob)
        }
    } finally {
        $bw.Close()
        $fs.Close()
    }
}

# 1. Vector SVG favicon (exact 1:1 coordinates)
$svg = @'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64" role="img" aria-label="CEE Prep Nepal logo">
  <defs>
    <linearGradient id="cee-bg" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0%" stop-color="#118A7E"/>
      <stop offset="100%" stop-color="#094A45"/>
    </linearGradient>
    <linearGradient id="cee-mtn" x1="0" y1="0.22" x2="0" y2="0.69">
      <stop offset="0%" stop-color="#5EEAD4" stop-opacity="0.62"/>
      <stop offset="100%" stop-color="#14B8A6" stop-opacity="0"/>
    </linearGradient>
  </defs>
  <rect width="64" height="64" rx="14.5" fill="url(#cee-bg)"/>
  <rect x="1" y="1" width="62" height="62" rx="13.6" fill="none" stroke="#99F6E4" stroke-opacity="0.18" stroke-width="1.1"/>
  <polygon points="11.5,43 18.5,29 24,43" fill="url(#cee-mtn)"/>
  <polygon points="24.5,43 32,14 39.5,43" fill="url(#cee-mtn)"/>
  <polygon points="41.5,43 46.5,30.5 52.2,43" fill="url(#cee-mtn)"/>
  <polygon points="32,14 28,29.5 32,26.5" fill="#FFFFFF" fill-opacity="0.56"/>
  <polygon points="32,14 32,26.5 36,29.5" fill="#99F6E4" fill-opacity="0.30"/>
  <polyline points="7,43 11.5,43 18.5,29 24,46.8 32,14 40,51 46.5,30.5 52.2,43 57,43"
    fill="none" stroke="#FFFFFF" stroke-width="3.9" stroke-linecap="round" stroke-linejoin="round"/>
  <rect x="48" y="11.2" width="3.4" height="11.2" rx="1.1" fill="#5EEAD4"/>
  <rect x="44.1" y="15.1" width="11.2" height="3.4" rx="1.1" fill="#5EEAD4"/>
</svg>
'@
[System.IO.File]::WriteAllText((Join-Path $webDir "favicon.svg"), $svg, (New-Object System.Text.UTF8Encoding($false)))

# 2. PNG favicons & PWA icons
Save-Png 48  (Join-Path $webDir "favicon.png") $true
Save-Png 96  (Join-Path $iconsDir "favicon-96.png") $true
Save-Png 180 (Join-Path $iconsDir "apple-touch-icon.png") $false
Save-Png 192 (Join-Path $iconsDir "Icon-192.png") $true
Save-Png 512 (Join-Path $iconsDir "Icon-512.png") $true

# 3. Multi-size ICO (16x16, 32x32, 48x48)
Write-MultiIco @(16, 32, 48) (Join-Path $webDir "favicon.ico")

Write-Host "Updated merged mountain-heartbeat brand icons in web/ and web/icons/."
