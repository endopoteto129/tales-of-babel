# 第四層：Codexが描いた1枚絵 (assets/field_paint/f4.png, 元は art_src/pixel/paint/src/f4_a.png) に合わせた配置。
# 地形は f4_paint_grid.txt（塗り分け f4_a_mask から作り、石畳の蛇行と闘技場の砂地は手で直した）。
import os
from gen import *
import towns
EXTRA = {"gate": True, "rooms": towns.rooms(4), "gate_hint": "大きな鉄の門は、固く閉ざされている。……どこかに仕掛けがありそうだ。"}
HERE = os.path.dirname(os.path.abspath(__file__))
def build():
    rows = open(os.path.join(HERE, "f4_paint_grid.txt"), encoding="utf-8").read().split("\n")
    m = M(len(rows[0]), len(rows), seed=44)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            m.g[y][x] = c
    # ---------------- 入口の階段 → 焚火の広場
    m.put(5, 29, "P")
    m.put(16, 22, "F")
    m.put(9, 25, "E", g=["lion", "soldier"], move="wander")
    m.put(3, 27, "C", gald=260)
    m.put(23, 20, "E", g=["soldier", "soldier", "gunner"], move="guard")        # 門の前の番
    m.put(29, 19, "N", cid="towner", sprite="ghost", lines=[["", "鎧だけの剣闘士が、閉ざされた門を見上げている。"], ["towner", "……歓声ガ、聞コエルカ。オレハ、百年、ココデ戦ッテイル。", ""], ["towner", "門ヲ開ケタイナラ、北ノ遺跡ノ石碑ヲ読メ。石畳ノ道ノ先ダ。", ""], ["john", "……ここで戦った者たちの墓標か。", "serious"]])
    m.put(12, 23, "M")
    # ---------------- 柱の広場と石畳の道（北西の遺跡へ）
    m.put(11, 16, "E", g=["soldier", "gunner"], move="wander")
    m.put(13, 14, "?")
    m.put(19, 12, "E", g=["lion", "gunner"], move="wander")
    m.put(16, 7, "E", g=["soldier", "soldier", "gunner"], move="wander")
    m.put(12, 5, "L", g=["soldier", "soldier", "gunner"]); m.put(12, 4, "C", item="orange_gel", n=3)
    m.put(17, 5, "C", item="mixed_gel", n=1)
    for (x, y) in ((14, 4), (15, 4), (16, 4)):                       # 石碑（門の仕掛け）
        if m.g[y][x] == ".":
            m.g[y][x] = "G"
    m.put(9, 11, "C", item="life_bottle", n=1)
    # ---------------- 門の奥 → 闘技場（ボス）
    m.put(30, 13, "E", g=["lion", "soldier"], move="guard")
    m.put(14, 19, "C", gald=300)   # ボスの真横から焚火のそばへ
    m.put(42, 9, "C", item="lemon_gel", n=2)
    m.put(35, 7, "B")
    towns.add_return_door(m)   # 開始位置のそばの、町へ戻る扉
    return m
