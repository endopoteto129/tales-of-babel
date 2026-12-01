"""Codexの歩行シート（マゼンタ背景、3列×4行が等間隔）を 96×192（32×48コマ）に縮める。
使い方: python3 make_walkers.py src.png out.png"""
import sys, os
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
src, dst = sys.argv[1], sys.argv[2]
a = np.array(Image.open(src).convert("RGB")).astype(np.int32)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
pink = (r > 140) & (b > 140) & (g < 0.62 * np.minimum(r, b))
H, W = pink.shape
cw, chh = W / 3, H / 4
cells = []
for row in range(4):
    for col in range(3):
        x0, y0, x1, y1 = int(col * cw), int(row * chh), int((col + 1) * cw), int((row + 1) * chh)
        m = ~pink[y0:y1, x0:x1]
        ys, xs = np.where(m)
        bx0, bx1, by0, by1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        head = m[by0:by0 + max(1, (by1 - by0) * 3 // 10), bx0:bx1]
        hx = np.where(head.any(axis=0))[0]
        cx = bx0 + (hx.min() + hx.max()) / 2
        rgba = np.dstack([a[y0:y1, x0:x1], np.where(m, 255, 0)]).astype(np.uint8)
        cells.append((Image.fromarray(rgba, "RGBA"), (bx0, by0, bx1, by1), cx))
k = 44.0 / max(c[1][3] - c[1][1] for c in cells)
out = Image.new("RGBA", (96, 192), (0, 0, 0, 0))
import make_sprites as ms  # noqa: E402  (shrink を共用)
for i, (im, (bx0, by0, bx1, by1), cx) in enumerate(cells):
    row, col = divmod(i, 3)
    crop = im.crop((bx0, by0, bx1, by1))
    w, h = round(crop.width * k), round(crop.height * k)
    spr = ms.shrink(crop, w, h)
    px = col * 32 + 16 - round((cx - bx0) * k)
    py = row * 48 + 47 - spr.height
    tile = Image.new("RGBA", (96, 192), (0, 0, 0, 0))
    tile.alpha_composite(spr, (max(col * 32, min(px, col * 32 + 32 - spr.width)), py))
    # 隣のコマにはみ出さないよう切り取る
    out.alpha_composite(tile.crop((col * 32, row * 48, col * 32 + 32, row * 48 + 48)), (col * 32, row * 48))
o = np.array(out).astype(np.int32)
pinkish = (o[..., 0] > 120) & (o[..., 2] > 120) & (o[..., 1] < 0.6 * np.minimum(o[..., 0], o[..., 2]))
o[pinkish] = 0
out = Image.fromarray(o.astype(np.uint8), "RGBA")
# シート全体で色をそろえ、風景に負けないよう少し明るく
from PIL import ImageEnhance
al = out.split()[3]
rgb = ImageEnhance.Brightness(out.convert("RGB")).enhance(1.18)
rgb = ImageEnhance.Contrast(rgb).enhance(1.08)
rgb = rgb.quantize(colors=48, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
out = Image.merge("RGBA", (*rgb.split(), al))
out.save(dst)
print(dst)
