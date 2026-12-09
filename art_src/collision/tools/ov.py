"""ov.py grids.json <key> <painting> <out.png> [rowsfile] : painting + grid overlay.
green = walkable, red = blocked (#To~ WHKZ), blue = gate +, yellow = solid object (CMNF?BS), labels every 4 cells."""
import sys, site, json
sys.path.insert(0, site.getusersitepackages())
import numpy as np
from PIL import Image, ImageDraw
g = json.load(open(sys.argv[1], encoding='utf-8'))
key, paint, out = sys.argv[2:5]
rows = g[key]['rows'] if len(sys.argv) < 6 else open(sys.argv[5], encoding='utf-8').read().split('\n')
W, H = len(rows[0]), len(rows)
im = Image.open(paint).convert('RGB').resize((W * 32, H * 32), Image.LANCZOS)
a = np.asarray(im).astype(np.float32)
for y, r in enumerate(rows):
    for x, c in enumerate(r):
        sl = a[y * 32:(y + 1) * 32, x * 32:(x + 1) * 32]
        if c in '#To~ WHKZ': col, k = (60, 0, 0), 0.62
        elif c == '+': col, k = (60, 120, 255), 0.5
        elif c in 'CMNF?BS': col, k = (255, 230, 40), 0.45
        else: col, k = (0, 0, 0), 0.0
        sl[:] = sl * (1 - k) + np.array(col) * k
o = Image.fromarray(a.clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(o)
for x in range(0, W * 32, 32): d.line([(x, 0), (x, H * 32)], fill=(0, 0, 0), width=1)
for y in range(0, H * 32, 32): d.line([(0, y), (W * 32, y)], fill=(0, 0, 0), width=1)
for x in range(0, W, 2):
    for y in range(0, H, 2): d.text((x * 32 + 2, y * 32 + 1), f'{x},{y}', fill=(255, 255, 255))
for y, r in enumerate(rows):
    for x, c in enumerate(r):
        if c not in '#.  ,:"': d.text((x * 32 + 12, y * 32 + 10), c, fill=(0, 0, 0))
o.save(out)
