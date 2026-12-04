# 第一層：Codexが描いた1枚絵 (assets/field_paint/f1.png) に合わせた配置。
# 絵に描かれた岩などは o（見えない障害物。1枚絵の層では木・岩の絵を重ねない）。
# 地形は f1_paint_grid.txt（1文字=1マス=絵の32ドット）。絵を差し替えたらここも合わせる。
import os
from gen import *
HERE = os.path.dirname(os.path.abspath(__file__))
def build():
    rows = open(os.path.join(HERE, "f1_paint_grid.txt"), encoding="utf-8").read().split("\n")
    m = M(len(rows[0]), len(rows), seed=11)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            m.g[y][x] = c
    for x, y in ((41, 23), (42, 23), (39, 17), (31, 16)):   # 絵の大岩
        if m.g[y][x] in ".:":
            m.g[y][x] = "o"
    # --- A: 南東の草原（スタート）
    m.put(40, 24, "P")
    m.put(35, 22, "C", item="apple_gel", n=2)            # 最初の宝箱
    m.put(37, 27, "?")                                    # 花畑のイベント
    m.put(31, 23, "E", g=["slime"], move="wander")
    m.put(35, 14, "E", g=["slime"], move="wander")        # 坂道のスライム
    # --- 北の高台（寄り道）
    m.put(36, 5, "E", g=["wolf"], move="wander")
    m.put(44, 5, "C", item="orange_gel", n=2)
    m.put(43, 2, "C", gald=150)
    m.put(16, 10, "L", g=["wolf", "wolf"]); m.put(14, 9, "C", item="life_bottle", n=1)   # 強敵が守る見晴らし台
    # --- 橋の手前（行商人）
    m.put(24, 24, "E", g=["wolf", "bat"], move="wander")
    m.put(21, 21, "M")
    m.put(42, 19, "C", item="lemon_gel", n=1)             # 草原の奥の小さな隙間
    # --- 橋（ここだけは戦闘を避けられない）
    m.put(15, 20, "E", g=["bat", "bat"], move="guard")
    m.put(12, 19, "G"); m.put(12, 20, "G")              # 橋を渡った所で ナイン「さっきの見た？」
    # --- 西の川沿い → 北西の森（ボスへ）
    m.put(5, 16, "E", g=["bat", "bat"], move="wander")
    m.put(7, 13, "E", g=["wolf", "bat"], move="guard")   # 北への小道の番
    m.put(6, 10, "E", g=["wolf"], move="wander")
    m.put(10, 16, "F")   # 焚火はボスから離す（ボスの手前に敵を2組はさむ）
    m.put(3, 5, "?")
    m.put(6, 3, "B")
    return m
