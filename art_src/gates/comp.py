"""comp.py <map dir> <raw dir> <out dir> f2 f3 ... : builds f<n>_gate_open.png (exact crop size).
New pixels only inside the door rect, or inside the box minus 8 px where the redraw really differs; 4 px feather;
outer 8 px are the original. Colours snapped to the map's own palette."""
import sys, site
sys.path.insert(0, site.getusersitepackages())
import numpy as np
from PIL import Image
from scipy import ndimage
R = {'f2': (672, 352, 832, 544), 'f3': (704, 416, 896, 576), 'f4': (800, 448, 1056, 640), 'f5': (864, 224, 1088, 480), 'f6': (256, 224, 608, 448)}
DOOR = {'f2': (700, 378, 812, 504), 'f3': (752, 432, 856, 560), 'f4': (830, 474, 972, 626), 'f5': (890, 264, 1070, 462), 'f6': (300, 248, 560, 432)}
PAD, EDGE = 96, 8
mapd, rawd, outd = sys.argv[1:4]
for f in sys.argv[4:]:
    x0, y0, x1, y1 = R[f]
    full = Image.open(f'{mapd}/{f}.png').convert('RGBA')
    ctx = full.crop((x0 - PAD, y0 - PAD, x1 + PAD, y1 + PAD))
    o = np.asarray(ctx.convert('RGB')).astype(np.float32)
    rawim = Image.open(f'{rawd}/raw_{f}.png').convert('RGB')
    ring = np.ones(o.shape[:2], bool); ring[PAD - 16:PAD + (y1 - y0) + 16, PAD - 16:PAD + (x1 - x0) + 16] = False
    best = None
    for s_ in np.arange(0.96, 1.041, 0.01):
        big = np.pad(np.asarray(rawim.resize((round(ctx.width * s_), round(ctx.height * s_)), Image.LANCZOS)).astype(np.float32), ((40, 40), (40, 40), (0, 0)), mode='edge')
        for dy in range(-10, 11, 2):
            for dx in range(-10, 11, 2):
                cx = (big.shape[1] - ctx.width) // 2 + dx; cy = (big.shape[0] - ctx.height) // 2 + dy
                cand = big[cy:cy + ctx.height, cx:cx + ctx.width]
                e = np.abs(cand - o)[ring].mean()
                if best is None or e < best[0]: best = (e, s_, dx, dy, cand)
    # refine 1px
    e0, s_, dx0, dy0, n = best
    big = np.asarray(rawim.resize((round(ctx.width * s_), round(ctx.height * s_)), Image.LANCZOS)).astype(np.float32)
    big = np.pad(big, ((40, 40), (40, 40), (0, 0)), mode='edge')
    for dy in range(dy0 - 1, dy0 + 2):
        for dx in range(dx0 - 1, dx0 + 2):
            cx = (big.shape[1] - ctx.width) // 2 + dx; cy = (big.shape[0] - ctx.height) // 2 + dy
            cand = big[cy:cy + ctx.height, cx:cx + ctx.width]; e = np.abs(cand - o)[ring].mean()
            if e < best[0]: best = (e, s_, dx, dy, cand)
    n = best[4]; print(f, 'align scale %.2f dx %d dy %d ring err %.1f' % best[1:4] + (best[0],) if False else '', 'align', round(best[1], 2), best[2], best[3], 'err %.1f' % best[0])
    W, H = x1 - x0, y1 - y0
    oc = o[PAD:PAD + H, PAD:PAD + W]; nc = n[PAD:PAD + H, PAD:PAD + W]
    diff = ndimage.uniform_filter(np.abs(oc - nc).sum(-1), 7)
    m = np.zeros((H, W), bool)
    dx0, dy0, dx1, dy1 = DOOR[f]; m[max(0, dy0 - y0):dy1 - y0, max(0, dx0 - x0):dx1 - x0] = True
    m |= ndimage.binary_opening(ndimage.binary_closing(diff > 70, np.ones((9, 9))), np.ones((5, 5)))
    inner = np.zeros((H, W), bool); inner[EDGE:H - EDGE, EDGE:W - EDGE] = True
    m = ndimage.binary_fill_holes(m) & inner
    w = ndimage.gaussian_filter(m.astype(np.float32), 3.0)
    w = np.clip(w * 1.5, 0, 1) * ndimage.gaussian_filter(inner.astype(np.float32), 2.0) * inner
    pal = full.convert('RGB').quantize(128, method=Image.MEDIANCUT)  # map palette
    snapped = np.asarray(Image.fromarray(nc.clip(0, 255).astype(np.uint8)).quantize(palette=pal, dither=Image.Dither.NONE).convert('RGB')).astype(np.float32)
    outc = oc * (1 - w[..., None]) + snapped * w[..., None]
    alpha = np.asarray(ctx)[PAD:PAD + H, PAD:PAD + W, 3]
    res = np.dstack([outc.round().clip(0, 255).astype(np.uint8), alpha])
    Image.fromarray(res, 'RGBA').save(f'{outd}/{f}_gate_open.png')
    # preview: original | new, with context
    prev = full.convert('RGB').copy(); prev.paste(Image.fromarray(res[..., :3]), (x0, y0))
    a = full.convert('RGB').crop((x0 - PAD, y0 - PAD, x1 + PAD, y1 + PAD)); b = prev.crop((x0 - PAD, y0 - PAD, x1 + PAD, y1 + PAD))
    pv = Image.new('RGB', (a.width * 2 + 8, a.height), (0, 0, 0)); pv.paste(a, (0, 0)); pv.paste(b, (a.width + 8, 0)); pv.save(f'{outd}/prev_{f}.png')
    print(f, (W, H), 'replaced %.0f%%' % (100 * (w > 0.5).mean()), 'edge untouched', bool((w[:EDGE].max() == 0) and (w[-EDGE:].max() == 0) and (w[:, :EDGE].max() == 0) and (w[:, -EDGE:].max() == 0)))
