# 頂上：Codexが描いた縦長の1枚絵 (assets/field_paint/f7.png, 元は art_src/pixel/paint/src/f7_a.png) に合わせた配置。
# 地形は f7_paint_grid.txt（塗り分け f7_a_mask から作成）。玉座の前でボス。
import os
from gen import *
HERE = os.path.dirname(os.path.abspath(__file__))
def build():
    rows = open(os.path.join(HERE, "f7_paint_grid.txt"), encoding="utf-8").read().split("\n")
    m = M(len(rows[0]), len(rows), seed=77)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            m.g[y][x] = c
    m.put(15, 45, "P")
    # 中盤の話（外壁を駆け上がる）：玉座へ向かう細い通路（19行目）を通ると始まる
    for x in range(m.w):
        if m.g[19][x] == ".":
            m.g[19][x] = "G"
    m.put(4, 32, "C", item="mixed_gel", n=2)                  # 左下の羅針盤の足場
    m.put(6, 32, "E", g=["lion", "book", "gear"], move="guard")
    m.put(22, 30, "E", g=["oni", "mage_soldier", "gunner"], move="guard")
    m.put(27, 24, "C", item="lemon_gel", n=3)                 # 右の天球儀の足場
    m.put(13, 21, "E", g=["lion", "book", "gear"], move="wander")
    m.put(13, 13, "L", g=["gear", "engineer", "mage_soldier"])
    m.put(4, 14, "C", item="life_bottle", n=1)                # 左上のあずまや
    m.put(22, 9, "F")                                         # 玉座の手前の焚火
    m.put(15, 6, "B")
    return m
