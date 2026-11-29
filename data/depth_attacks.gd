# 2.5D バトル用の敵の技。2D のときは使わない。
# dz は奥行き方向の半分の幅。床に赤い範囲が予告され、奥行きや左右にずれればかわせる。
# 画面全体を覆う技（大咆哮などの at_self）は従来どおり「面攻撃」で、ジャンプかガードでしのぐ。
#   lane   : 横一列。狙われた奥行きの帯を床が走る → 奥か手前へずれてかわす
#   column : 縦一列。奥から手前まで貫く柱 → 左右へかわす
#   circle : 円。狙われた場所を中心に爆ぜる → どちらへでも離れればかわせる
# 組み合わせ技（aoe の pattern。battle.gd の spawn_depth_pattern が複数の範囲に分けて出す）
#   cross   : 十字。横一列と縦一列が同時に来る → ななめに抜ける
#   gap     : 床を奥・中・手前の三本に分け、二本が崩れる → 光っていない一本へ逃げ込む
#   columns : 柱が一つおきに二回に分けて落ちる → 一回目の隙間に入り、二回目は一回目の跡へ
#   chase   : 足元に円が五回続けて落ちる → 立ち止まらずに動き続ける
#   ring    : 敵のまわりがドーナツ型に爆ぜる → 敵の懐（輪の内側）へ飛び込む
extends RefCounted

const LANE := {"name": "地走り", "range": 900, "windup": 0.5, "active": 0.2, "recovery": 0.9, "power": 1.4, "cooldown": 6.5,
	"aoe": {"w": 1400, "h": 90, "dz": 24.0, "delay": 1.4, "hits": 1, "interval": 0.1, "shape": "lane"}, "depth_kind": "side"}
const COLUMN := {"name": "天穿ち", "range": 900, "windup": 0.5, "active": 0.2, "recovery": 0.9, "power": 1.5, "cooldown": 7.5,
	"aoe": {"w": 130, "h": 420, "dz": 999.0, "delay": 1.3, "hits": 1, "interval": 0.1, "shape": "column"}, "depth_kind": "lr"}
const CIRCLE := {"name": "爆砕", "range": 700, "windup": 0.5, "active": 0.2, "recovery": 0.8, "power": 1.3, "cooldown": 5.5,
	"aoe": {"w": 280, "h": 200, "dz": 46.0, "delay": 1.2, "hits": 1, "interval": 0.1, "shape": "circle"}, "depth_kind": "away"}

const CROSS := {"name": "十字烈波", "range": 900, "windup": 0.6, "active": 0.2, "recovery": 1.0, "power": 1.5, "cooldown": 9.0,
	"aoe": {"pattern": "cross", "h": 300, "delay": 1.5, "hits": 1, "interval": 0.1}, "depth_kind": "cross"}
const GAP := {"name": "地脈崩し", "range": 1200, "windup": 0.6, "active": 0.2, "recovery": 1.1, "power": 1.6, "cooldown": 11.0, "phase": 1,
	"aoe": {"pattern": "gap", "h": 120, "delay": 1.7, "hits": 1, "interval": 0.1}, "depth_kind": "gap"}
const COLUMNS := {"name": "連柱", "range": 1200, "windup": 0.6, "active": 0.2, "recovery": 1.4, "power": 1.4, "cooldown": 11.0, "phase": 1,
	"aoe": {"pattern": "columns", "h": 420, "delay": 1.4, "delay2": 2.4, "hits": 1, "interval": 0.1}, "depth_kind": "columns"}
const CHASE := {"name": "追尾流星", "range": 1000, "windup": 0.5, "active": 0.2, "recovery": 2.6, "power": 1.0, "cooldown": 12.0, "phase": 2,
	"aoe": {"pattern": "chase", "w": 200, "h": 200, "dz": 34.0, "count": 5, "step": 0.45, "delay": 1.0, "hits": 1, "interval": 0.1}, "depth_kind": "chase"}
const RING := {"name": "外輪爆", "range": 520, "windup": 0.6, "active": 0.2, "recovery": 1.0, "power": 1.5, "cooldown": 10.0,
	"aoe": {"pattern": "ring", "w": 1000, "h": 200, "inner": 0.3, "delay": 1.5, "hits": 1, "interval": 0.1}, "depth_kind": "inside"}

# 層ごとにボスへ足す組み合わせ技（上の層ほど種類が増える）
const BOSS_EXTRA := {
	1: [RING],
	2: [RING, CROSS],
	3: [RING, CROSS, COLUMNS],
	4: [CROSS, COLUMNS, GAP],
	5: [RING, COLUMNS, GAP, CHASE],
	6: [CROSS, GAP, CHASE],
	7: [RING, CROSS, COLUMNS, GAP, CHASE],
}
# 強敵（elite）が第三層から使う組み合わせ技
const ELITE_EXTRA := [CROSS, RING, COLUMNS]


# 敵のデータに 2.5D 用の技を足したコピーを返す
static func augment(data: Dictionary, kind: String, floor_num: int = 1) -> Dictionary:
	var d: Dictionary = data.duplicate(true)
	var adds: Array = []
	if d.get("boss", false):
		adds = [LANE, COLUMN, CIRCLE]
		adds.append_array(BOSS_EXTRA.get(clampi(floor_num, 1, 7), []))
	elif kind == "elite":
		adds = [LANE if d["ai"] in ["melee", "charger"] else CIRCLE]
		if floor_num >= 3:
			adds.append(ELITE_EXTRA[(floor_num + d["ai"].length()) % ELITE_EXTRA.size()])
	elif d["ai"] == "ranged":
		adds = [CIRCLE]
	elif d["ai"] == "charger":
		adds = [LANE]
	for a in adds:
		var at: Dictionary = a.duplicate(true)
		if not d.get("boss", false):
			at.erase("phase")
			# 雑魚は弱め・間隔長め・小さめ
			at["power"] *= 0.65
			at["cooldown"] *= 1.8
			if a == CIRCLE:
				at["aoe"]["w"] = min(at["aoe"]["w"], 220)
		d["attacks"].append(at)
	return d
