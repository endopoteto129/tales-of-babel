"""conv_fit.py <raw> <orig> <out> : for raws whose grid doesn't match. Finds sprites per row (left->right),
scales each uniformly to the original frame's height (BOX), aligns feet to the original frame."""
import sys, site
sys.path.insert(0, site.getusersitepackages())
import numpy as np
from PIL import Image
from scipy import ndimage
raw, orig, out = sys.argv[1:4]
o = np.asarray(Image.open(orig).convert('RGBA'))
cell = o.shape[1] // 8; rows = o.shape[0] // cell
a = np.asarray(Image.open(raw).convert('RGB')).astype(np.int32)
R, G, B = a[..., 0], a[..., 1], a[..., 2]
mag = (R > 150) & (B > 150) & (G < 120) & (np.abs(R - B) < 90)
fg = ndimage.binary_opening(~mag, np.ones((3, 3)))
# rows of the raw by horizontal projection
rowband = np.array_split(np.arange(a.shape[0]), rows)
res = np.zeros_like(o)
for ry in range(rows):
    band = fg[rowband[ry][0]:rowband[ry][-1] + 1]
    cols = ndimage.binary_closing(band.any(0), np.ones(15))
    lab, k = ndimage.label(cols)
    spans = [np.nonzero(lab == i)[0] for i in range(1, k + 1)]
    spans = [s for s in spans if len(s) > 20]
    ofr = [cx for cx in range(8) if (o[ry*cell:(ry+1)*cell, cx*cell:(cx+1)*cell, 3] > 0).any()]
    print('row', ry, 'raw sprites', len(spans), 'orig frames', len(ofr))
    for cx, s in zip(ofr, spans):
        m = band[:, s[0]:s[-1] + 1]; ys, xs = np.nonzero(m)
        y0, y1 = ys.min() + rowband[ry][0], ys.max() + 1 + rowband[ry][0]; x0, x1 = s[0] + xs.min(), s[0] + xs.max() + 1
        mm = fg[y0:y1, x0:x1]; mm &= ~ndimage.binary_dilation(mag[y0:y1, x0:x1], np.ones((5, 5)))
        om = o[ry*cell:(ry+1)*cell, cx*cell:(cx+1)*cell, 3] > 0; oys, oxs = np.nonzero(om)
        oh = oys.max() - oys.min() + 1
        sc = oh / (y1 - y0)
        w, h = max(1, round((x1 - x0) * sc)), oh
        pre = np.dstack([a[y0:y1, x0:x1] * mm[..., None], mm * 255]).astype(np.uint8)
        p = np.asarray(Image.fromarray(pre, 'RGBA').resize((w, h), Image.BOX)).astype(np.float32)
        al = p[..., 3] / 255; rgb = p[..., :3] / np.maximum(al[..., None], 1e-3); keep = al > 0.45
        tile = np.zeros((cell, cell, 4), np.uint8)
        ty = oys.max() + 1 - h; tx = int(round((oxs.min() + oxs.max() + 1) / 2 - w / 2))
        for yy in range(h):
            for xx in range(w):
                if keep[yy, xx] and 0 <= ty + yy < cell and 0 <= tx + xx < cell:
                    tile[ty + yy, tx + xx, :3] = rgb[yy, xx].clip(0, 255); tile[ty + yy, tx + xx, 3] = 255
        # 1px dark outline where the sprite meets transparency
        op = tile[..., 3] > 0; ring = ndimage.binary_dilation(op) & ~op
        edge = op & ndimage.binary_dilation(~op)
        tile[edge, :3] = (tile[edge, :3] * 0.35 + np.array([32, 29, 41]) * 0.65).astype(np.uint8)
        res[ry*cell:(ry+1)*cell, cx*cell:(cx+1)*cell] = tile
al = res[..., 3] > 0
q = np.asarray(Image.fromarray(res[..., :3]).quantize(32, method=Image.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB'))
fin = np.zeros_like(res); fin[..., :3] = q; fin[..., 3] = al * 255
Image.fromarray(fin, 'RGBA').save(out); print('ok', out)
