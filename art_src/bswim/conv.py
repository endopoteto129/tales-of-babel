"""conv.py <raw> <orig> <out> : key magenta per cell, keep sprite, align each frame's feet (bbox bottom, x centre) to the original frame, 1 palette."""
import sys, site
sys.path.insert(0, site.getusersitepackages())
import numpy as np
from PIL import Image
from scipy import ndimage
raw, orig, out = sys.argv[1:4]
o = np.asarray(Image.open(orig).convert('RGBA'))
r = Image.open(raw).convert('RGB')
if r.size != (o.shape[1], o.shape[0]):
    r = r.resize((o.shape[1], o.shape[0]), Image.NEAREST)
a = np.asarray(r).astype(np.int32)
cell = o.shape[1] // 8; rows = o.shape[0] // cell
R, G, B = a[..., 0], a[..., 1], a[..., 2]
mag = (R > 150) & (B > 150) & (G < 120) & (np.abs(R - B) < 90)
res = np.zeros_like(o)
for ry in range(rows):
    for cx in range(8):
        sl = (slice(ry * cell, (ry + 1) * cell), slice(cx * cell, (cx + 1) * cell))
        om = o[sl][..., 3] > 0
        if not om.any(): continue
        fg = ~mag[sl]
        lab, k = ndimage.label(fg, np.ones((3, 3)))
        if k == 0: continue
        sz = ndimage.sum(fg, lab, range(1, k + 1))
        keep = np.isin(lab, [i + 1 for i in range(k) if sz[i] >= 4])
        if not keep.any(): continue
        src0 = a[sl].copy()
        edge = keep & ndimage.binary_dilation(~keep, np.ones((3, 3)))
        spill = np.minimum(src0[..., 0], src0[..., 2]) - src0[..., 1]
        src0[edge & (spill > 20)] = (32, 29, 41)   # magenta-tinted rim -> ink
        inner = keep & ~edge & (spill > 35)
        src0[inner, 0] -= (spill[inner] * 0.6).astype(np.int32); src0[inner, 2] -= (spill[inner] * 0.6).astype(np.int32)
        ys, xs = np.nonzero(keep); oys, oxs = np.nonzero(om)
        dy = oys.max() - ys.max()
        dx = int(round((oxs.min() + oxs.max()) / 2 - (xs.min() + xs.max()) / 2))
        tile = np.zeros((cell, cell, 4), np.uint8)
        src = src0
        for y, x in zip(ys, xs):
            ty, tx = y + dy, x + dx
            if 0 <= ty < cell and 0 <= tx < cell:
                tile[ty, tx, :3] = src[y, x]; tile[ty, tx, 3] = 255
        res[sl] = tile
img = Image.fromarray(res, 'RGBA')
al = res[..., 3] > 0
q = np.asarray(Image.fromarray(res[..., :3]).quantize(48, method=Image.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB'))
fin = np.zeros_like(res); fin[..., :3] = q; fin[..., 3] = al * 255
Image.fromarray(fin, 'RGBA').save(out)
print('frames ok', out)
