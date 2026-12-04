# 第五層：Codexが描いた1枚絵 (assets/field_paint/f5.png, 元は art_src/pixel/paint/src/f5_a.png) に合わせた配置。
# 地形は f5_paint_grid.txt（塗り分け f5_a_mask から grid_from_mask.py で作成）。
import os
from gen import *
import towns
EXTRA = {"gate": True, "rooms": towns.rooms(5)}
HERE = os.path.dirname(os.path.abspath(__file__))
def build():
    rows = open(os.path.join(HERE, "f5_paint_grid.txt"), encoding="utf-8").read().split("\n")
    m = M(len(rows[0]), len(rows), seed=55)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            m.g[y][x] = c
    # 星の門の前で中盤ストーリー
    for y in range(m.h):
        for x in range(m.w):
            if m.g[y][x] == "+" and m.g[y + 1][x] == ".":
                m.g[y + 1][x] = "G"
    # ---------------- 入口の階段・羅針盤の広場
    m.put(4, 29, "P")
    m.put(6, 24, "C", item="orange_gel", n=3)
    m.put(12, 25, "E", g=["book", "book"], move="wander")
    m.put(9, 18, "E", g=["mage_soldier", "soldier"], move="wander")
    m.put(11, 12, "C", recipe="star_parfait")
    m.put(13, 14, "?")
    # ---------------- 焚火の広場（ベンチ）
    m.put(21, 23, "F")
    m.put(26, 24, "E", g=["book", "mage_soldier"], move="wander")
    m.put(29, 23, "C", gald=320)
    m.put(23, 18, "M")
    m.put(18, 20, "E", g=["book", "book", "mage_soldier"], move="guard")
    # ---------------- 天球儀の広場
    m.put(15, 15, "E", g=["book", "mage_soldier"], move="wander")
    m.put(20, 12, "L", g=["book", "book", "book", "mage_soldier"]); m.put(21, 12, "C", item="life_bottle", n=1)
    m.put(30, 17, "N", cid="towner", sprite="librarian", lines=[["", "本の山に埋もれて、古い司書の影が頁をめくっている。"], ["towner", "……シッ。ココハ書庫。オ静カニ。", ""], ["towner", "星ノ本ハ、読ム者ノ『認識』ヲ映ス。……アナタタチノ本ハ、マダ白紙ネ。", ""], ["angie", "……ちょっと、ここに住みたいんだけど。", "laugh"], ["sona", "だめよ。", ""]])
    m.put(28, 20, "C", item="lemon_gel", n=2)
    # ---------------- 星の門の奥 → 星図の広場（ボス）
    m.put(34, 9, "E", g=["mage_soldier", "soldier"], move="guard")
    m.put(34, 11, "C", item="mixed_gel", n=2)
    m.put(38, 5, "B")
    m.put(32, 6, "E", g=["book", "book", "mage_soldier"], move="wander")
    towns.add_return_door(m)   # 開始位置のそばの、町へ戻る扉
    return m
