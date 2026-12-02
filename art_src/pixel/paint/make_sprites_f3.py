"""第三層のマップ用スプライト。使い方: python3 make_sprites_f3.py <srcdir> <outdir>"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_sprites as ms
ms.src, ms.out = sys.argv[1], sys.argv[2]
os.makedirs(ms.out, exist_ok=True)
ms.sym("sym_oni", "oni", 40, 44)
ms.sym("boss_nene", "nene", 60, 90, frame=96)
if os.path.exists(os.path.join(ms.src, "boss_oni.png")):
    ms.sym("boss_oni", "boss_oni", 90, 90, frame=96)
print("ok")
