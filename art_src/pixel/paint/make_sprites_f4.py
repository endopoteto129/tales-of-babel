"""第四〜七層のマップ用スプライト。使い方: python3 make_sprites_f4.py <srcdir> <outdir>"""
import sys, os
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_sprites as ms
ms.src, ms.out = sys.argv[1], sys.argv[2]
os.makedirs(ms.out, exist_ok=True)
for name, w, h, kind in (("soldier", 34, 46, "bob"), ("gunner", 40, 46, "bob"), ("lion", 46, 32, "bob"),
                         ("book", 40, 34, "fly"), ("mage_soldier", 34, 46, "bob"), ("drone", 36, 38, "fly"),
                         ("gear", 38, 40, "bob")):
    ms.sym("sym_" + name, name, w, h, kind=kind)
for name in ("boss_val", "boss_zone", "boss_shasta"):
    ms.sym(name, name, 80, 90, frame=96)
for name in ("ghost", "librarian", "robot"):
    t = ms.shrink(ms.load(name), 30, 46)
    sh = Image.new("RGBA", (96, 192), (0, 0, 0, 0))
    for row in range(4):
        for col in range(3):
            ms.place(sh, t, col * 32, row * 48, 32, 48, 1 if col != 1 else 0)
    sh.save(os.path.join(ms.out, "npc_" + name + ".png"))
print("ok")
