"""conv.py <raw.png> <out.png> [stand_h=64] [cell=96]

Codex raw (4x4 grid of poses on magenta) -> mystic sheet: 16 square cells in one row, right-facing,
transparent, feet at the bottom centre of each cell. One scale for the whole sheet (standing pose = stand_h px),
so jumps/crouches keep their relative size. Frames that would not fit are shrunk to fit (reported).
Also writes <out>_preview.png (3x, dark background, frame numbers) and <out>_anim.gif.
"""
import sys, site
sys.path.insert(0, site.getusersitepackages())
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

raw, out = sys.argv[1:3]
STAND = int(sys.argv[3]) if len(sys.argv) > 3 else 64
CELL = int(sys.argv[4]) if len(sys.argv) > 4 else 96
INK = np.array([32, 29, 41])

a = np.asarray(Image.open(raw).convert('RGB')).astype(np.int32)
R, G, B = a[..., 0], a[..., 1], a[..., 2]
mag = (R > 140) & (B > 140) & (G < 130) & (np.abs(R - B) < 100)
fg = ndimage.binary_opening(~mag, np.ones((3, 3)))
H, W = fg.shape

# grid: split by projection valleys if possible, else equal quarters
def cuts(prof, n, length):
    eq = [round(length * i / n) for i in range(n + 1)]
    res = [0]
    for i in range(1, n):
        lo, hi = eq[i] - length // (3 * n), eq[i] + length // (3 * n)
        seg = prof[lo:hi]
        res.append(lo + int(np.argmin(seg)))
    return res + [length]
cy = cuts(fg.sum(1), 4, H); cx = cuts(fg.sum(0), 4, W)

frames = []
for gy in range(4):
    for gx in range(4):
        y0, y1, x0, x1 = cy[gy], cy[gy + 1], cx[gx], cx[gx + 1]
        m = fg[y0:y1, x0:x1].copy()
        lab, k = ndimage.label(m)
        if k:
            sizes = ndimage.sum(m, lab, range(1, k + 1))
            big = max(sizes)
            keep = [i + 1 for i, s in enumerate(sizes) if s >= max(40, big * 0.02)]
            m = np.isin(lab, keep)
        m &= ~ndimage.binary_dilation(mag[y0:y1, x0:x1], np.ones((3, 3)))
        ys, xs = np.nonzero(m)
        if len(ys) == 0:
            frames.append(None); continue
        by0, by1, bx0, bx1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        mm = m[by0:by1, bx0:bx1]
        rgb = a[y0 + by0:y0 + by1, x0 + bx0:x0 + bx1]
        # foot x: centre of the lowest 25% of the figure
        lo = mm[int(mm.shape[0] * 0.75):]
        fx = np.nonzero(lo)[1].mean() if lo.any() else mm.shape[1] / 2
        frames.append((rgb, mm, fx))

hs = [f[1].shape[0] for i, f in enumerate(frames) if f is not None and i in (0, 13, 14)]
s = STAND / float(np.median(hs))
print('raw grid y', cy, 'x', cx, '| scale %.3f' % s)

sheet = np.zeros((CELL, CELL * 16, 4), np.uint8)
notes = []
for i, f in enumerate(frames):
    if f is None:
        notes.append(f'{i}:empty'); continue
    rgb, mm, fx = f
    k = s
    h, w = mm.shape
    if h * k > CELL - 1 or w * k > CELL - 2:
        k = min((CELL - 1) / h, (CELL - 2) / w)
        notes.append(f'{i}:shrunk {k / s:.2f}')
    nw, nh = max(1, round(w * k)), max(1, round(h * k))
    pre = np.dstack([rgb * mm[..., None], mm * 255]).astype(np.uint8)
    p = np.asarray(Image.fromarray(pre, 'RGBA').resize((nw, nh), Image.BOX)).astype(np.float32)
    al = p[..., 3] / 255
    col = p[..., :3] / np.maximum(al[..., None], 1e-3)
    keep = al > 0.28
    tile = np.zeros((CELL, CELL, 4), np.uint8)
    ty = CELL - 1 - nh
    tx = int(round(CELL / 2 - fx * k))
    tx = min(max(tx, 1), CELL - 1 - nw)
    sub = tile[ty:ty + nh, tx:tx + nw]
    sub[keep, :3] = col[keep].clip(0, 255)
    sub[keep, 3] = 255
    # pink spill on the rim -> ink
    op = tile[..., 3] > 0
    edge = op & ndimage.binary_dilation(~op)
    r, g, b = [tile[..., c].astype(int) for c in range(3)]
    spill = edge & (r - g > 40) & (b - g > 40)
    tile[spill, :3] = INK
    edge = op & ndimage.binary_dilation(~op)
    tile[edge, :3] = (tile[edge, :3] * 0.35 + INK * 0.65).astype(np.uint8)
    sheet[:, i * CELL:(i + 1) * CELL] = tile

al = sheet[..., 3] > 0
q = np.asarray(Image.fromarray(sheet[..., :3]).quantize(64, method=Image.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB'))
fin = np.zeros_like(sheet); fin[..., :3] = q; fin[..., 3] = al * 255
Image.fromarray(fin, 'RGBA').save(out)

# preview
pv = Image.new('RGBA', (CELL * 16 * 2 // 2 * 1, CELL), (24, 22, 34, 255))
big = Image.new('RGBA', (CELL * 8 * 3, CELL * 2 * 3 + 24), (24, 22, 34, 255))
img = Image.fromarray(fin, 'RGBA')
d = ImageDraw.Draw(big)
for i in range(16):
    c = img.crop((i * CELL, 0, (i + 1) * CELL, CELL)).resize((CELL * 3, CELL * 3), Image.NEAREST)
    x, y = (i % 8) * CELL * 3, (i // 8) * (CELL * 3 + 12)
    big.alpha_composite(c, (x, y + 12)); d.text((x + 4, y), str(i), fill=(255, 255, 255, 255))
big.save(out[:-4] + '_preview.png')
gif = []
for i in list(range(16)) + [15] * 4:
    c = Image.new('RGBA', (CELL * 3, CELL * 3), (24, 22, 34, 255))
    c.alpha_composite(img.crop((i * CELL, 0, (i + 1) * CELL, CELL)).resize((CELL * 3, CELL * 3), Image.NEAREST))
    gif.append(c.convert('RGB'))
gif[0].save(out[:-4] + '_anim.gif', save_all=True, append_images=gif[1:], duration=110, loop=0)
print('ok', out, ' '.join(notes))
