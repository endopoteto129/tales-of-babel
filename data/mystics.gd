# 秘奥義（オーバーリミッツ中、画面中央の秘奥義ゲージを使って放つ大技）
# 1段：操作キャラの単独秘奥義、2段：＋ランダムな仲間1人、3段：＋もう1人の合体秘奥義。
# DUO / TRIO のキーは参加者の id を名前順に + でつないだもの。lines はカットインの台詞。
extends RefCounted

# 人間のボスの秘奥義（12-14）。OVL中に一度放つ。ジャストガード・ジャスト回避はできない（構えれば半分）
const BOSS := {
	"boss_nene": {"name": "千影・嘘月の舞", "style": "blade", "color": Color(0.95, 0.45, 0.65), "line": "見て……私だけを、見てよ！"},
	"john_rival": {"name": "剛覇・闘神撃", "style": "fist", "color": Color(1.0, 0.6, 0.3), "line": "これが……闘技場の頂点の拳だ！"},
	"boss_val": {"name": "グランド・ジャッジメント", "style": "magic", "color": Color(0.7, 0.5, 1.0), "line": "大義の前に、ひれ伏せ……！"},
	"boss_zone": {"name": "殲滅指令・ゼロアワー", "style": "gun", "color": Color(0.6, 0.9, 0.7), "line": "作戦終了の時刻だ。――全弾、撃て。"},
	"boss_shasta": {"name": "王権・天光覇斬", "style": "blade", "color": Color(1.0, 0.85, 0.4), "line": "ひざまずけ。……僕が、この塔の王だ！"},
}

const SOLO := {
	"ren": {"name": "紅蓮・天穿斬", "style": "blade", "power": 9.0, "hits": 14, "shape": "pillar", "element": "fire", "color": Color(1.0, 0.35, 0.25),
		"line": "ここで決める……！　天まで、穿て！"},
	"angie": {"name": "インディグネイション", "style": "magic", "power": 9.5, "hits": 16, "shape": "pillar", "element": "thunder", "color": Color(1.0, 0.95, 0.45),
		"fx": "el_thunder", "line": "天の光よ、裁きの雷となりて――降り注げ！", "shout": ["インディグネイション！"]},
	"sona": {"name": "アストラル・ゼロショット", "style": "gun", "power": 9.0, "hits": 18, "shape": "meteor", "element": "wind", "color": Color(0.5, 0.9, 1.0),
		"line": "全弾装填。……この一発で、終わらせる！"},
	"jin": {"name": "月下・千刃一閃", "style": "blade", "power": 9.0, "hits": 20, "shape": "spikes", "element": "ice", "color": Color(0.8, 0.9, 1.0),
		"line": "ほな、ええとこ見せたろか――月まで斬り上げや！"},
	"john": {"name": "覇王・天地崩拳", "style": "fist", "power": 9.5, "hits": 12, "shape": "burst", "element": "earth", "color": Color(1.0, 0.75, 0.3),
		"line": "オレの拳は……仲間のためにある！"},
}

const DUO := {
	"angie+ren": {"name": "灼焔魔皇陣", "power": 14.0, "hits": 20, "shape": "pillar", "element": "fire", "color": Color(1.0, 0.45, 0.2)},
	"ren+sona": {"name": "天穿つ流星弾", "power": 14.0, "hits": 22, "shape": "meteor", "element": "wind", "color": Color(0.5, 0.9, 1.0)},
	"jin+ren": {"name": "月影・千刃竹取", "power": 14.0, "hits": 24, "shape": "spikes", "element": "ice", "color": Color(0.8, 0.9, 1.0)},
	"john+ren": {"name": "覇王獅子吼撃", "power": 15.0, "hits": 16, "shape": "burst", "element": "earth", "color": Color(1.0, 0.75, 0.3)},
	"angie+sona": {"name": "星雷のバラッド", "power": 14.0, "hits": 22, "shape": "meteor", "element": "thunder", "color": Color(1.0, 0.9, 0.55), "fx": "el_thunder"},
	"angie+jin": {"name": "雷月・紫電一閃", "power": 14.0, "hits": 24, "shape": "spikes", "element": "thunder", "color": Color(0.85, 0.7, 1.0), "fx": "el_thunder"},
	"angie+john": {"name": "雷神覇王撃", "power": 15.0, "hits": 18, "shape": "burst", "element": "thunder", "color": Color(1.0, 0.85, 0.4), "fx": "el_thunder"},
	"jin+sona": {"name": "月影流星陣", "power": 14.0, "hits": 26, "shape": "storm", "element": "wind", "color": Color(0.6, 0.85, 1.0)},
	"john+sona": {"name": "鉄華轟砲", "power": 15.0, "hits": 18, "shape": "meteor", "element": "earth", "color": Color(1.0, 0.8, 0.45)},
	"jin+john": {"name": "剛月破断撃", "power": 15.0, "hits": 20, "shape": "wave", "element": "ice", "color": Color(0.85, 0.85, 1.0)},
}

const TRIO := {
	"angie+ren+sona": {"name": "星焔のレクイエム", "power": 21.0, "hits": 30, "shape": "meteor", "element": "fire", "color": Color(1.0, 0.55, 0.6)},
	"angie+jin+ren": {"name": "月下紅蓮華", "power": 21.0, "hits": 30, "shape": "pillar", "element": "fire", "color": Color(1.0, 0.5, 0.7)},
	"angie+john+ren": {"name": "焦天覇王撃", "power": 22.0, "hits": 26, "shape": "burst", "element": "fire", "color": Color(1.0, 0.6, 0.2)},
	"jin+ren+sona": {"name": "千夜一閃・流星群", "power": 21.0, "hits": 34, "shape": "storm", "element": "wind", "color": Color(0.6, 0.85, 1.0)},
	"john+ren+sona": {"name": "轟天砲撃陣", "power": 22.0, "hits": 28, "shape": "meteor", "element": "earth", "color": Color(1.0, 0.8, 0.45)},
	"jin+john+ren": {"name": "剛月一刀破", "power": 22.0, "hits": 26, "shape": "wave", "element": "ice", "color": Color(0.85, 0.85, 1.0)},
	"angie+jin+sona": {"name": "紫電月華・流星雨", "power": 21.0, "hits": 34, "shape": "storm", "element": "thunder", "color": Color(0.85, 0.75, 1.0), "fx": "el_thunder"},
	"angie+john+sona": {"name": "天雷砲火・覇王陣", "power": 22.0, "hits": 28, "shape": "meteor", "element": "thunder", "color": Color(1.0, 0.85, 0.45), "fx": "el_thunder"},
	"angie+jin+john": {"name": "雷月覇王斬", "power": 22.0, "hits": 28, "shape": "pillar", "element": "thunder", "color": Color(1.0, 0.8, 0.6), "fx": "el_thunder"},
	"jin+john+sona": {"name": "三曜・天地一閃", "power": 22.0, "hits": 30, "shape": "wave", "element": "wind", "color": Color(0.7, 0.95, 0.85)},
}

# 合体秘奥義でのカットイン台詞。人数（2 or 3）ごと
const LINES := {
	2: {
		"ren": "合わせろ……これが俺たちの全力だ！",
		"angie": "いいわ、燃やし尽くしてあげる！",
		"sona": "照準、ロック――外さない！",
		"jin": "ほな、月まで斬り上げたろか！",
		"john": "うおおおッ！　砕けろォ！",
	},
	3: {
		"ren": "みんな、行くぞ――！",
		"angie": "あたしたちの魔法、見せてあげる！",
		"sona": "背中は任せて。……全部、撃ち抜く！",
		"jin": "この一撃、物語の見せ場にしたるわ！",
		"john": "……オレたちは、負けん！",
	},
}


static func key(ids: Array) -> String:
	var s: Array = ids.duplicate()
	s.sort()
	return "+".join(s)


# core = 操作キャラ。allies = 加わる仲間（0〜2人）
static func pick(core: String, allies: Array) -> Dictionary:
	var members: Array = [core] + allies
	var md: Dictionary
	var lines := {}
	if allies.is_empty():
		md = SOLO.get(core, SOLO["ren"]).duplicate()
		lines[core] = md.get("line", "")
	else:
		var table: Dictionary = DUO if members.size() == 2 else TRIO
		md = table.get(key(members), SOLO.get(core, SOLO["ren"])).duplicate()
		for cid in members:
			lines[cid] = LINES[members.size()].get(cid, "")
	md["lines"] = lines
	md["members"] = members
	return md
