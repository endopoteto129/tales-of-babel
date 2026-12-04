"""find crop (scale s, y0) of generated img that best matches the original. align.py gen orig -> prints box"""
import sys, site
sys.path.insert(0, site.getusersitepackages())
from PIL import Image
import numpy as np
def box(gen, orig):
    g = Image.open(gen).convert('L'); o = Image.open(orig).convert('L')
    W, H = g.size
    ot = np.array(o.resize((160, 90), Image.BILINEAR), float)
    best = None
    for cw in range(W, int(W * 0.8), -16):           # crop width (zoom)
        ch = round(cw * 9 / 16)
        for x0 in range(0, W - cw + 1, 16):
            for y0 in range(0, H - ch + 1, 8):
                c = np.array(g.crop((x0, y0, x0 + cw, y0 + ch)).resize((160, 90), Image.BILINEAR), float)
                e = np.abs(c - ot).mean()
                if best is None or e < best[0]:
                    best = (e, (x0, y0, x0 + cw, y0 + ch))
    return best
if __name__ == '__main__':
    print(box(sys.argv[1], sys.argv[2]))
