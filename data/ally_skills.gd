# 仲間スキル（十字キー）。押すとその仲間がすぐ技を出し、操作がその仲間へ移る。
# counter：この種類の敵の技（溜め中）にだけ「見切り」が決まり、敵が大きく崩れる。
#   magic … 詠唱・修理など、詠唱帯の出る技（アンジーの封魔陣で打ち消す）
#   snipe … 光ってから撃つ遠距離の狙撃（ソナの狙撃で撃ち落とす）
#   iai   … 光ってから飛び込む斬撃（ジンの居合返しで受け流す）
#   heavy … 連打・突進など続けざまの技（ジョンの剛体受けで止める）
extends RefCounted

const CD := 8.0

const DATA := {
	"angie": {"name": "封魔陣", "counter": "magic", "power": 1.5, "magic": true, "element": "light", "color": Color(0.85, 0.6, 1.0),
		"desc": "足元に陣を張り、詠唱と魔法の弾を打ち消す。詠唱中の敵に当てると大きく崩せる。"},
	"sona": {"name": "狙撃", "counter": "snipe", "power": 1.9, "ranged": true, "color": Color(0.6, 0.95, 0.85),
		"desc": "どこからでも狙った敵を撃ち抜く。光ってから撃つ敵の狙撃を撃ち落とせる。"},
	"jin": {"name": "居合返し", "counter": "iai", "power": 1.7, "color": Color(0.75, 0.85, 1.0),
		"desc": "一瞬で敵の前へ踏み込んで斬る。光ってから飛び込む斬撃を受け流して崩す。"},
	"john": {"name": "剛体受け", "counter": "heavy", "power": 1.5, "color": Color(1.0, 0.7, 0.4),
		"desc": "体で受け止めてから殴り返す。連打や突進を止め、少しの間みんなの被ダメージを減らす。"},
	"maria": {"name": "応急処置", "counter": "", "power": 0.0, "heal": 0.25, "color": Color(0.6, 1.0, 0.7),
		"desc": "全員のHPを少し回復する。"},
}

const KIND_NAME := {"magic": "封魔陣", "snipe": "狙撃", "iai": "居合返し", "heavy": "剛体受け"}


# 敵の技が、どの仲間スキルで返せるか
static func counter_of(act: Dictionary) -> String:
	if act.has("counter"):
		return act["counter"]
	if act.has("interrupt"):
		return "magic"
	if act.get("glint", false):
		return "snipe" if (act.get("magic", false) or act.has("projectile")) else "iai"
	if act.has("chain"):
		return "heavy"
	return ""


static func owner_of(kind: String) -> String:
	for cid in DATA:
		if DATA[cid]["counter"] == kind:
			return cid
	return ""
