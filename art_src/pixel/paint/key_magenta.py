"""Codexの1枚絵（空=マゼンタ）を、ゲーム用の透明PNGにする。
使い方: python3 key_magenta.py in.png out.png [W H]   （W×H マス、1マス=32ドットに合わせて縮尺）"""
import sys
import numpy as np
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGB")
if len(sys.argv) > 4:
    im = im.resize((int(sys.argv[3]) * 32, int(sys.argv[4]) * 32), Image.NEAREST)
a = np.array(im).astype(np.int32)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
pink = (r > 140) & (b > 140) & (g < 0.62 * np.minimum(r, b))
alpha = np.where(pink, 0, 255).astype(np.uint8)
# 孤立した点を消す（3×3で不透明が2つ以下）
op = alpha > 0
pad = np.pad(op, 1)
cnt = sum(pad[1 + dy:pad.shape[0] - 1 + dy, 1 + dx:pad.shape[1] - 1 + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1))
alpha[op & (cnt <= 3)] = 0
out = np.dstack([a.astype(np.uint8), alpha])
out[alpha == 0, :3] = 0
Image.fromarray(out, "RGBA").save(dst)
print(dst, im.size)
