"""swim full-body (1024x1536 RGBA) -> portrait 600x750 bust (head to hips), like assets/portraits/<id>/normal.png"""
import sys, site, os
sys.path.insert(0, site.getusersitepackages())
from PIL import Image
import numpy as np
src, dst, frac = sys.argv[1], sys.argv[2], float(sys.argv[3]) if len(sys.argv) > 3 else 0.5
im = Image.open(src).convert('RGBA')
a = np.array(im)
if a[..., 3].min() == 255:  # green-screen fallback
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    key = (g > 180) & (r < 120) & (b < 120)
    a[..., 3] = np.where(key, 0, 255)
    im = Image.fromarray(a)
al = np.array(im)[..., 3] > 16
ys, xs = np.where(al)
top, bot = ys.min(), ys.max()
ch = int((bot - top) * frac)
head = al[top:top + max(1, ch // 4)]
hx = np.where(head.any(0))[0]
cx = (hx.min() + hx.max()) / 2
cw = int(ch * 0.8)
y0 = top - int(ch * 0.03)
box = (int(cx - cw / 2), y0, int(cx - cw / 2) + cw, y0 + ch)
out = Image.new('RGBA', (cw, ch))
out.alpha_composite(im.crop(box))
out = out.resize((600, 750), Image.LANCZOS)
os.makedirs(os.path.dirname(dst), exist_ok=True)
out.save(dst, optimize=True)
print(dst, box)
