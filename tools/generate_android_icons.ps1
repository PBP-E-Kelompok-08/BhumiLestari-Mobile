param(
    [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$projectPath = (Resolve-Path -LiteralPath $ProjectRoot).Path
$sourcePath = Join-Path $projectPath 'assets/images/logo.png'
$resourcePath = Join-Path $projectPath 'android/app/src/main/res'
$source = [System.Drawing.Bitmap]::new($sourcePath)

try {
    # Crop transparent margins only; preserve the original logo's proportions.
    $left = $source.Width
    $top = $source.Height
    $right = -1
    $bottom = -1
    for ($y = 0; $y -lt $source.Height; $y++) {
        for ($x = 0; $x -lt $source.Width; $x++) {
            if ($source.GetPixel($x, $y).A -gt 0) {
                $left = [Math]::Min($left, $x)
                $top = [Math]::Min($top, $y)
                $right = [Math]::Max($right, $x)
                $bottom = [Math]::Max($bottom, $y)
            }
        }
    }
    if ($right -lt $left) { throw 'Logo is completely transparent.' }
    $crop = [System.Drawing.Rectangle]::new($left, $top, $right - $left + 1, $bottom - $top + 1)

    function Write-LauncherImage([string]$Path, [int]$Size, [double]$ArtworkFraction, [bool]$Transparent) {
        $parent = Split-Path -Parent $Path
        [System.IO.Directory]::CreateDirectory($parent) | Out-Null
        $canvas = [System.Drawing.Bitmap]::new($Size, $Size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $graphics = [System.Drawing.Graphics]::FromImage($canvas)
        try {
            $background = if ($Transparent) { [System.Drawing.Color]::Transparent } else {
                [System.Drawing.ColorTranslator]::FromHtml('#FAF6E9')
            }
            $graphics.Clear($background)
            $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $scale = $Size * $ArtworkFraction / [Math]::Max($crop.Width, $crop.Height)
            $width = [int][Math]::Round($crop.Width * $scale)
            $height = [int][Math]::Round($crop.Height * $scale)
            $destination = [System.Drawing.Rectangle]::new(
                [int][Math]::Round(($Size - $width) / 2),
                [int][Math]::Round(($Size - $height) / 2), $width, $height)
            $graphics.DrawImage($source, $destination, $crop, [System.Drawing.GraphicsUnit]::Pixel)
            $canvas.Save($Path, [System.Drawing.Imaging.ImageFormat]::Png)
        }
        finally {
            $graphics.Dispose()
            $canvas.Dispose()
        }
    }

    $densities = @(
        @{ Name = 'mdpi'; Legacy = 48; Adaptive = 108 },
        @{ Name = 'hdpi'; Legacy = 72; Adaptive = 162 },
        @{ Name = 'xhdpi'; Legacy = 96; Adaptive = 216 },
        @{ Name = 'xxhdpi'; Legacy = 144; Adaptive = 324 },
        @{ Name = 'xxxhdpi'; Legacy = 192; Adaptive = 432 }
    )
    foreach ($density in $densities) {
        Write-LauncherImage (Join-Path $resourcePath "mipmap-$($density.Name)/ic_launcher.png") $density.Legacy 0.84 $false
        # A 66dp artwork region inside the 108dp adaptive canvas survives launcher masks.
        Write-LauncherImage (Join-Path $resourcePath "drawable-$($density.Name)/ic_launcher_foreground.png") $density.Adaptive (66.0 / 108.0) $true
    }
    Write-LauncherImage (Join-Path $projectPath 'docs/images/app-icon-preview.png') 512 0.84 $false
    Write-Output 'Generated Android launcher icons from assets/images/logo.png.'
}
finally {
    $source.Dispose()
}
