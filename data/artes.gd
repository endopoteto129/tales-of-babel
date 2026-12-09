# 術技データ。
# kind: tech=特技 / arcane=奥義 / spell=攻撃術 / heal=回復術 / support=補助術
# 特技は通常攻撃から、奥義は特技からキャンセルで繋がる（テイルズ伝統のチェイン）。
# mystic=秘奥義
extends RefCounted

# 術技コンボの初期の並び（覚えている術技だけを、この順に枠へ入れる）。プレイヤーが枠を触ったら、それ以降は触らない。
# レン：間合いを詰め→打ち上げ→空中で刻み→獅子戦吼で吹き飛ばし、鳳凰天駆で追いすがってとどめ
# アンジー：詠唱の短い術から長い大魔術へ。回復・補助は入れない
# ソナ：連射で止め、スタンで縫い止め、爆発でまとめて、最後に狙撃
# ジン：相手を翻弄するように動きながら斬り刻む（12-09 ユキが気に入った並びのまま）
# ジョン：拳の連打から打ち上げ、空中蹴り、地面に叩きつけて大技
const DEFAULT_CHAIN := {
	"ren": ["sanzasame", "sougazan", "kogahazan", "majinken", "senkuu", "rekkuuzan", "akisasame", "shunjinken", "shishisenkou", "houou", "souga"],
	"angie": ["fireball", "aquaedge", "lightning", "icicle", "airthrust", "stoneblast", "freezelancer", "thunderblade", "eruption"],
	"sona": ["rapidshot", "twinbullet", "stunbullet", "grenade", "flashbomb", "raybullet", "gatling", "chargeshot", "deadlyaim"],
	"jin": ["oborozuki", "tsubame", "hinezumi", "mikazuki", "taketori", "ryuunotama", "tsukikage", "hourai", "hotoke", "hagoromo"],
	"john": ["renga", "shouhaken", "hienrenkyaku", "ressenkou", "shoutei", "kuuhazan", "shikou", "bakusaishou", "goumajin"],
}

const DATA := {
	# ---------- レン（剣） ----------
	"majinken": {
		"name": "魔神剣", "kind": "tech", "tp": 6,
		"startup": 0.10, "active": 0.06, "recovery": 0.28, "power": 1.1,
		"projectile": {"speed": 620, "w": 40, "h": 46, "life": 0.9, "pierce": false, "shape": "wave"},
		"color": Color(1.0, 0.85, 0.5), "desc": "地を這う衝撃波を放つ。",
	},
	"sougazan": {
		"name": "蒼破刃", "kind": "tech", "tp": 8,
		"startup": 0.08, "active": 0.10, "recovery": 0.30, "power": 0.9, "hits": 2, "hit_interval": 0.12,
		"reach": 90, "height": 90, "knock": 30, "launch": 0, "fx": "slash",
		"projectile": {"speed": 560, "w": 46, "h": 70, "life": 0.6, "pierce": true, "shape": "wave"},
		"color": Color(0.5, 0.8, 1.0), "desc": "斬撃と同時に蒼い衝撃波を飛ばす。",
	},
	"kogahazan": {
		"name": "虎牙破斬", "kind": "tech", "tp": 9,
		"startup": 0.06, "active": 0.30, "recovery": 0.30, "power": 0.95, "hits": 2, "hit_interval": 0.15,
		"reach": 80, "height": 120, "knock": 20, "launch": 520, "jump": 380, "fx": "rise",
		"color": Color(1.0, 0.6, 0.3), "desc": "斬り上げから斬り下ろす二段斬り。敵を打ち上げる。",
	},
	"akisasame": {
		"name": "秋沙雨", "kind": "arcane", "tp": 16,
		"startup": 0.08, "active": 0.55, "recovery": 0.35, "power": 0.55, "hits": 7, "hit_interval": 0.07,
		"reach": 96, "height": 60, "knock": 6, "dash": 90, "fx": "thrust",
		"color": Color(1.0, 0.95, 0.7), "desc": "目にも止まらぬ連続突き。",
	},
	"shishisenkou": {
		"name": "獅子戦吼", "kind": "arcane", "tp": 18,
		"startup": 0.16, "active": 0.14, "recovery": 0.40, "power": 2.4,
		"reach": 110, "height": 110, "knock": 420, "launch": 260, "fx": "lion",
		"color": Color(1.0, 0.7, 0.2), "desc": "獅子の闘気を叩きつけ、大きく吹き飛ばす。",
	},
	"souga": {
		"name": "魔神剣・双牙", "kind": "arcane", "tp": 14,
		"startup": 0.10, "active": 0.06, "recovery": 0.30, "power": 1.0,
		"projectile": {"speed": 640, "w": 44, "h": 52, "life": 0.9, "pierce": false, "shape": "wave", "count": 2, "interval": 0.14},
		"color": Color(1.0, 0.75, 0.4), "desc": "魔神剣を二連続で放つ。",
	},
	# ---------- アンジー（魔術） ----------
	"fireball": {
		"name": "ファイアボール", "kind": "spell", "tp": 8, "cast": 0.7, "power": 0.9, "element": "fire",
		"projectile": {"speed": 520, "w": 30, "h": 30, "life": 1.6, "pierce": false, "shape": "orb", "count": 3, "interval": 0.15, "homing": true},
		"color": Color(1.0, 0.45, 0.15), "desc": "火球を三つ放つ。",
	},
	"icicle": {
		"name": "アイシクル", "kind": "spell", "tp": 12, "cast": 1.1, "power": 0.7, "element": "ice",
		"aoe": {"w": 120, "h": 120, "delay": 0.2, "hits": 3, "interval": 0.18, "shape": "spikes"},
		"color": Color(0.6, 0.9, 1.0), "desc": "敵の足元から氷柱を突き上げる。",
	},
	"airthrust": {
		"name": "エアスラスト", "kind": "spell", "tp": 10, "cast": 0.9, "power": 0.45, "element": "wind",
		"aoe": {"w": 110, "h": 160, "delay": 0.1, "hits": 6, "interval": 0.1, "shape": "storm"},
		"color": Color(0.6, 1.0, 0.7), "desc": "真空の刃で敵を切り刻む。",
	},
	"thunderblade": {
		"name": "サンダーブレード", "kind": "spell", "tp": 22, "cast": 2.0, "power": 0.7, "element": "thunder",
		"aoe": {"w": 220, "h": 260, "delay": 0.35, "hits": 5, "interval": 0.12, "shape": "pillar"},
		"color": Color(1.0, 1.0, 0.4), "desc": "雷の剣を突き立て、周囲に放電する上級術。",
	},
	"eruption": {
		"name": "イラプション", "kind": "spell", "tp": 26, "cast": 2.3, "power": 0.6, "element": "fire",
		"aoe": {"w": 280, "h": 180, "delay": 0.4, "hits": 7, "interval": 0.1, "shape": "burst"},
		"color": Color(1.0, 0.35, 0.1), "desc": "地中からマグマを噴出させる上級術。",
	},
	"firstaid": {
		"name": "ファーストエイド", "kind": "heal", "tp": 9, "cast": 1.0, "heal": 1.1,
		"color": Color(0.6, 1.0, 0.6), "desc": "古式魔術の治癒術。味方一人のHPを回復する。",
	},
	"barrier": {
		"name": "バリアー", "kind": "support", "tp": 12, "cast": 1.0,
		"buff": {"stat": "def", "mult": 1.4, "time": 25.0, "all": true},
		"color": Color(0.6, 0.8, 1.0), "desc": "味方全員の防御力を上げる。",
	},
	# ---------- ソナ（銃） ----------
	"rapidshot": {
		"name": "ラピッドショット", "kind": "tech", "tp": 6,
		"startup": 0.08, "active": 0.05, "recovery": 0.24, "power": 0.6,
		"projectile": {"speed": 1000, "w": 18, "h": 10, "life": 0.8, "shape": "bullet", "count": 4, "interval": 0.07},
		"color": Color(1.0, 0.9, 0.5), "desc": "銃弾を素早く四連射する。",
	},
	"healbullet": {
		"name": "ヒールバレット", "kind": "heal", "tp": 9, "cast": 0.6, "heal": 1.0,
		"color": Color(0.5, 1.0, 0.7), "desc": "治癒薬を込めた弾で、味方一人のHPを回復する。",
	},
	"grenade": {
		"name": "グレネード", "kind": "tech", "tp": 9,
		"startup": 0.18, "active": 0.05, "recovery": 0.3, "power": 1.2, "element": "fire",
		"aoe": {"w": 130, "h": 110, "delay": 0.45, "hits": 1, "interval": 0.1, "shape": "burst", "range": 300},
		"color": Color(1.0, 0.55, 0.2), "desc": "爆薬を放り投げ、着弾点を吹き飛ばす。",
	},
	"stunbullet": {
		"name": "スタンバレット", "kind": "tech", "tp": 8,
		"startup": 0.12, "active": 0.05, "recovery": 0.26, "power": 0.8, "element": "thunder", "stun": 1.4,
		"projectile": {"speed": 900, "w": 22, "h": 14, "life": 0.9, "shape": "bullet"},
		"color": Color(1.0, 1.0, 0.4), "desc": "電撃弾で敵を痺れさせ、長く怯ませる。",
	},
	"raybullet": {
		"name": "レイバレット", "kind": "arcane", "tp": 16,
		"startup": 0.22, "active": 0.05, "recovery": 0.35, "power": 0.5, "element": "light",
		"projectile": {"speed": 1300, "w": 80, "h": 16, "life": 0.9, "pierce": true, "multi": 5, "shape": "lance"},
		"color": Color(0.7, 1.0, 1.0), "desc": "魔学の光線弾。敵を貫き、何度も焼き焦がす。",
	},
	"medicalfield": {
		"name": "メディカルフィールド", "kind": "heal", "tp": 20, "cast": 1.5, "heal": 0.8, "all": true,
		"color": Color(0.6, 1.0, 0.8), "desc": "治癒フィールドを展開し、味方全員を回復する。",
	},
	"revivebullet": {
		"name": "リヴァイブバレット", "kind": "heal", "tp": 26, "cast": 1.6, "heal": 0.5, "revive": true,
		"color": Color(1.0, 1.0, 0.6), "desc": "蘇生薬の弾丸。戦闘不能の味方を復活させる。",
	},
	"deadlyaim": {
		"name": "デッドリーエイム", "kind": "arcane", "tp": 18,
		"startup": 0.45, "active": 0.05, "recovery": 0.35, "power": 3.2,
		"projectile": {"speed": 1500, "w": 30, "h": 14, "life": 0.9, "shape": "bullet"},
		"color": Color(1.0, 0.5, 0.5), "desc": "狙い澄ました一撃必殺の狙撃。",
	},
	# ---------- ジン（刀） ※奥義は竹取物語の五つの宝にちなむ ----------
	"oborozuki": {
		"name": "朧月", "kind": "tech", "tp": 7,
		"startup": 0.12, "active": 0.16, "recovery": 0.28, "power": 1.5,
		"reach": 80, "height": 70, "knock": 120, "dash": 760, "fx": "iai",
		"color": Color(0.8, 0.85, 1.0), "desc": "月影のごとく踏み込み、居合で斬り抜ける。",
	},
	"tsubame": {
		"name": "燕の子安貝", "kind": "tech", "tp": 8,
		"startup": 0.06, "active": 0.28, "recovery": 0.3, "power": 0.8, "hits": 3, "hit_interval": 0.09,
		"reach": 84, "height": 130, "knock": 10, "launch": 560, "jump": 400, "fx": "rise",
		"color": Color(0.7, 0.9, 1.0), "desc": "燕のように舞い上がりながら斬り上げる。",
	},
	"hinezumi": {
		"name": "火鼠の皮衣", "kind": "tech", "tp": 8, "element": "fire",
		"startup": 0.08, "active": 0.2, "recovery": 0.28, "power": 0.75, "hits": 3, "hit_interval": 0.08,
		"reach": 100, "height": 90, "knock": 60, "fx": "slash",
		"color": Color(1.0, 0.45, 0.2), "desc": "燃えない衣の伝説を纏い、炎の刃で三度斬る。",
	},
	"taketori": {
		"name": "竹取一閃", "kind": "arcane", "tp": 15,
		"startup": 0.3, "active": 0.14, "recovery": 0.35, "power": 2.8,
		"reach": 150, "height": 100, "knock": 300, "dash": 500, "fx": "iai",
		"color": Color(0.9, 1.0, 0.7), "desc": "竹を割るがごとき神速の一閃。",
	},
	"ryuunotama": {
		"name": "龍の首の珠", "kind": "arcane", "tp": 18, "element": "thunder",
		"startup": 0.2, "active": 0.05, "recovery": 0.35, "power": 0.6,
		"aoe": {"w": 160, "h": 200, "delay": 0.25, "hits": 5, "interval": 0.1, "shape": "pillar", "range": 260},
		"color": Color(1.0, 1.0, 0.5), "desc": "龍の珠の力を借り、雷を呼び落とす。",
	},
	"hourai": {
		"name": "蓬莱の玉の枝", "kind": "arcane", "tp": 20,
		"startup": 0.08, "active": 0.7, "recovery": 0.35, "power": 0.45, "hits": 9, "hit_interval": 0.07,
		"reach": 110, "height": 100, "knock": 6, "dash": 50, "fx": "slash",
		"color": Color(1.0, 0.8, 0.9), "desc": "玉の枝のごとく枝分かれする無数の斬撃。",
	},
	# ---------- ジョン（格闘） ----------
	"renga": {
		"name": "連牙弾", "kind": "tech", "tp": 6,
		"startup": 0.04, "active": 0.36, "recovery": 0.24, "power": 0.45, "hits": 5, "hit_interval": 0.07,
		"reach": 70, "height": 70, "knock": 8, "dash": 60, "fx": "punch",
		"color": Color(1.0, 0.9, 0.6), "desc": "拳を連続で叩き込む。",
	},
	"shouhaken": {
		"name": "昇破拳", "kind": "tech", "tp": 8,
		"startup": 0.06, "active": 0.22, "recovery": 0.32, "power": 1.2, "hits": 2, "hit_interval": 0.1,
		"reach": 64, "height": 130, "knock": 10, "launch": 600, "jump": 420, "fx": "rise",
		"color": Color(1.0, 0.6, 0.4), "desc": "跳び上がりながらのアッパー。",
	},
	"kuuhazan": {
		"name": "空破衝", "kind": "tech", "tp": 7,
		"startup": 0.08, "active": 0.24, "recovery": 0.28, "power": 1.3,
		"reach": 70, "height": 70, "knock": 260, "dash": 620, "fx": "thrust",
		"color": Color(0.7, 1.0, 0.7), "desc": "一気に間合いを詰めて突進する。",
	},
	"bakusaishou": {
		"name": "爆砕掌", "kind": "arcane", "tp": 15,
		"startup": 0.14, "active": 0.12, "recovery": 0.36, "power": 2.6,
		"reach": 80, "height": 90, "knock": 360, "launch": 200, "fx": "burst",
		"color": Color(1.0, 0.5, 0.2), "desc": "闘気を込めた掌底で敵を爆砕する。",
	},
	"shikou": {
		"name": "獅吼爆砕陣", "kind": "arcane", "tp": 22,
		"startup": 0.20, "active": 0.40, "recovery": 0.45, "power": 0.8, "hits": 4, "hit_interval": 0.1,
		"reach": 200, "height": 120, "offset": -100, "knock": 200, "launch": 300, "fx": "quake",
		"color": Color(1.0, 0.8, 0.3), "desc": "地面を砕き、周囲の敵をまとめて吹き飛ばす。",
	},
	# ================= 2026-12-04 追加の術技 =================
	# ---------- レン ----------
	"sanzasame": {
		"name": "散沙雨", "kind": "tech", "tp": 6,
		"startup": 0.05, "active": 0.32, "recovery": 0.24, "power": 0.5, "hits": 4, "hit_interval": 0.07,
		"reach": 86, "height": 60, "knock": 6, "dash": 40, "fx": "thrust",
		"color": Color(1.0, 0.95, 0.75), "desc": "その場で素早く四度突く。",
	},
	"shunjinken": {
		"name": "瞬迅剣", "kind": "tech", "tp": 7,
		"startup": 0.10, "active": 0.14, "recovery": 0.26, "power": 1.4,
		"reach": 90, "height": 60, "knock": 180, "dash": 820, "fx": "thrust",
		"color": Color(0.85, 0.95, 1.0), "desc": "一瞬で踏み込み、鋭く突き抜ける。",
	},
	"senkuu": {
		"name": "閃空裂破", "kind": "arcane", "tp": 16,
		"startup": 0.08, "active": 0.42, "recovery": 0.34, "power": 0.6, "hits": 5, "hit_interval": 0.08,
		"reach": 90, "height": 140, "knock": 10, "launch": 560, "jump": 460, "fx": "rise",
		"color": Color(0.7, 0.9, 1.0), "desc": "回転しながら舞い上がり、敵を巻き込んで斬り上げる。",
	},
	"rekkuuzan": {
		"name": "裂空斬", "kind": "arcane", "tp": 15,
		"startup": 0.08, "active": 0.5, "recovery": 0.32, "power": 0.55, "hits": 6, "hit_interval": 0.08,
		"reach": 100, "height": 90, "knock": 20, "dash": 260, "fx": "slash",
		"color": Color(0.9, 0.95, 1.0), "desc": "回転斬りで前へ突き進む。",
	},
	"houou": {
		"name": "鳳凰天駆", "kind": "arcane", "tp": 20, "element": "fire",
		"startup": 0.18, "active": 0.3, "recovery": 0.38, "power": 1.0, "hits": 3, "hit_interval": 0.1,
		"reach": 120, "height": 110, "knock": 320, "launch": 220, "dash": 560, "fx": "burst",
		"color": Color(1.0, 0.5, 0.2), "desc": "炎の鳳凰をまとって突撃し、まとめて焼き払う。",
	},
	# ---------- アンジー ----------
	"aquaedge": {
		"name": "アクアエッジ", "kind": "spell", "tp": 7, "cast": 0.5, "power": 0.6, "element": "water",
		"projectile": {"speed": 700, "w": 34, "h": 20, "life": 1.2, "pierce": true, "shape": "lance", "count": 3, "interval": 0.1},
		"color": Color(0.4, 0.7, 1.0), "desc": "水の刃を三つ、すばやく撃ち出す。詠唱が短い。",
	},
	"stoneblast": {
		"name": "ストーンブラスト", "kind": "spell", "tp": 12, "cast": 1.0, "power": 0.65, "element": "earth",
		"aoe": {"w": 150, "h": 100, "delay": 0.2, "hits": 4, "interval": 0.14, "shape": "spikes"},
		"color": Color(0.8, 0.65, 0.4), "desc": "地面から岩を突き上げ、敵を打ち据える。",
	},
	"lightning": {
		"name": "ライトニング", "kind": "spell", "tp": 9, "cast": 0.6, "power": 1.1, "element": "thunder",
		"aoe": {"w": 90, "h": 220, "delay": 0.1, "hits": 1, "interval": 0.1, "shape": "pillar"},
		"color": Color(1.0, 1.0, 0.5), "desc": "敵の頭上に雷を一閃落とす。詠唱が短い。",
	},
	"freezelancer": {
		"name": "フリーズランサー", "kind": "spell", "tp": 16, "cast": 1.4, "power": 0.75, "element": "ice",
		"projectile": {"speed": 900, "w": 60, "h": 18, "life": 1.0, "pierce": true, "multi": 2, "shape": "lance", "count": 4, "interval": 0.09},
		"color": Color(0.7, 0.95, 1.0), "desc": "氷の槍を次々と撃ち出し、敵を貫く。",
	},
	"sharpness": {
		"name": "シャープネス", "kind": "support", "tp": 12, "cast": 1.0,
		"buff": {"stat": "atk", "mult": 1.3, "time": 25.0, "all": true},
		"color": Color(1.0, 0.6, 0.5), "desc": "味方全員の攻撃力を上げる。",
	},
	# ---------- ソナ ----------
	"twinbullet": {
		"name": "ツインバレット", "kind": "tech", "tp": 6,
		"startup": 0.08, "active": 0.05, "recovery": 0.22, "power": 0.95,
		"projectile": {"speed": 1100, "w": 20, "h": 10, "life": 0.8, "shape": "bullet", "count": 2, "interval": 0.05},
		"color": Color(1.0, 0.95, 0.7), "desc": "二丁で同時に撃ち抜く。",
	},
	"flashbomb": {
		"name": "フラッシュボム", "kind": "tech", "tp": 9, "element": "light", "stun": 1.2,
		"startup": 0.16, "active": 0.05, "recovery": 0.3, "power": 0.7,
		"aoe": {"w": 160, "h": 120, "delay": 0.4, "hits": 1, "interval": 0.1, "shape": "burst", "range": 260},
		"color": Color(1.0, 1.0, 0.85), "desc": "閃光弾を投げ、周りの敵の目をくらませて怯ませる。",
	},
	"gatling": {
		"name": "ガトリングレイン", "kind": "arcane", "tp": 18,
		"startup": 0.2, "active": 0.05, "recovery": 0.36, "power": 0.35,
		"aoe": {"w": 200, "h": 200, "delay": 0.3, "hits": 10, "interval": 0.07, "shape": "storm", "range": 280},
		"color": Color(1.0, 0.85, 0.5), "desc": "空へ弾をばらまき、雨のように降らせる。",
	},
	"chargeshot": {
		"name": "チャージショット", "kind": "arcane", "tp": 16, "element": "light",
		"startup": 0.35, "active": 0.05, "recovery": 0.34, "power": 1.0,
		"projectile": {"speed": 1100, "w": 70, "h": 40, "life": 1.0, "pierce": true, "multi": 3, "shape": "orb"},
		"color": Color(0.6, 1.0, 1.0), "desc": "魔学の力をためた大きな光弾。敵を貫いて何度も当たる。",
	},
	# ---------- ジン ----------
	"mikazuki": {
		"name": "三日月", "kind": "tech", "tp": 7,
		"startup": 0.1, "active": 0.06, "recovery": 0.26, "power": 1.0,
		"projectile": {"speed": 680, "w": 50, "h": 80, "life": 0.7, "pierce": true, "shape": "wave"},
		"color": Color(0.85, 0.9, 1.0), "desc": "三日月の形の斬撃を飛ばす。",
	},
	"tsukikage": {
		"name": "月影返し", "kind": "tech", "tp": 7,
		"startup": 0.04, "active": 0.2, "recovery": 0.26, "power": 0.7, "hits": 2, "hit_interval": 0.1,
		"reach": 90, "height": 90, "knock": 220, "dash": -200, "fx": "slash",
		"color": Color(0.75, 0.8, 1.0), "desc": "身を引きながら斬り返し、敵を突き放す。",
	},
	"hotoke": {
		"name": "仏の御石の鉢", "kind": "arcane", "tp": 18, "element": "earth",
		"startup": 0.22, "active": 0.3, "recovery": 0.4, "power": 1.0, "hits": 3, "hit_interval": 0.1,
		"reach": 160, "height": 110, "offset": -60, "knock": 260, "launch": 280, "fx": "quake",
		"color": Color(0.9, 0.85, 0.7), "desc": "石の鉢のごとく重い一刀を叩きつけ、大地ごと砕く。",
	},
	"hagoromo": {
		"name": "天の羽衣", "kind": "arcane", "tp": 22, "element": "light",
		"startup": 0.12, "active": 0.7, "recovery": 0.4, "power": 0.5, "hits": 8, "hit_interval": 0.08,
		"reach": 120, "height": 110, "knock": 8, "dash": 420, "fx": "iai",
		"color": Color(1.0, 0.95, 0.85), "desc": "羽衣のように舞いながら、敵の間を斬り抜ける。",
	},
	# ---------- ジョン ----------
	"shoutei": {
		"name": "掌底破", "kind": "tech", "tp": 7,
		"startup": 0.08, "active": 0.12, "recovery": 0.28, "power": 1.5,
		"reach": 70, "height": 80, "knock": 360, "fx": "punch",
		"color": Color(1.0, 0.85, 0.6), "desc": "重い掌底で敵を大きく突き飛ばす。",
	},
	"hienrenkyaku": {
		"name": "飛燕連脚", "kind": "tech", "tp": 7,
		"startup": 0.05, "active": 0.3, "recovery": 0.26, "power": 0.6, "hits": 3, "hit_interval": 0.09,
		"reach": 76, "height": 110, "knock": 12, "launch": 300, "jump": 300, "fx": "rise",
		"color": Color(0.8, 1.0, 0.8), "desc": "跳びながら三連続で蹴り上げる。",
	},
	"goumajin": {
		"name": "剛・魔神拳", "kind": "arcane", "tp": 15,
		"startup": 0.14, "active": 0.06, "recovery": 0.32, "power": 1.6,
		"projectile": {"speed": 560, "w": 70, "h": 70, "life": 0.8, "pierce": true, "shape": "wave"},
		"color": Color(1.0, 0.65, 0.3), "desc": "拳から大きな衝撃波を撃ち出す。",
	},
	"ressenkou": {
		"name": "烈震天衝", "kind": "arcane", "tp": 20, "element": "earth",
		"startup": 0.18, "active": 0.36, "recovery": 0.42, "power": 0.7, "hits": 5, "hit_interval": 0.08,
		"reach": 140, "height": 150, "knock": 40, "launch": 620, "jump": 380, "fx": "rise",
		"color": Color(1.0, 0.75, 0.4), "desc": "大地を蹴って天へ突き上げ、敵を高く打ち上げる。",
	},
}

const KIND_NAME := {"tech": "特技", "arcane": "奥義", "spell": "攻撃術", "heal": "回復術", "support": "補助術", "mystic": "秘奥義"}
