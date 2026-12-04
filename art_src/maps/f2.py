# 第二層：Codexが描いた1枚絵 (assets/field_paint/f2.png) に合わせた配置。
# 地形は f2_paint_grid.txt（1文字=1マス=絵の32ドット）。歩ける所はCodexの塗り分け(f2_a_mask)から作り、手で直した。
import os
from gen import *
from f2_rooms import ROOMS, DOORS
EXTRA = {"gate": True, "rooms": ROOMS}
T = "towner"
HERE = os.path.dirname(os.path.abspath(__file__))
def build():
    rows = open(os.path.join(HERE, "f2_paint_grid.txt"), encoding="utf-8").read().split("\n")
    m = M(len(rows[0]), len(rows), seed=22)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            m.g[y][x] = c
    # ---------------- 建物の扉（中に入れる）
    for (x, y), rid in DOORS.items():
        m.put(x, y, "D", door=rid)
    # ---------------- 南：魔物のいない街（安全）
    m.put(23, 28, "P")
    m.put(24, 25, "N", cid=T, lines=[["towner", "ヨウコソ、上ヘ昇ル人。ココハ魔物ノ来ナイ街。", ""], ["towner", "北ノ門ノ外ハ、ズット昔ニ壊レタ街。魔物ガ住ンデイル。", ""], ["nine", "おしえてくれて、ありがとう！", "smile"]])
    m.put(11, 24, "M")                                   # 市場の行商人
    m.put(33, 22, "N", cid=T, lines=[["towner", "歌姫ノ歌ヲ、聞イタコトアルカ？", ""], ["towner", "キレイナ声ダ。デモ、聞イタ者ハ、目ヲ覚マサナイ。", ""], ["ren", "……用心しておこう。", "serious"]])
    m.put(10, 22, "?")                                   # 大道芸人など
    m.put(40, 22, "C", gald=120)
    m.put(15, 25, "S", spot="concert", label="ナインの歌")             # 広場の舞台
    m.put(30, 24, "S", spot="hangout", id="h2_market", label="ひと休み")  # 市場のベンチ
    m.put(20, 21, "N", cid=T, quiz=2, reach=2, label="物知り")          # 物知りの問題
    m.put(11, 23, "C", present="g_nine_hairpin")                       # 町で見つかる贈り物
    m.put(37, 21, "C", present="g_angie_quill")
    m.put(40, 8, "C", present="g_sona_compass")                        # ソナの分は北の旧市街（仲間になったあと）
    m.put(7, 17, "C", item="orange_gel", n=2)
    m.put(30, 18, "N", cid=T, lines=[["towner", "外カラ来タ人間ハ、久シブリ。少シ前ニモ、一人来タ。", ""], ["towner", "変ナ機械ヲ持ッタ、女ノ人。広場デ、空ヲ測ッテイル。", ""], ["angie", "機械……？　魔学の道具かしら。", "think"]])
    gate = [(x, y) for y in range(m.h) for x in range(m.w) if m.g[y][x] == "+"]
    for (x, y) in gate:                                   # 門の前でソナと出会う（門に触れるどのマスも）
        for dx, dy in ((1, 0), (-1, 0), (0, 1)):
            if m.g[y + dy][x + dx] == ".":
                m.g[y + dy][x + dx] = "G"
    for x in range(1, 10):                                # 西の崩れた城壁の抜け道でも同じ会話が起きる
        if m.g[13][x] == ".":
            m.g[13][x] = "G"
    # ---------------- 北：崩れた旧市街（魔物が出る）
    m.put(22, 10, "E", g=["ikei", "wisp"], move="wander")
    m.put(17, 7, "E", g=["wisp", "wisp"], move="wander")
    m.put(28, 9, "E", g=["wisp", "ikei", "wisp"], move="wander")
    m.put(24, 4, "E", g=["wisp", "wisp"], move="wander")
    m.put(31, 8, "E", g=["ikei", "ikei"], move="guard")  # ボスの舞台への道の番
    m.put(39, 9, "E", g=["ikei", "wisp"], move="wander")
    m.put(9, 7, "L", g=["ikei", "ikei", "wisp"]); m.put(7, 7, "C", item="life_bottle", n=1)   # 強敵の奥に宝箱
    m.put(18, 2, "C", recipe="herb_soup")
    m.put(14, 10, "C", item="lemon_gel", n=2)
    m.put(29, 3, "C", gald=200)
    m.put(12, 11, "?")
    m.put(25, 10, "F")   # 焚火はボスから離す
    m.put(37, 6, "B")
    return m
