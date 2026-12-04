"""Town walk mask = low-saturation paving + small-hole fill + manual rules.
usage: tmask2.py <img> <rules.txt> <out_mask> <out_overlay>
rules: 'smax N' 'vmin N' 'blur N' 'hole N'(max hole px to fill) 'start x y',
       'add/sub x0 y0 x1 y1', 'padd/psub x,y ...', 'line W x,y x,y ...', 'ell/esub cx cy rx ry'"""
import sys, site
sys.path.insert(0, site.getusersitepackages())
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
img, rules, out, ovp = sys.argv[1:5]
P = {'multi': 0, 'thr': 1.5, 'blur': 3, 'hole': 6000}
seeds = []
ops, start = [], (768, 1000)
for ln in open(rules, encoding='utf-8'):
    p = ln.split('#')[0].split()
    if not p: continue
    if p[0] in P: P[p[0]] = float(p[1])
    elif p[0] == 'seed': seeds.append(tuple(map(int, p[1:5])))
    elif p[0] == 'start': start = (int(p[1]), int(p[2]))
    else: ops.append(p)
im = Image.open(img).convert('RGB'); W, H = im.size
sm = np.asarray(im.filter(ImageFilter.BoxBlur(int(P['blur'])))).astype(np.float32)
multi = P.get('multi', 0)
if multi:
    mk = np.zeros(sm.shape[:2], bool)
    for x0, y0, x1, y1 in seeds:
        S = sm[y0:y1, x0:x1].reshape(-1, 3); mu = S.mean(0); ic = np.linalg.inv(np.cov(S.T) + np.eye(3) * 25)
        dl = sm - mu; mk |= np.sqrt(np.einsum('...i,ij,...j->...', dl, ic, dl)) < P['thr']
else:
    S = np.concatenate([sm[y0:y1, x0:x1].reshape(-1, 3) for x0, y0, x1, y1 in seeds])
    mu = S.mean(0); ic = np.linalg.inv(np.cov(S.T) + np.eye(3) * 25)
    dl = sm - mu
    mk = np.sqrt(np.einsum('...i,ij,...j->...', dl, ic, dl)) < P['thr']
mk = nd.binary_closing(mk, np.ones((9, 9)))
mk = nd.binary_opening(mk, np.ones((15, 15)))
holes = nd.binary_fill_holes(mk) & ~mk
lab, n = nd.label(holes)
if n:
    sizes = nd.sum(holes, lab, range(1, n + 1))
    small = np.isin(lab, np.where(sizes < P['hole'])[0] + 1)
    mk |= small
m = Image.fromarray((mk * 255).astype(np.uint8), 'L'); d = ImageDraw.Draw(m)
for p in ops:
    k = p[0]; v = 255 if k in ('add', 'padd', 'line', 'ell') else 0
    if k in ('add', 'sub'):
        x0, y0, x1, y1 = map(int, p[1:5]); d.rectangle([x0, y0, x1 - 1, y1 - 1], fill=v)
    elif k in ('padd', 'psub'):
        d.polygon([tuple(map(int, q.split(','))) for q in p[1:]], fill=v)
    elif k in ('line', 'lsub'):
        w = int(p[1]); pts = [tuple(map(int, q.split(','))) for q in p[2:]]
        d.line(pts, fill=255 if k == 'line' else 0, width=w, joint='curve')
        for q in pts: d.ellipse([q[0] - w // 2, q[1] - w // 2, q[0] + w // 2, q[1] + w // 2], fill=255 if k == 'line' else 0)
    elif k in ('ell', 'esub'):
        cx, cy, rx, ry = map(int, p[1:5]); d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=v)
mk = np.asarray(m) > 0
a = np.asarray(im).astype(np.float32)
mk[a.sum(-1) < 30] = False
lab, n = nd.label(mk)
mk = lab == lab[start[1], start[0]]
Image.fromarray((mk * 255).astype(np.uint8), 'L').save(out)
ov = a.copy(); ov[~mk] *= 0.4
ov[mk] = ov[mk] * 0.65 + np.array([60, 255, 90]) * 0.35
ov[::48, :] = ov[::48, :] * 0.6 + 50; ov[:, ::48] = ov[:, ::48] * 0.6 + 50
Image.fromarray(ov.clip(0, 255).astype(np.uint8)).save(ovp)
Image.fromarray(ov.clip(0, 255).astype(np.uint8)).resize((W * 3 // 4, H * 3 // 4), Image.LANCZOS).save(ovp.replace('.png', '_s.png'))
print(f'walkable {mk.mean() * 100:.1f}%')
