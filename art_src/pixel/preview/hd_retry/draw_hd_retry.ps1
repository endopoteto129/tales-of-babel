# HDパイロットやり直し。各画素を SetPixel で置く（拡大・縮小処理は使わない）。
Add-Type -AssemblyName System.Drawing

Add-Type -AssemblyName System.Drawing
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..\..')).Path
$before = Join-Path $root 'art_src\pixel\preview\_before_hd'

function Save-Png([System.Drawing.Bitmap]$bitmap, [string]$path) {
    if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force }
    $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
}

function Put([System.Drawing.Bitmap]$bitmap, [int]$x, [int]$y, [System.Drawing.Color]$colour) {
    if ($x -ge 0 -and $x -lt $bitmap.Width -and $y -ge 0 -and $y -lt $bitmap.Height) {
        $bitmap.SetPixel($x, $y, $colour)
    }
}

function PutRect([System.Drawing.Bitmap]$bitmap, [int]$x, [int]$y, [int]$w, [int]$h, [System.Drawing.Color]$colour) {
    for ($py = $y; $py -lt ($y + $h); $py++) {
        for ($px = $x; $px -lt ($x + $w); $px++) { Put $bitmap $px $py $colour }
    }
}

function PaletteColour([System.Drawing.Bitmap]$palette, [string]$hex) {
    $want = [System.Drawing.ColorTranslator]::FromHtml($hex)
    for ($y = 0; $y -lt $palette.Height; $y++) {
        for ($x = 0; $x -lt $palette.Width; $x++) {
            $got = $palette.GetPixel($x, $y)
            if ($got.A -eq 255 -and $got.R -eq $want.R -and $got.G -eq $want.G -and $got.B -eq $want.B) { return $got }
        }
    }
    throw "Missing battle palette colour: $hex"
}

function Draw-RenFrame([System.Drawing.Bitmap]$sheet, [int]$frameX, [int]$frameY, [int]$step, [int]$facing, [hashtable]$p) {
    # 32x48。上から下までの輪郭、髪、服、マントをドット単位で積み上げる。
    $ox = $frameX * 32; $oy = $frameY * 48
    $ox = $frameX * 32; $oy = $frameY * 48
    $bob = if ($step -eq 1) { 1 } else { 0 }
    $legL = if ($step -eq 0) { -1 } elseif ($step -eq 2) { 1 } else { 0 }
    $legR = -$legL
    $side = if ($facing -eq 1) { -1 } elseif ($facing -eq 2) { 1 } else { 0 }
    # 靴と脚
    PutRect $sheet ($ox + 12 + $legL) ($oy + 38 + $bob) 5 5 $p.outline
    PutRect $sheet ($ox + 18 + $legR) ($oy + 38 + $bob) 5 5 $p.outline
    PutRect $sheet ($ox + 13 + $legL) ($oy + 37 + $bob) 3 4 $p.clothDark
    PutRect $sheet ($ox + 19 + $legR) ($oy + 37 + $bob) 3 4 $p.clothDark
    PutRect $sheet ($ox + 11 + $legL) ($oy + 42 + $bob) 6 2 $p.outline
    PutRect $sheet ($ox + 18 + $legR) ($oy + 42 + $bob) 6 2 $p.outline
    # 後ろへ流れるマント。左右向き時だけ片側を長くする。
    PutRect $sheet ($ox + 7 + $side) ($oy + 20 + $bob) 18 17 $p.outline
    PutRect $sheet ($ox + 8 + $side) ($oy + 21 + $bob) 16 15 $p.capeDark
    PutRect $sheet ($ox + 10 + $side) ($oy + 22 + $bob) 4 13 $p.capeLight
    PutRect $sheet ($ox + 20 + $side) ($oy + 24 + $bob) 3 11 $p.capeMid
    PutRect $sheet ($ox + 9 + $side) ($oy + 35 + $bob) 5 2 $p.capeDark
    PutRect $sheet ($ox + 18 + $side) ($oy + 35 + $bob) 5 2 $p.capeDark
    # 胴と腕。向き別の腕の振りだけ変える。
    PutRect $sheet ($ox + 10) ($oy + 21 + $bob) 13 16 $p.outline
    PutRect $sheet ($ox + 11) ($oy + 22 + $bob) 11 14 $p.cloth
    PutRect $sheet ($ox + 14) ($oy + 22 + $bob) 4 14 $p.clothLight
    $armOffset = if ($step -eq 0) { 1 } elseif ($step -eq 2) { -1 } else { 0 }
    $armY = $oy + 25 + $bob + $armOffset
    PutRect $sheet ($ox + 7 + $side) $armY 4 9 $p.outline
    PutRect $sheet ($ox + 8 + $side) ($armY + 1) 2 6 $p.clothDark
    PutRect $sheet ($ox + 22 + $side) ($armY + 2) 4 8 $p.outline
    PutRect $sheet ($ox + 23 + $side) ($armY + 3) 2 5 $p.clothDark
    # ベルトの金具
    PutRect $sheet ($ox + 11) ($oy + 32 + $bob) 11 2 $p.outline
    PutRect $sheet ($ox + 15) ($oy + 32 + $bob) 3 2 $p.hairLight
    # 顔と髪。正面、左、右で前髪の片側をずらす。
    PutRect $sheet ($ox + 10) ($oy + 8 + $bob) 13 14 $p.outline
    PutRect $sheet ($ox + 11) ($oy + 10 + $bob) 11 10 $p.skin
    PutRect $sheet ($ox + 9) ($oy + 7 + $bob) 15 7 $p.outline
    PutRect $sheet ($ox + 10) ($oy + 8 + $bob) 13 5 $p.hairDark
    PutRect $sheet ($ox + 12) ($oy + 8 + $bob) 7 3 $p.hair
    PutRect $sheet ($ox + 13) ($oy + 8 + $bob) 4 1 $p.hairLight
    PutRect $sheet ($ox + 9 + $side) ($oy + 12 + $bob) 3 10 $p.hairDark
    PutRect $sheet ($ox + 21 + $side) ($oy + 12 + $bob) 3 9 $p.hairDark
    PutRect $sheet ($ox + 10 + $side) ($oy + 17 + $bob) 2 7 $p.hair
    PutRect $sheet ($ox + 20 + $side) ($oy + 17 + $bob) 2 6 $p.hair
    # 目は一ドット。横向きでは見える片目だけを置く。
    if ($facing -eq 0) { Put $sheet ($ox + 13) ($oy + 15 + $bob) $p.outline; Put $sheet ($ox + 19) ($oy + 15 + $bob) $p.outline }
    if ($facing -eq 0) { Put $sheet ($ox + 13) ($oy + 15 + $bob) $p.outline; Put $sheet ($ox + 19) ($oy + 15 + $bob) $p.outline }
    elseif ($facing -eq 1) { Put $sheet ($ox + 13) ($oy + 15 + $bob) $p.outline }
    else { Put $sheet ($ox + 19) ($oy + 15 + $bob) $p.outline }
    # 頭頂の束と肩のハイライト
    PutRect $sheet ($ox + 14) ($oy + 5 + $bob) 4 3 $p.hairDark
    PutRect $sheet ($ox + 12) ($oy + 22 + $bob) 2 7 $p.clothLight
}

# battle/ren.png 内に存在する色だけを、髪・服・マントに割り当てる。
$battle = [System.Drawing.Bitmap]::FromFile((Join-Path $root 'assets\pixel\battle\ren.png'))
$battle = [System.Drawing.Bitmap]::FromFile((Join-Path $root 'assets\pixel\battle\ren.png'))
$p = @{
    outline = PaletteColour $battle '#2A1F29'; skin = PaletteColour $battle '#B4866B'
    hairDark = PaletteColour $battle '#52373B'; hair = PaletteColour $battle '#725149'; hairLight = PaletteColour $battle '#A97861'
    clothDark = PaletteColour $battle '#402B32'; cloth = PaletteColour $battle '#5C485F'; clothLight = PaletteColour $battle '#72585C'
    capeDark = PaletteColour $battle '#7D353D'; capeMid = PaletteColour $battle '#804853'; capeLight = PaletteColour $battle '#A97861'
}
$battle.Dispose()

$ren = [System.Drawing.Bitmap]::new(96,192,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($row = 0; $row -lt 4; $row++) { for ($col = 0; $col -lt 3; $col++) { Draw-RenFrame $ren $col $row $col ($row % 3) $p } }
Save-Png $ren (Join-Path $PSScriptRoot 'chara_ren_hd.png')

# 草タイル：元のアルファ形状を保ったまま、各32x32マスの内側だけに材質の描き込みを足す。
$source = [System.Drawing.Bitmap]::FromFile((Join-Path $before 'grass.png'))
$source = [System.Drawing.Bitmap]::FromFile((Join-Path $before 'grass.png'))
$grass = [System.Drawing.Bitmap]::new($source.Width,$source.Height,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($y = 0; $y -lt $source.Height; $y++) { for ($x = 0; $x -lt $source.Width; $x++) { Put $grass $x $y ($source.GetPixel($x,$y)) } }
for ($tileY = 0; $tileY -lt 15; $tileY++) {
    for ($tileX = 0; $tileX -lt 8; $tileX++) {
        for ($ly = 2; $ly -le 29; $ly++) {
            for ($lx = 2; $lx -le 29; $lx++) {
                $x = $tileX * 32 + $lx; $y = $tileY * 32 + $ly; $c = $source.GetPixel($x,$y)
                if ($c.A -ne 255) { continue }
                # 元の色が示す材質を変えず、2〜6ドット間隔の小さな陰影だけを重ねる。
                $phase = (($lx * 3 + $ly * 5 + $tileX * 7 + $tileY * 11) % 17)
                $phase = (($lx * 3 + $ly * 5 + $tileX * 7 + $tileY * 11) % 17)
                if ($c.B -gt $c.G + 18) {
                    if ($phase -eq 0 -or $phase -eq 1) { Put $grass $x $y ([System.Drawing.Color]::FromArgb(255, [Math]::Min(255,$c.R+14), [Math]::Min(255,$c.G+18), [Math]::Min(255,$c.B+20))) }
                } elseif ($c.G -gt $c.R + 9) {
                    if ($phase -eq 0) { Put $grass $x $y ([System.Drawing.Color]::FromArgb(255, [Math]::Min(255,$c.R+12), [Math]::Min(255,$c.G+16), [Math]::Min(255,$c.B+8))) }
                    elseif ($phase -eq 1) { Put $grass $x $y ([System.Drawing.Color]::FromArgb(255, [Math]::Max(0,$c.R-10), [Math]::Max(0,$c.G-12), [Math]::Max(0,$c.B-8))) }
                } else {
                    if ($phase -eq 0) { Put $grass $x $y ([System.Drawing.Color]::FromArgb(255, [Math]::Min(255,$c.R+10), [Math]::Min(255,$c.G+7), [Math]::Min(255,$c.B+4))) }
                }
            }
        }
    }
}
$source.Dispose(); Save-Png $grass (Join-Path $PSScriptRoot 'grass_hd.png')

function Make-Comparison([string]$leftPath, [string]$rightPath, [string]$outPath) {
    $left = [System.Drawing.Bitmap]::FromFile($leftPath); $right = [System.Drawing.Bitmap]::FromFile($rightPath)
    $w = ($left.Width + $right.Width + 4) * 4; $h = [Math]::Max($left.Height,$right.Height) * 4
    $out = [System.Drawing.Bitmap]::new($w,$h,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y=0; $y -lt $left.Height; $y++) { for ($x=0; $x -lt $left.Width; $x++) { $c=$left.GetPixel($x,$y); PutRect $out ($x*4) ($y*4) 4 4 $c } }
    for ($y=0; $y -lt $right.Height; $y++) { for ($x=0; $x -lt $right.Width; $x++) { $c=$right.GetPixel($x,$y); PutRect $out (($left.Width+4+$x)*4) ($y*4) 4 4 $c } }
    $left.Dispose(); $right.Dispose(); Save-Png $out $outPath; $out.Dispose()
}
Make-Comparison (Join-Path $before 'chara_ren.png') (Join-Path $PSScriptRoot 'chara_ren_hd.png') (Join-Path $PSScriptRoot 'chara_ren_hd_comparison_4x.png')
Make-Comparison (Join-Path $before 'grass.png') (Join-Path $PSScriptRoot 'grass_hd.png') (Join-Path $PSScriptRoot 'grass_hd_comparison_4x.png')
$ren.Dispose(); $grass.Dispose()
Write-Output 'Created: chara_ren_hd.png / grass_hd.png / two comparisons'
