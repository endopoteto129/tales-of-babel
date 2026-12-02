"""一枚絵の「まわりより明るい所」（灯り・炎・光る水面など）から、加算合成用の光のにじみ画像を作る。
出力: assets/field_paint/fN_glow.png（元の 1/4 の大きさ。ゲームでは加算で重ね、ゆらめかせる）
使い方: python make_glow.py 1 2 3 ... [--preview dir]"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

def make(n, preview=None):
    im = Image.open(f"assets/field_paint/f{n}.png").convert("RGBA")
    a = np.asarray(im).astype(np.float32) / 255.0
    rgb, al = a[..., :3], a[..., 3]
    lum = rgb @ np.array([0.3, 0.55, 0.15], np.float32)
    local = ndi.gaussian_filter(lum, 24)
    sat = rgb.max(-1) - rgb.min(-1)
    # まわりより明るく、かつ十分に明るい所だけ（白い石や昼の草原はほぼ拾わない）
    m = np.clip((lum - local - 0.16) * 4.0, 0, 1) * np.clip((lum - 0.62) * 4.0, 0, 1) * (al > 0.5)
    m *= np.clip(sat * 2.5, 0.35, 1.0)
    src = rgb * m[..., None]
    glow = ndi.gaussian_filter(src, (18, 18, 0)) * 2.2 + ndi.gaussian_filter(src, (6, 6, 0)) * 0.9
    glow = np.clip(glow, 0, 1)
    glow *= min(1.0, 0.075 / max(1e-4, float(glow.mean())))
    h, w = lum.shape
    out = Image.fromarray((glow * 255).astype(np.uint8), "RGB").resize((w // 4, h // 4), Image.BILINEAR)
    out.save(f"assets/field_paint/f{n}_glow.png", optimize=True)
    if preview:
        base = rgb + glow * 0.8
        Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8)).save(f"{preview}/g{n}.png")
    print(f"f{n} glow mean={glow.mean():.3f}")

if __name__ == "__main__":
    args = sys.argv[1:]
    prev = None
    if "--preview" in args:
        i = args.index("--preview"); prev = args[i + 1]; args = args[:i] + args[i + 2:]
    for n in args:
        make(int(n), prev)
