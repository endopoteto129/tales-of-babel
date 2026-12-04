"""conv.py <raw strip> <walk sheet chara_<id>.png> <out> [n=6]
Finds n figures left->right on magenta, one uniform scale so frame 1 matches the walk sheet's front stand
height, keeps the shared ground line (so hops stay), feet centred like the walk frame, 32x48 frames side by side."""
import sys, site
sys.path.insert(0, site.getusersitepackages())
import numpy as np
from PIL import Image
from scipy import ndimage
raw, walk, out = sys.argv[1:4]; n = int(sys.argv[4]) if len(sys.argv) > 4 else 6
wk = np.asarray(Image.open(walk).convert('RGBA'))
st = wk[0:48, 32:64, 3] > 0; wy, wx = np.nonzero(st)
wh = wy.max() - wy.min() + 1; wbot = wy.max(); wcx = (wx.min() + wx.max() + 1) / 2
a = np.asarray(Image.open(raw).convert('RGB')).astype(np.int32)
R, G, B = a[..., 0], a[..., 1], a[..., 2]
mag = (R > 150) & (B > 150) & (G < 120) & (np.abs(R - B) < 90)
fg = ndimage.binary_opening(~mag, np.ones((3, 3)))
cols = ndimage.binary_closing(fg.any(0), np.ones(9)); lab, k = ndimage.label(cols)
spans = sorted([np.nonzero(lab == i)[0] for i in range(1, k + 1)], key=lambda s: -len(s))[:n]
spans.sort(key=lambda s: s[0]); assert len(spans) == n, len(spans)
boxes = []
for s in spans:
    ys, xs = np.nonzero(fg[:, s[0]:s[-1] + 1]); boxes.append((ys.min(), ys.max() + 1, s[0] + xs.min(), s[0] + xs.max() + 1))
sc = wh / (boxes[0][1] - boxes[0][0])
ground = int(np.median([b[1] for b in boxes[:-1]]))
print('scale %.2f raw px/dot' % (1 / sc))
sheet = np.zeros((48, 32 * n, 4), np.uint8)
for i, (y0, y1, x0, x1) in enumerate(boxes):
    mm = fg[y0:y1, x0:x1] & ~ndimage.binary_dilation(mag[y0:y1, x0:x1], np.ones((5, 5)))
    w, h = max(1, round((x1 - x0) * sc)), max(1, round((y1 - y0) * sc))
    pre = np.dstack([a[y0:y1, x0:x1] * mm[..., None], mm * 255]).astype(np.uint8)
    p = np.asarray(Image.fromarray(pre, 'RGBA').resize((w, h), Image.BOX)).astype(np.float32)
    al = p[..., 3] / 255; rgb = p[..., :3] / np.maximum(al[..., None], 1e-3); keep = al > 0.45
    lift = round((ground - y1) * sc)
    ty = wbot + 1 - h - lift; tx = int(round(wcx - w / 2))
    tile = np.zeros((48, 32, 4), np.uint8)
    for yy in range(h):
        for xx in range(w):
            if keep[yy, xx] and 0 <= ty + yy < 48 and 0 <= tx + xx < 32:
                tile[ty + yy, tx + xx, :3] = rgb[yy, xx].clip(0, 255); tile[ty + yy, tx + xx, 3] = 255
    op = tile[..., 3] > 0; edge = op & ndimage.binary_dilation(~op)
    tile[edge, :3] = (tile[edge, :3] * 0.35 + np.array([32, 29, 41]) * 0.65).astype(np.uint8)
    sheet[:, i * 32:(i + 1) * 32] = tile
al = sheet[..., 3] > 0
q = np.asarray(Image.fromarray(sheet[..., :3]).quantize(40, method=Image.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB'))
fin = np.zeros_like(sheet); fin[..., :3] = q; fin[..., 3] = al * 255
Image.fromarray(fin, 'RGBA').save(out); print('ok', out)
