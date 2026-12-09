"""fieldgrid.py <cur_rows.txt> <painting> <out_rows.txt> [t=0.25 vmin=0.42 smax=0.33 minarea=500]
Walk grid from the painting itself: path pixels = bright + low saturation, cleaned (close/open, small blobs dropped).
- '#'/'.' cells are re-decided from the path share; every other char (objects, gate '+', markers, sky ' ') is kept.
- diagonal-only joins get the better orthogonal cell opened.
- anything not reachable from P (gate open) is linked by the cheapest route through path-like cells.
Prints a report."""
import sys, site, heapq
sys.path.insert(0, site.getusersitepackages())
import numpy as np
from PIL import Image, ImageFilter
from collections import deque
cur = open(sys.argv[1], encoding='utf-8').read().split('\n'); W, H = len(cur[0]), len(cur)
a = [float(x) for x in sys.argv[4:8]] + [None] * 4
t = a[0] or 0.25; vmin = a[1] or 0.42; smax = a[2] or 0.33; minarea = int(a[3] or 500)
im = Image.open(sys.argv[2]).convert('RGB').resize((W * 32, H * 32), Image.LANCZOS)
hsv = np.asarray(im.convert('HSV')).astype(np.float32) / 255
p = ((hsv[..., 2] > vmin) & (hsv[..., 1] < smax)).astype(np.uint8) * 255
m = Image.fromarray(p).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))  # close
m = m.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3))                   # open
m = np.asarray(m) > 127
# drop small blobs (cliff / flower speckle)
lab = np.zeros(m.shape, np.int32); n = 0; keep = np.zeros(m.shape, bool)
ys, xs = np.nonzero(m)
visited = np.zeros(m.shape, bool)
for y0, x0 in zip(ys, xs):
    if visited[y0, x0]: continue
    comp = []; dq = deque([(y0, x0)]); visited[y0, x0] = True
    while dq:
        y, x = dq.popleft(); comp.append((y, x))
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < m.shape[0] and 0 <= nx < m.shape[1] and m[ny, nx] and not visited[ny, nx]:
                visited[ny, nx] = True; dq.append((ny, nx))
    if len(comp) >= minarea:
        cy, cx = zip(*comp); keep[cy, cx] = True
share = keep.reshape(H, 32, W, 32).mean((1, 3))
import os
if os.environ.get('MODE') == 'palette':
    # walk-probability per palette colour, learned from the current grid (noisy but mostly right)
    rgb = np.asarray(Image.open(sys.argv[2]).convert('RGB').resize((W * 32, H * 32), Image.NEAREST)).astype(np.int64)
    key = (rgb[..., 0] << 16) | (rgb[..., 1] << 8) | rgb[..., 2]
    lab = np.full((H, W), -1, np.int8)
    for y in range(H):
        for x in range(W):
            c = cur[y][x]
            lab[y, x] = 0 if c in '#To~WHKZ' else (1 if c in '.,:"^=G' else -1)
    L = np.kron(lab, np.ones((32, 32), np.int8))
    sel = L >= 0
    u, inv = np.unique(key, return_inverse=True); inv = inv.reshape(key.shape)
    tot = np.bincount(inv[sel], minlength=len(u)); wk = np.bincount(inv[sel], weights=(L[sel] == 1), minlength=len(u))
    prior = (L[sel] == 1).mean(); a = 20.0
    prob = (wk + a * prior) / (tot + a)
    pp = prob[inv]
    share = pp.reshape(H, 32, W, 32).mean((1, 3))
    Image.fromarray((pp * 255).astype(np.uint8)).save(sys.argv[3] + '.prob.png')
    print('palette colours', len(u), 'prior walk %.2f' % prior)
np.save(sys.argv[3] + '.share.npy', share)
Image.fromarray((keep * 255).astype(np.uint8)).save(sys.argv[3] + '.mask.png')
g = [list(r) for r in cur]
for y in range(H):
    for x in range(W):
        if g[y][x] in '#.':
            g[y][x] = '.' if share[y, x] >= t else '#'
def walk(c, gate=True): return c not in '#To~ WHKZ' and c not in 'CMNF?BS' and (gate or c != '+')
def fl(c): return c in '#.'
# diagonal joins
for _ in range(3):
    for y in range(H - 1):
        for x in range(W - 1):
            A, B, C, D = g[y][x], g[y][x + 1], g[y + 1][x], g[y + 1][x + 1]
            for (p1, p2, o1, o2) in (((x, y), (x + 1, y + 1), (x + 1, y), (x, y + 1)), ((x + 1, y), (x, y + 1), (x, y), (x + 1, y + 1))):
                if walk(g[p1[1]][p1[0]]) and walk(g[p2[1]][p2[0]]) and not walk(g[o1[1]][o1[0]]) and not walk(g[o2[1]][o2[0]]):
                    cand = [o for o in (o1, o2) if g[o[1]][o[0]] == '#']
                    if cand:
                        o = max(cand, key=lambda o: share[o[1], o[0]]); g[o[1]][o[0]] = '.'
def reach(gate=True):
    s = [(x, y) for y in range(H) for x in range(W) if g[y][x] == 'P']
    seen = set(s); q = deque(s)
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < W and 0 <= ny < H and (nx, ny) not in seen and walk(g[ny][nx], gate):
                seen.add((nx, ny)); q.append((nx, ny))
    return seen
def link(target_cells, seen):
    # cheapest route from seen to any target through '#' cells (cost by low share) or walk cells (0)
    dist = {c: 0 for c in seen}; prev = {}; pq = [(0, c) for c in seen]; heapq.heapify(pq)
    tgt = set(target_cells)
    while pq:
        d, (x, y) = heapq.heappop(pq)
        if (x, y) in tgt:
            c = (x, y); added = []
            while c in prev:
                if g[c[1]][c[0]] == '#': g[c[1]][c[0]] = '.'; added.append(c)
                c = prev[c]
            return added
        if d > dist.get((x, y), 1e9): continue
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if not (0 <= nx < W and 0 <= ny < H): continue
            c = g[ny][nx]
            if walk(c): step = 0.01
            elif c == '#': step = 1.0 + 4.0 * (1 - min(1, share[ny, nx] / max(t, 1e-3)))
            else: continue
            nd = d + step
            if nd < dist.get((nx, ny), 1e9):
                dist[(nx, ny)] = nd; prev[(nx, ny)] = (x, y); heapq.heappush(pq, (nd, (nx, ny)))
    return None
links = []
for it in range(60):
    seen = reach(True)
    # objects: some neighbour must be reachable
    bad = []
    for y in range(H):
        for x in range(W):
            c = g[y][x]
            if c not in '#. ' and not walk(c) and c not in 'To~WHKZ':
                if not any((x + dx, y + dy) in seen for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    bad.append((c, x, y))
            elif c not in '#. ' and walk(c) and (x, y) not in seen:
                bad.append((c, x, y))
    if not bad: break
    c, x, y = bad[0]
    tg = [(x, y)] if walk(c) else [(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if 0 <= x + dx < W and 0 <= y + dy < H and g[y + dy][x + dx] in '#.']
    r = link(tg, seen)
    links.append((c, x, y, len(r) if r is not None else 'FAIL'))
    if r is None: break
# drop tiny isolated floor islands (< 4 cells) that nothing uses
seen = reach(True)
iso = [(x, y) for y in range(H) for x in range(W) if g[y][x] == '.' and (x, y) not in seen]
comp_seen = set(); dropped = 0; kept_iso = 0
for c0 in iso:
    if c0 in comp_seen: continue
    comp = [c0]; comp_seen.add(c0); q = deque([c0])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if n in set(iso) and n not in comp_seen: comp_seen.add(n); comp.append(n); q.append(n)
    if len(comp) < 6:
        for x, y in comp: g[y][x] = '#'
        dropped += len(comp)
    else: kept_iso += len(comp)
out = [''.join(r) for r in g]
open(sys.argv[3], 'w', encoding='utf-8').write('\n'.join(out))
ch = sum(a != b for r0, r1 in zip(cur, out) for a, b in zip(r0, r1))
print(f'changed {ch} | links {links} | dropped speck {dropped} | isolated floor kept {kept_iso}')
