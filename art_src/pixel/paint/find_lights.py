"""一枚絵から灯り（ランタン・篝火・窓などの、まわりより明るい暖色の点）を探し、光の位置を書き出す。
出力: assets/field_paint/fN_lights.json  [[x, y, r], ...]（絵のピクセル座標、r は光の半径）
使い方: python find_lights.py 3 [--debug out.png]"""
import json, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

def find(n, debug=None, max_lights=40):
    im = Image.open(f"assets/field_paint/f{n}.png").convert("RGBA")
    a = np.asarray(im).astype(np.float32) / 255.0
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    lum = 0.3 * r + 0.55 * g + 0.15 * b
    warm = np.clip((r - b) * 2.0, 0, 1) * (r > 0.65)
    small = ndi.gaussian_filter(lum * warm, 3)
    big = ndi.gaussian_filter(lum, 28)
    score = (small - big * 0.9) * (al > 0.5)
    peaks = (score == ndi.maximum_filter(score, size=61)) & (score > 0.18)
    ys, xs = np.nonzero(peaks)
    cand = sorted(zip(score[ys, xs], xs, ys), reverse=True)[:max_lights]
    out = [[int(x), int(y), int(60 + min(50, s * 120))] for s, x, y in cand]
    json.dump(out, open(f"assets/field_paint/f{n}_lights.json", "w"))
    if debug:
        d = ImageDraw.Draw(im)
        for x, y, rr in out:
            d.ellipse((x - rr, y - rr, x + rr, y + rr), outline=(255, 0, 0, 255), width=3)
        im.save(debug)
    print(f"f{n}: {len(out)} lights")

if __name__ == "__main__":
    n = int(sys.argv[1])
    dbg = sys.argv[3] if len(sys.argv) > 3 and sys.argv[2] == "--debug" else None
    find(n, dbg)
