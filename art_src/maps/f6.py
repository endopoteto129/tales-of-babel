# 第六層：Codexが描いた1枚絵 (assets/field_paint/f6.png, 元は art_src/pixel/paint/src/f6_b.png) に合わせた配置。
# 地形は f6_paint_grid.txt（塗り分け f6_b_mask から作成）。
import os
from gen import *
import towns
EXTRA = {"gate": True, "rooms": towns.rooms(6), "gate_hint": "重い隔壁が閉じている。……中央の制御室で開けられそうだ。"}
HERE = os.path.dirname(os.path.abspath(__file__))
def build():
    rows = open(os.path.join(HERE, "f6_paint_grid.txt"), encoding="utf-8").read().split("\n")
    m = M(len(rows[0]), len(rows), seed=66)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            m.g[y][x] = c
    # ---------------- 入口の階段 → 環状の道
    m.put(43, 29, "P")
    m.put(40, 23, "E", g=["gear", "drone"], move="wander")
    m.put(34, 18, "E", g=["gear", "drone", "drone"], move="guard")
    m.put(27, 23, "N", cid="towner", sprite="robot", lines=[["", "古い作業ロボットが、同じ動きを繰り返している。"], ["towner", "ピ……ピピ。作業手順、三万六千五百回目。……ハカセ、マダ帰ッテキマセン。", ""], ["pots", "……あなたも、誰かを待っているのですね。", ""], ["towner", "ピ。マッテイマス。ズット。", ""]])
    m.put(22, 22, "E", g=["gear", "drone"], move="wander")
    m.put(12, 18, "E", g=["gear", "drone", "drone"], move="wander")
    m.put(11, 20, "C", item="mixed_gel", n=2)
    m.put(19, 24, "C", item="lemon_gel", n=3)
    m.put(36, 14, "M")
    m.put(13, 22, "?")
    # ---------------- 焚火の広場（隔壁の前）
    m.put(15, 12, "F")
    m.put(20, 12, "E", g=["gear", "engineer", "gunner"], move="guard")
    m.put(11, 14, "C", item="orange_gel", n=3)
    # ---------------- 制御室（隔壁を開ける）
    m.put(28, 9, "E", g=["gear", "gear"], move="wander")
    m.put(38, 9, "L", g=["gear", "gear", "engineer"]); m.put(39, 10, "C", item="life_bottle", n=2)
    m.put(37, 8, "C", gald=380)
    for (x, y) in ((25, 8), (26, 8), (27, 8)):
        if m.g[y][x] == ".":
            m.g[y][x] = "G"
    # ---------------- 隔壁の奥 → ボスの部屋
    m.put(7, 5, "E", g=["gear", "engineer", "gunner"], move="wander")
    m.put(15, 4, "?")
    m.put(10, 4, "B")
    towns.add_return_door(m)   # 開始位置のそばの、町へ戻る扉
    return m
