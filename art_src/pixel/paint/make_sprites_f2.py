"""第二層のマップ用スプライト（make_sprites.py の関数を使う）。
使い方: python3 make_sprites_f2.py <srcdir> <outdir>"""
import sys, os
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_sprites as ms
ms.src, ms.out = sys.argv[1], sys.argv[2]
os.makedirs(ms.out, exist_ok=True)
ms.sym("sym_ikei", "ikei", 40, 44)
ms.sym("sym_wisp", "wisp", 36, 36, kind="fly")
ms.sym("boss_siren", "siren", 60, 90, frame=96)
t = ms.shrink(ms.load("towner"), 28, 46)
sh = Image.new("RGBA", (96, 192), (0, 0, 0, 0))
for row in range(4):
    for col in range(3):
        ms.place(sh, t, col * 32, row * 48, 32, 48, 1 if col != 1 else 0)
sh.save(os.path.join(ms.out, "npc_towner.png"))
print("ok")
