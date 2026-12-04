# 第三層：Codexが描いた1枚絵 (assets/field_paint/f3.png, 元は art_src/pixel/paint/src/f3_b.png) に合わせた配置。
# 地形は f3_paint_grid.txt（塗り分け f3_b_mask から grid_from_mask.py で作り、離れた小道は竹林を抜けてつないだ）。
import os
from gen import *
import towns
EXTRA = {"gate": True, "rooms": towns.rooms(3)}
HERE = os.path.dirname(os.path.abspath(__file__))
def build():
    rows = open(os.path.join(HERE, "f3_paint_grid.txt"), encoding="utf-8").read().split("\n")
    m = M(len(rows[0]), len(rows), seed=33)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            m.g[y][x] = c
    # 月見の広場：竹の柵の門に触れるマスで中盤ストーリー
    gate = [(x, y) for y in range(m.h) for x in range(m.w) if m.g[y][x] == "+"]
    for (x, y) in gate:
        for dx, dy in ((-1, 0), (0, -1), (0, 1)):
            if m.g[y + dy][x + dx] == ".":
                m.g[y + dy][x + dx] = "G"
    # ---------------- 西の竹林
    m.put(7, 26, "P")
    m.put(5, 22, "E", g=["oni", "oni"], move="wander")
    m.put(11, 12, "E", g=["oni"], move="wander")
    m.put(6, 5, "E", g=["oni", "oni", "oni"], move="wander")
    m.put(10, 18, "E", g=["oni", "oni"], move="guard")      # 広場の手前の番
    m.put(4, 4, "C", recipe="azuma_soba")
    m.put(19, 9, "C", item="mixed_gel", n=1)
    m.put(11, 24, "?")
    m.put(13, 26, "C", gald=220)
    m.put(15, 19, "M")
    # ---------------- 東の竹林
    m.put(28, 16, "E", g=["oni", "oni"], move="guard")      # 門を抜けた先の番
    m.put(27, 25, "E", g=["oni", "oni"], move="wander")
    m.put(38, 22, "E", g=["oni"], move="wander")
    m.put(28, 9, "E", g=["oni", "oni", "oni"], move="wander")
    m.put(30, 28, "L", g=["oni", "oni", "oni"])
    m.put(32, 29, "C", item="life_bottle", n=1)
    m.put(41, 15, "?")
    m.put(36, 10, "C", item="lemon_gel", n=2)
    # ---------------- ボスの祠
    m.put(32, 14, "F")   # 焚火と宝箱はボスから離し、間に敵を置く
    m.put(39, 9, "E", g=["oni", "oni"], move="guard")
    m.put(40, 4, "B")
    towns.add_return_door(m)   # 開始位置のそばの、町へ戻る扉
    return m
