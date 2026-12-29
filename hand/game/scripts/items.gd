# 回復アイテム。○で使い、○を押しながら十字キー左右で持ち替える。1章の間は使った分が減ったまま続く
class_name Items
extends RefCounted

const LIST := [
	{"id": "apple", "name": "アップルグミ", "heal": 0.30, "max": 5, "col": Color(0.93, 0.26, 0.28)},
	{"id": "lemon", "name": "レモングミ", "heal": 0.60, "max": 2, "col": Color(1.0, 0.84, 0.22)},
]
static var stock := [5, 2]
static var sel := 0
static var _keep := [5, 2]

static func refill() -> void:
	for i in LIST.size(): stock[i] = LIST[i].max
	sel = 0
static func mark() -> void: _keep = stock.duplicate()       # 戦いの始めの数。やり直す時はここへ戻す
static func rewind() -> void: stock = _keep.duplicate()
static func turn(n: int) -> void: sel = posmod(sel + n, LIST.size())
