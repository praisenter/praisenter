param(
    [Parameter(Mandatory = $true)]
    [string]$SvgPath,

    # Optional: Separate SVG optimized for light backgrounds (defaults to $SvgPath)
    [string]$LightSvgPath = "",

    # Optional: Monochrome white SVG for BadgeLogo (defaults to $SvgPath)
    [string]$BadgeSvgPath = "",

    [string]$OutDir = ".\Assets"
)

if (-not (Test-Path $SvgPath)) {
    Write-Error "SVG file not found: $SvgPath"
    exit 1
}

if ([string]::IsNullOrWhiteSpace($LightSvgPath)) { $LightSvgPath = $SvgPath }
elseif (-not (Test-Path $LightSvgPath)) { Write-Error "Light SVG not found: $LightSvgPath"; exit 1 }

if ([string]::IsNullOrWhiteSpace($BadgeSvgPath)) { $BadgeSvgPath = $SvgPath }
elseif (-not (Test-Path $BadgeSvgPath)) { Write-Error "Badge SVG not found: $BadgeSvgPath"; exit 1 }

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

# Helper: Renders square SVG at target size into 32-bit RGBA PNG
function Export-SquareAsset {
    param([string]$SourceSvg, [string]$FileName, [int]$Size)
    $outPath = Join-Path $OutDir $FileName
    magick -background none -density 512 $SourceSvg -resize "${Size}x${Size}" "PNG32:$outPath"
}

# Helper: Renders rectangular asset (WideTile / SplashScreen) with centered square icon
function Export-RectAsset {
    param([string]$SourceSvg, [string]$FileName, [int]$Width, [int]$Height, [double]$IconRatio = 0.65)
    $outPath = Join-Path $OutDir $FileName
    $iconSize = [math]::Round($Height * $IconRatio)
    magick -background none -density 512 $SourceSvg -resize "${iconSize}x${iconSize}" `
        -gravity center -extent "${Width}x${Height}" "PNG32:$outPath"
}

Write-Host "Generating complete MSIX asset suite in $OutDir..." -ForegroundColor Cyan

$scales = @{ "100" = 1.0; "125" = 1.25; "150" = 1.5; "200" = 2.0; "400" = 4.0 }

# 1. StoreLogo (Base: 50x50) + Unqualified Fallback
Export-SquareAsset $SvgPath "StoreLogo.png" 50
foreach ($scale in $scales.Keys) {
    $dim = [math]::Round(50 * $scales[$scale], [MidpointRounding]::AwayFromZero)
    Export-SquareAsset $SvgPath "StoreLogo.scale-$scale.png" $dim
}

# 2. SmallTile / Square71x71Logo (Base: 71x71) + Unqualified Fallback
Export-SquareAsset $SvgPath "SmallTile.png" 71
foreach ($scale in $scales.Keys) {
    $dim = [math]::Round(71 * $scales[$scale], [MidpointRounding]::AwayFromZero)
    Export-SquareAsset $SvgPath "SmallTile.scale-$scale.png" $dim
}

# 3. Square150x150Logo - Medium Tile (Base: 150x150) + Unqualified Fallback
Export-SquareAsset $SvgPath "Square150x150Logo.png" 150
foreach ($scale in $scales.Keys) {
    $dim = [math]::Round(150 * $scales[$scale], [MidpointRounding]::AwayFromZero)
    Export-SquareAsset $SvgPath "Square150x150Logo.scale-$scale.png" $dim
}

# 4. Wide310x150Logo - Wide Tile (Base: 310x150) + Unqualified Fallback
Export-RectAsset $SvgPath "Wide310x150Logo.png" 310 150 0.65
foreach ($scale in $scales.Keys) {
    $w = [math]::Round(310 * $scales[$scale], [MidpointRounding]::AwayFromZero)
    $h = [math]::Round(150 * $scales[$scale], [MidpointRounding]::AwayFromZero)
    Export-RectAsset $SvgPath "Wide310x150Logo.scale-$scale.png" $w $h 0.65
}

# 5. LargeTile / Square310x310Logo (Base: 310x310) + Unqualified Fallback
Export-SquareAsset $SvgPath "LargeTile.png" 310
foreach ($scale in $scales.Keys) {
    $dim = [math]::Round(310 * $scales[$scale], [MidpointRounding]::AwayFromZero)
    Export-SquareAsset $SvgPath "LargeTile.scale-$scale.png" $dim
}

# 6. SplashScreen (Base: 620x300) + Unqualified Fallback
Export-RectAsset $SvgPath "SplashScreen.png" 620 300 0.50
foreach ($scale in $scales.Keys) {
    $w = [math]::Round(620 * $scales[$scale], [MidpointRounding]::AwayFromZero)
    $h = [math]::Round(300 * $scales[$scale], [MidpointRounding]::AwayFromZero)
    Export-RectAsset $SvgPath "SplashScreen.scale-$scale.png" $w $h 0.50
}

# 7. BadgeLogo (Base: 24x24) + Unqualified Fallback (Optional lockscreen/taskbar badge)
Export-SquareAsset $BadgeSvgPath "BadgeLogo.png" 24
foreach ($scale in $scales.Keys) {
    $dim = [math]::Round(24 * $scales[$scale], [MidpointRounding]::AwayFromZero)
    Export-SquareAsset $BadgeSvgPath "BadgeLogo.scale-$scale.png" $dim
}

# 8. Square44x44Logo - Base Fallback + Scale variants (Base: 44x44)
Export-SquareAsset $SvgPath "Square44x44Logo.png" 44
foreach ($scale in $scales.Keys) {
    $dim = [math]::Round(44 * $scales[$scale], [MidpointRounding]::AwayFromZero)
    Export-SquareAsset $SvgPath "Square44x44Logo.scale-$scale.png" $dim
}

# 9. Square44x44Logo - TargetSize, Unplated, and LightUnplated variants
$targetSizes = @(16, 20, 24, 32, 40, 48, 64, 96, 256)
foreach ($ts in $targetSizes) {
    Export-SquareAsset $SvgPath      "Square44x44Logo.targetsize-$ts.png" $ts
    Export-SquareAsset $SvgPath      "Square44x44Logo.altform-unplated_targetsize-$ts.png" $ts
    Export-SquareAsset $LightSvgPath "Square44x44Logo.altform-lightunplated_targetsize-$ts.png" $ts
}

Write-Host "Done! Generated all MSIX assets (including fallbacks)." -ForegroundColor Green
