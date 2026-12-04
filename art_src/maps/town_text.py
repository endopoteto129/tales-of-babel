# 町の名前・宿屋の台詞・たまり場とプレゼントの割り当て。たまり場・歌・物知り・プレゼントの中身は data/towns.gd。
T = "towner"

TOWNS = {
    3: {"inn_name": "竹灯りの宿", "armory_name": "竹林の鍛冶屋",
        "name": "竹灯りの里",
        "inn": [[T, "ヨウコソ、竹灯リノ宿ヘ。障子ノ部屋ハ、月ガヨク見エル。", ""],
                [T, "上ヘ昇ル人ハ、大事ナ客。オ代ハイラナイ。ユックリ休ミナ。", ""],
                ["nine", "畳のにおい！　ナイン、この匂いすき！", "laugh"]],
        "hangouts": ["h3_lantern", "h3_jin"],
        "presents": ["g_nine_bird", "g_jin_pipe", "g_angie_bookmark"]},
    4: {"inn_name": "闘士の宿", "armory_name": "闘技場の武具屋",
        "name": "闘士の宿場",
        "inn": [[T, "闘士ノ宿ヘヨウコソ。歓声ガウルサイガ、ベッドハ固クナイ。", ""],
                [T, "勝ッタ者モ、負ケタ者モ、ココデハ同ジ客ダ。休ンデイキナ。", ""],
                ["john", "……悪くねえ寝床だ。昔を思い出す。", ""]],
        "hangouts": ["h4_john", "h4_sona_jin"],
        "presents": ["g_john_wrap", "g_sona_cloth", "g_ren_lion"]},
    5: {"inn_name": "星読みの宿", "armory_name": "星の武具店",
        "name": "星読みの街",
        "inn": [[T, "星読ミノ宿ヘ。天井ニ星図ガ描イテアル。眠レナイ夜ハ、数エルトイイ。", ""],
                [T, "オ代ハイラナイ。本ヲ汚サナイコトダケ、約束シテクレ。", ""],
                ["angie", "……ここなら一晩中でも読んでいられそう。", "smile"]],
        "hangouts": ["h5_angie_nine", "h5_pots"],
        "presents": ["g_angie_starmap", "g_pots_cloth", "g_nine_book"]},
    6: {"inn_name": "歯車の宿", "armory_name": "蒸気の工房",
        "name": "歯車の街",
        "inn": [[T, "歯車ノ宿ダ。夜ハ蒸気ノ音ガスル。……慣レレバ、子守唄ダ。", ""],
                [T, "休ンデイキナ。上ハ、モウスグダロウ？", ""],
                ["sona", "……ええ。もうすぐ、ね。", "serious"]],
        "hangouts": ["h6_workshop", "h6_nine"],
        "presents": ["g_sona_driver", "g_john_warmer", "g_nine_musicbox"]},
}

# 建物の中で、宿の主人と武具屋が立つ所（元の絵 1536x1024 の座標。カウンターの前）
ROOM_SPOTS = {
    3: {"inn": (1357, 540), "armory": (747, 395)},
    4: {"inn": (1340, 585), "armory": (757, 430)},
    5: {"inn": (385, 616), "armory": (1330, 552)},
    6: {"inn": (1340, 580), "armory": (770, 432)},
}
