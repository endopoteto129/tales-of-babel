"""Town walk mask: colour model from seed boxes + cleanup + manual rules.
usage: tmask.py <img> <rules.txt> <out_mask> <out_overlay>
rules: 'seed x0 y0 x1 y1' (path colour samples), 'thr N' (distance), 'add/sub x0 y0 x1 y1', 'padd/psub x,y ...',
       'start x y' (keep only the component connected to this point)"""
import sys, site
sys.path.insert(0, site.getusersitepackages())
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
img, rules, out, ovp = sys.argv[1:5]
im = Image.open(img).convert('RGB'); W, H = im.size
a = np.asarray(im).astype(np.float32)
sm = np.asarray(im.filter(ImageFilter.BoxBlur(3))).astype(np.float32)
seeds, ops, thr, start = [], [], 3.0, None
for ln in open(rules, encoding='utf-8'):
    p = ln.split('#')[0].split()
    if not p: continue
    if p[0] == 'seed': seeds.append(tuple(map(int, p[1:5])))
    elif p[0] == 'thr': thr = float(p[1])
    elif p[0] == 'start': start = (int(p[1]), int(p[2]))
    else: ops.append(p)
S = np.concatenate([sm[y0:y1, x0:x1].reshape(-1, 3) for x0, y0, x1, y1 in seeds])
mu = S.mean(0); cov = np.cov(S.T) + np.eye(3) * 25
ic = np.linalg.inv(cov)
dlt = sm - mu
dist = np.sqrt(np.einsum('...i,ij,...j->...', dlt, ic, dlt))
mk = dist < thr
mk = nd.binary_closing(mk, np.ones((9, 9)))
mk = nd.binary_opening(mk, np.ones((15, 15)))
mk = nd.binary_fill_holes(mk) & ~(nd.binary_fill_holes(mk) & ~mk & False)
m = Image.fromarray((mk * 255).astype(np.uint8), 'L'); d = ImageDraw.Draw(m)
for p in ops:
    if p[0] in ('add', 'sub'):
        x0, y0, x1, y1 = map(int, p[1:5]); d.rectangle([x0, y0, x1 - 1, y1 - 1], fill=255 if p[0] == 'add' else 0)
    elif p[0] in ('padd', 'psub'):
        pts = [tuple(map(int, q.split(','))) for q in p[1:]]; d.polygon(pts, fill=255 if p[0] == 'padd' else 0)
mk = np.asarray(m) > 0
mk[a.sum(-1) < 30] = False
if start:
    lab, n = nd.label(mk)
    mk = lab == lab[start[1], start[0]]
mk8 = (mk * 255).astype(np.uint8)
Image.fromarray(mk8, 'L').save(out)
ov = a.copy(); ov[~mk] *= 0.4
ov[mk] = ov[mk] * 0.65 + np.array([60, 255, 90]) * 0.35
ov[::48, :] = ov[::48, :] * 0.6 + 50; ov[:, ::48] = ov[:, ::48] * 0.6 + 50
Image.fromarray(ov.clip(0, 255).astype(np.uint8)).save(ovp)
print(f'walkable {mk.mean() * 100:.1f}%  model mu={mu.round(0)}')
