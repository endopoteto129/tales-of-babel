"""Codexの画像生成スプライト（マゼンタ背景・大きな1体）を、マップ用のシートに縮める。
使い方: python3 make_sprites.py <srcdir> <outdir>"""
import sys, os
import numpy as np
from PIL import Image, ImageEnhance
if __name__ != "__main__":
    src = out = None
else:
    src, out = sys.argv[1], sys.argv[2]
def load(name):
    a = np.array(Image.open(os.path.join(src, name + ".png")).convert("RGB")).astype(np.int32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    pink = (r > 140) & (b > 140) & (g < 0.62 * np.minimum(r, b))
    ys, xs = np.where(~pink)
    rgba = np.dstack([a, np.where(pink, 0, 255)]).astype(np.uint8)
    im = Image.fromarray(rgba, "RGBA").crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    return im
def shrink(im, bw, bh, colors=40):
    k = min(bw / im.width, bh / im.height)
    w, h = max(1, round(im.width * k)), max(1, round(im.height * k))
    # 色は事前乗算して縮め、縁にマゼンタが混ざらないようにする
    a = np.array(im).astype(np.float32)
    al = a[..., 3:4] / 255.0
    pre = Image.fromarray(np.dstack([a[..., :3] * al, a[..., 3:]]).astype(np.uint8), "RGBA").resize((w, h), Image.LANCZOS)
    p = np.array(pre).astype(np.float32)
    alpha = p[..., 3]
    rgb = np.where(alpha[..., None] > 0, p[..., :3] / np.maximum(alpha[..., None], 1) * 255.0, 0)
    rgb = np.clip(rgb, 0, 255).astype(np.uint8)
    q = Image.fromarray(rgb, "RGB").quantize(colors=colors, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
    res = Image.merge("RGBA", (*q.split(), Image.fromarray(np.where(alpha > 110, 255, 0).astype(np.uint8))))
    # 輪郭を一段暗く（小さくしても形が読めるように）
    a2 = np.array(res).astype(np.int32)
    op = a2[..., 3] > 0
    pad = np.pad(op, 1)
    edge = op & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
    a2[edge, :3] = (a2[edge, :3] * 0.45).astype(np.int32)
    return Image.fromarray(a2.astype(np.uint8), "RGBA")
def place(sheet, spr, fx, fy, fw, fh, dy=0):
    x = fx + (fw - spr.width) // 2
    y = fy + fh - spr.height - dy
    sheet.alpha_composite(spr, (x, y))
def sym(name, src_name, bw, bh, frame=48, kind="bob"):
    spr = shrink(load(src_name), bw, bh)
    sh = Image.new("RGBA", (frame * 2, frame), (0, 0, 0, 0))
    place(sh, spr, 0, 0, frame, frame, 1)
    if kind == "squash":
        s2 = spr.resize((spr.width + 2, max(1, spr.height - 2)), Image.NEAREST)
        place(sh, s2, frame, 0, frame, frame, 1)
    elif kind == "fly":
        place(sh, spr, frame, 0, frame, frame, 4)
    else:
        place(sh, spr, frame, 0, frame, frame, 2)
    sh.save(os.path.join(out, name + ".png"))
if __name__ == "__main__":
    os.makedirs(out, exist_ok=True)
    sym("sym_slime", "slime", 36, 28, kind="squash")
    sym("sym_bat", "bat", 46, 26, kind="fly")
    sym("sym_wolf", "wolf", 46, 32)
    sym("sym_golem", "golem", 44, 46)
    sym("boss_beast", "beast", 94, 76, frame=96)
    # 行商人：歩かないので全コマ同じ絵（上向きの列だけ少し暗く）
    m = shrink(load("merchant"), 30, 46)
    sh = Image.new("RGBA", (96, 192), (0, 0, 0, 0))
    for row in range(4):
        for col in range(3):
            place(sh, m, col * 32, row * 48, 32, 48, 1 if col != 1 else 0)
    sh.save(os.path.join(out, "npc_merchant.png"))
    ch = Image.new("RGBA", (64, 32), (0, 0, 0, 0))
    place(ch, shrink(load("chest_closed"), 30, 26), 0, 0, 32, 32, 1)
    place(ch, shrink(load("chest_open"), 30, 30), 32, 0, 32, 32, 1)
    ch.save(os.path.join(out, "obj_chest.png"))
    orb = shrink(load("event_orb"), 22, 22)
    ev = Image.new("RGBA", (128, 32), (0, 0, 0, 0))
    for i, (lift, br) in enumerate(((3, 1.0), (4, 1.15), (5, 1.3), (4, 1.15))):
        place(ev, ImageEnhance.Brightness(orb).enhance(br), i * 32, 0, 32, 32, lift)
    ev.save(os.path.join(out, "obj_event.png"))
    print("ok")
