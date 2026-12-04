# 装備。武器はキャラごとに専用、防具は誰でも着られる。町の武器・防具屋で、層が上がるほど良い品が並ぶ。
# tier は並び始める段階（第二層=1 … 第六層=5）。stats は Game.stat に足される。
extends RefCounted

const WEAPON_PRICE := [0, 240, 480, 680, 900, 1150]   # 層の稼ぎで、新しい段階を7割ほど揃えられる値段
const ARMOR_PRICE := [0, 180, 340, 480, 640, 820]

const WEAPON_NAMES := {
	"ren": ["ロングソード", "バスタードソード", "ミスリルブレード", "蒼天の剣", "バベルブレイド"],
	"angie": ["樫の杖", "星詠みの杖", "ミスリルロッド", "月光の杖", "天球儀の杖"],
	"sona": ["旧式拳銃", "二連装ピストル", "工房製リボルバー", "鷹の目", "星砕きの銃"],
	"jin": ["無銘刀", "竹光・改", "月影", "かぐやの太刀", "蓬莱刀"],
	"john": ["レザーナックル", "鉄甲", "獅子の手甲", "闘技王の拳", "天衝ガントレット"],
}

const ARMOR_NAMES := ["旅装束", "革の外套", "銀糸のコート", "月影の衣", "星織りの外套"]

const WEAPON_FLAVOR := {
	"ren": "レンの剣。", "angie": "アンジーの杖。", "sona": "ソナの銃。", "jin": "ジンの刀。", "john": "ジョンの手甲。",
}


static func all_ids() -> Array:
	var out: Array = []
	for cid in WEAPON_NAMES:
		for t in range(1, 6):
			out.append("w_%s_%d" % [cid, t])
	for t in range(1, 6):
		out.append("a_%d" % t)
	return out


static func get_item(id: String) -> Dictionary:
	if id.begins_with("w_"):
		var parts := id.split("_")
		var cid: String = parts[1]
		var t: int = int(parts[2])
		var st := {}
		match cid:
			"angie":
				st = {"matk": 7 * t + 1, "atk": 2 * t, "tp": 6 * t}
			"sona":
				st = {"atk": 5 * t + 1, "matk": 5 * t + 1}
			"jin":
				st = {"atk": 7 * t, "agi": t}
			"john":
				st = {"atk": 6 * t + 1, "def": 2 * t}
			_:
				st = {"atk": 7 * t + 1}
		return {"id": id, "slot": "weapon", "char": cid, "tier": t, "name": WEAPON_NAMES[cid][t - 1],
			"price": WEAPON_PRICE[t], "stats": st, "desc": WEAPON_FLAVOR[cid] + _stat_text(st)}
	if id.begins_with("a_"):
		var t2: int = int(id.substr(2))
		var st2 := {"def": 4 * t2 + 1, "mdef": 3 * t2 + 1, "hp": 35 * t2}
		return {"id": id, "slot": "armor", "char": "", "tier": t2, "name": ARMOR_NAMES[t2 - 1],
			"price": ARMOR_PRICE[t2], "stats": st2, "desc": "誰でも着られる防具。" + _stat_text(st2)}
	return {}


# この層の店に並ぶ品（その層までの段階）
static func stock_for(floor_n: int) -> Array:
	var top: int = clampi(floor_n - 1, 0, 5)
	var out: Array = []
	if top <= 0:
		return out
	# 新しい段階の品を先に。ひとつ前の段階も残しておく
	for t in range(top, maxi(0, top - 2), -1):
		for cid in WEAPON_NAMES:
			out.append("w_%s_%d" % [cid, t])
		out.append("a_%d" % t)
	return out


const STAT_NAMES := {"hp": "HP", "tp": "TP", "atk": "攻撃", "def": "防御", "matk": "魔攻", "mdef": "魔防", "agi": "素早さ"}


static func _stat_text(st: Dictionary) -> String:
	var parts: Array = []
	for k in ["atk", "matk", "def", "mdef", "hp", "tp", "agi"]:
		if st.has(k):
			parts.append("%s+%d" % [STAT_NAMES[k], st[k]])
	return "　".join(parts)
