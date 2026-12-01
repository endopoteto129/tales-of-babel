"""Codexの塗り分け（白=歩ける 黒=通れない 赤=空 青=門）から、1マス=32ドットの地形文字列を作る。
道が少しでもかかるマスは歩けるようにする（細い道に見えない壁を作らないため）。
使い方: python3 grid_from_mask.py mask.png out.txt [walk_share=0.2]"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage
mask, out = sys.argv[1], sys.argv[2]
share = float(sys.argv[3]) if len(sys.argv) > 3 else 0.2
m = np.array(Image.open(mask).convert("RGB")).astype(int)
white = m.sum(2) > 600
red = (m[..., 0] > 200) & (m[..., 1] < 60) & (m[..., 2] < 60)
blue = (m[..., 2] > 200) & (m[..., 0] < 60)
lab, n = ndimage.label(white)
sizes = ndimage.sum(white, lab, range(1, n + 1))
keep = np.isin(lab, np.where(sizes > 900)[0] + 1)   # 窓や屋台の下などの小さな白は無視
H, W = m.shape[0] // 32, m.shape[1] // 32
rows = []
for y in range(H):
    r = ""
    for x in range(W):
        sl = (slice(y * 32, y * 32 + 32), slice(x * 32, x * 32 + 32))
        if blue[sl].mean() > 0.25:
            r += "+"
        elif keep[sl].mean() > share:
            r += "."
        elif red[sl].mean() > 0.5:
            r += " "
        else:
            r += "#"
    rows.append(r)
open(out, "w").write("\n".join(rows))
print(out, W, H)
