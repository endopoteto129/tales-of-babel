# VRMの服・髪のテクスチャを、コンセプトアートの色に塗り替えた画像を書き出す（元のVRMは変えない）
# 使い方: python3 vrm_recolor.py <vrm> <outdir> <spec.json>
#  spec: {"<material名の先頭>": {"mode": "neutral"|"hue", "to": [r,g,b], "sat_max": 0.25, "hue": [h0,h1], "gain": 1.0}}
import json, struct, io, sys, colorsys
import numpy as np
from PIL import Image

def load(vrm):
    f = open(vrm, 'rb').read()
    L = struct.unpack('<I', f[12:16])[0]
    j = json.loads(f[20:20 + L])
    return f, j, 20 + L + 8

def image_of(f, j, off, mat):
    t = mat.get('pbrMetallicRoughness', {}).get('baseColorTexture')
    if t is None:
        return None
    im = j['images'][j['textures'][t['index']]['source']]
    bv = j['bufferViews'][im['bufferView']]
    s = off + bv.get('byteOffset', 0)
    return Image.open(io.BytesIO(f[s:s + bv['byteLength']])).convert('RGBA')

def recolor(img, sp):
    a = np.asarray(img).astype(np.float32) / 255.0
    rgb = a[..., :3]
    mx = rgb.max(-1); mn = rgb.min(-1)
    sat = np.where(mx > 1e-4, (mx - mn) / np.maximum(mx, 1e-4), 0)
    lum = rgb @ np.array([0.299, 0.587, 0.114])
    to = np.array(sp['to'], np.float32)
    tl = float(to @ np.array([0.299, 0.587, 0.114]))
    gain = sp.get('gain', 1.0)
    # base>0 は暗い色を明るい色へ持ち上げる（黒髪→灰色など）
    new = np.clip(to[None, None, :] * (sp.get('base', 0.0) + lum[..., None] * 2.2 * gain), 0, 1)
    if sp['mode'] == 'neutral':
        w = np.clip((sp.get('sat_max', 0.25) - sat) / 0.08, 0, 1)
    else:
        hsv_h = np.zeros_like(lum)
        r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        d = np.maximum(mx - mn, 1e-4)
        hsv_h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6.0
        h0, h1 = sp['hue']
        inr = ((hsv_h >= h0) & (hsv_h <= h1)) if h0 <= h1 else ((hsv_h >= h0) | (hsv_h <= h1))
        w = (inr & (sat > sp.get('sat_min', 0.2))).astype(np.float32)
    out = rgb * (1 - w[..., None]) + new * w[..., None]
    return Image.fromarray((np.dstack([out, a[..., 3]]) * 255).astype(np.uint8))

if __name__ == '__main__':
    vrm, outdir, spec = sys.argv[1], sys.argv[2], json.load(open(sys.argv[3]))
    f, j, off = load(vrm)
    for mat in j['materials']:
        for key, sp in spec.items():
            if mat['name'].startswith(key):
                img = image_of(f, j, off, mat)
                if img is None:
                    continue
                for step in (sp if isinstance(sp, list) else [sp]):
                    img = recolor(img, step)
                name = key.replace(' ', '_')
                img.save(f'{outdir}/{name}.png')
                print('wrote', name, img.size)
