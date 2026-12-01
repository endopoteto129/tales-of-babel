Add-Type -AssemblyName System.Drawing

$source = @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

public static class PaintF1 {
  static readonly Size Target = new Size(1408, 1152);
  static Bitmap Cover(string path, int dx, int dy) {
    using (var src = new Bitmap(path)) {
      float scale = Math.Max((float)Target.Width / src.Width, (float)Target.Height / src.Height);
      int w = (int)Math.Ceiling(src.Width * scale), h = (int)Math.Ceiling(src.Height * scale);
      using (var expanded = new Bitmap(w, h, PixelFormat.Format32bppArgb)) {
        using (var g = Graphics.FromImage(expanded)) {
          g.InterpolationMode = InterpolationMode.HighQualityBicubic;
          g.DrawImage(src, new Rectangle(0, 0, w, h));
        }
        int left = Math.Max(0, Math.Min(w - Target.Width, (w - Target.Width) / 2 + dx));
        int top = Math.Max(0, Math.Min(h - Target.Height, (h - Target.Height) / 2 + dy));
        var result = new Bitmap(Target.Width, Target.Height, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(result)) g.DrawImage(expanded, new Rectangle(0, 0, Target.Width, Target.Height), new Rectangle(left, top, Target.Width, Target.Height), GraphicsUnit.Pixel);
        return result;
      }
    }
  }
  public static void Build(string root, string guidePath, string maskPath) {
    using (var guide = new Bitmap(guidePath))
    using (var mask = new Bitmap(maskPath))
    using (var grass = Cover(root + "\\source_grass_imagegen.png", 43, 0))
    using (var forest = Cover(root + "\\source_forest_imagegen.png", -71, 12))
    using (var water = Cover(root + "\\source_water_imagegen.png", 0, -116))
    using (var output = new Bitmap(Target.Width, Target.Height, PixelFormat.Format32bppArgb)) {
      for (int y = 0; y < Target.Height; y++) for (int x = 0; x < Target.Width; x++) {
        Color m = mask.GetPixel(x,y), g = guide.GetPixel(x,y);
        if (g.A == 0 || (m.R < 20 && m.G < 20 && m.B < 20)) continue;
        Color c;
        if (m.B > m.R + 40 && m.B > m.G + 15) c = water.GetPixel(x,y);
        else if (Math.Abs(m.R-m.G) < 8 && Math.Abs(m.G-m.B) < 8 && m.R > 45 && m.R < 220) {
          Color f = forest.GetPixel(x,y);
          c = Color.FromArgb(255, (int)(f.R*.78 + g.R*.22), (int)(f.G*.78 + g.G*.22), (int)(f.B*.78 + g.B*.22));
        } else c = grass.GetPixel(x,y);
        if (g.R > g.G + 18 && g.G > g.B + 12 && g.R > 105 && g.B < 125) c = Color.FromArgb(255,g.R,g.G,g.B);
        output.SetPixel(x,y,c);
      }
      output.Save(root + "\\f1.png", ImageFormat.Png);
      using (var compare = new Bitmap(1408, 610, PixelFormat.Format32bppArgb))
      using (var cg = Graphics.FromImage(compare))
      using (var font = new Font("Arial", 14)) {
        cg.Clear(Color.FromArgb(24,30,25)); cg.InterpolationMode = InterpolationMode.HighQualityBicubic;
        cg.DrawImage(guide, new Rectangle(0,34,704,576)); cg.DrawImage(output, new Rectangle(704,34,704,576));
        cg.DrawString("guide_f1", font, Brushes.Honeydew, 12, 10); cg.DrawString("paint f1", font, Brushes.Honeydew, 716, 10);
        compare.Save(root + "\\f1_compare.png", ImageFormat.Png);
      }
    }
  }
}
'@

Add-Type -TypeDefinition $source -ReferencedAssemblies System.Drawing
$here = Split-Path -Parent $PSCommandPath
$guide = Join-Path (Split-Path -Parent (Split-Path -Parent $here)) 'paint\guides\guide_f1.png'
$mask = Join-Path (Split-Path -Parent (Split-Path -Parent $here)) 'paint\guides\mask_f1.png'
[PaintF1]::Build($here, $guide, $mask)
