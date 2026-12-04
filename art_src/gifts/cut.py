"""cut.py raw_sheet.png outdir sheet.png : 4x3 props on magenta -> gift_<id>.png 48x48 + preview sheet."""
import sys, site
sys.path.insert(0, site.getusersitepackages())
import numpy as np
from PIL import Image
from scipy import ndimage
import os
IDS = os.environ.get('IDS', 'g_nine_bird g_jin_pipe g_angie_bookmark g_john_wrap g_sona_cloth g_ren_lion g_angie_starmap g_pots_cloth g_nine_book g_sona_driver g_john_warmer g_nine_musicbox').split()
NC, NR = map(int, os.environ.get('GRID', '4 3').split())
src, outdir, sheetp = sys.argv[1:4]
a = np.asarray(Image.open(src).convert('RGB')).astype(np.int32)
H, W, _ = a.shape
mag = (a[..., 0] > 170) & (a[..., 2] > 170) & (a[..., 1] < 110)
fg = ndimage.binary_opening(~mag, np.ones((3, 3)))
lab, k = ndimage.label(fg)
sizes = ndimage.sum(fg, lab, range(1, k + 1))
objs = ndimage.find_objects(lab)
cells = {i: [] for i in range(NC * NR)}
for i, sl in enumerate(objs):
    if sizes[i] < 40: continue
    cy = (sl[0].start + sl[0].stop) / 2; cx = (sl[1].start + sl[1].stop) / 2
    cells[min(int(cy / (H / NR)), NR - 1) * NC + min(int(cx / (W / NC)), NC - 1)].append(i + 1)
boxes = []
for c in range(NC * NR):
    m = np.isin(lab, cells[c]); ys, xs = np.nonzero(m)
    boxes.append((m, ys.min(), ys.max() + 1, xs.min(), xs.max() + 1))
big = max(max(b[2] - b[1], b[4] - b[3]) for b in boxes)
sc = (1 / float(os.environ['PPD'])) if 'PPD' in os.environ else (float(sys.argv[4]) / big if len(sys.argv) > 4 else 42 / big)  # one scale for every item so relative sizes stay
print('scale', 1 / sc, 'raw px per dot')
tiles = []
for c, (m, y0, y1, x0, x1) in enumerate(boxes):
    m = ndimage.binary_fill_holes(m) & ~ndimage.binary_dilation(mag, np.ones((7, 7)))  # drop magenta fringe
    crop = a[y0:y1, x0:x1].astype(np.float32); al = m[y0:y1, x0:x1].astype(np.float32)
    w = max(1, round((x1 - x0) * sc)); h = max(1, round((y1 - y0) * sc))
    pre = np.dstack([crop * al[..., None], al * 255]).clip(0, 255).astype(np.uint8)
    im = Image.fromarray(pre, 'RGBA').resize((w, h), Image.BOX)
    p = np.asarray(im).astype(np.float32)
    al2 = p[..., 3] / 255; rgb = p[..., :3] / np.maximum(al2[..., None], 1e-3)
    keep = al2 > 0.45
    rgbim = Image.fromarray(rgb.clip(0, 255).astype(np.uint8))
    q = np.asarray(rgbim.quantize(20, method=Image.MEDIANCUT).convert('RGB'))
    out = np.zeros((h, w, 4), np.uint8); out[..., :3] = q; out[..., 3] = keep * 255
    tile = Image.new('RGBA', (48, 48), (0, 0, 0, 0))
    tile.alpha_composite(Image.fromarray(out, 'RGBA'), ((48 - w) // 2, 46 - h))
    t = np.asarray(tile).copy(); op = t[..., 3] > 0; o = t.copy()
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):  # 1px dark selective outline
        sh = np.roll(np.roll(t, dy, 0), dx, 1); ring = ~op & (sh[..., 3] > 0) & (o[..., 3] == 0)
        o[ring, :3] = (sh[ring, :3] * 0.3 + np.array([20, 12, 14]) * 0.7).astype(np.uint8); o[ring, 3] = 255
    tile = Image.fromarray(o, 'RGBA')
    tile.save(f'{outdir}/gift_{IDS[c]}.png'); tiles.append(tile)
    print(IDS[c], w, h)
sh = Image.new('RGBA', (NC * 52 + 4, NR * 52 + 4), (70, 90, 70, 255))
for c, t in enumerate(tiles): sh.alpha_composite(t, (4 + (c % NC) * 52, 4 + (c // NC) * 52))
sh.resize((sh.width * 4, sh.height * 4), Image.NEAREST).save(sheetp)
