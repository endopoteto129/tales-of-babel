Add-Type -AssemblyName System.Drawing
$dir = $PSScriptRoot
$left = [System.Drawing.Bitmap]::FromFile((Join-Path $dir '..\_before_hd\grass.png'))
$right = [System.Drawing.Bitmap]::FromFile((Join-Path $dir 'grass_hd.png'))
$out = [System.Drawing.Bitmap]::new(($left.Width + $right.Width + 4) * 4, [Math]::Max($left.Height,$right.Height) * 4, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($y=0; $y -lt $left.Height; $y++) { for ($x=0; $x -lt $left.Width; $x++) { $c=$left.GetPixel($x,$y); for($dy=0;$dy -lt 4;$dy++){for($dx=0;$dx -lt 4;$dx++){$out.SetPixel($x*4+$dx,$y*4+$dy,$c)}} } }
for ($y=0; $y -lt $right.Height; $y++) { for ($x=0; $x -lt $right.Width; $x++) { $c=$right.GetPixel($x,$y); for($dy=0;$dy -lt 4;$dy++){for($dx=0;$dx -lt 4;$dx++){$out.SetPixel(($left.Width+4+$x)*4+$dx,$y*4+$dy,$c)}} } }
$left.Dispose(); $right.Dispose(); $out.Save((Join-Path $dir 'grass_hd_comparison_4x.png'),[System.Drawing.Imaging.ImageFormat]::Png); $out.Dispose()
