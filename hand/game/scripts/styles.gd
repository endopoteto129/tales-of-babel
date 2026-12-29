# スタイル（借りた仲間の力）のデータ。□のコンボ、△のスタイルアクション、パッシブ
class_name Styles
extends RefCounted

# 看破するものの色は、止められる仲間の色とそろえる(Foe.GCOL も同じ表を使う)
const STOP_COL := {"barrier": Color(1.0, 0.34, 0.40), "chant": Color(0.74, 0.50, 1.0), "curse": Color(0.62, 0.86, 0.42), "regen": Color(0.25, 0.95, 0.86)}
# 十字キーの向き -> 仲間
const DIR := {"up": "raiga", "right": "lilica", "down": "bram", "left": "sierra"}
const MATE := {
	"raiga": {"name": "ライガ", "style": "sword", "col": Color(0.85, 0.22, 0.29), "line": "使え、レン！", "guard": "させるかよ！"},
	"lilica": {"name": "リリカ", "style": "magic", "col": Color(0.60, 0.39, 0.88), "line": "しっかり読みなさいよね！", "guard": "触らせないわよ！"},
	"bram": {"name": "ブラム", "style": "shield", "col": Color(0.43, 0.60, 0.36), "line": "僕が前に立ちます！", "guard": "ここは通しません！"},
	"sierra": {"name": "シエラ", "style": "gun", "col": Color(0.18, 0.72, 0.66), "line": "無茶しないでね、レン君", "guard": "まったく、世話が焼けるわね"},
}
const ORDER := ["sword", "magic", "shield", "gun"]
const JP := {"fist": "素手", "sword": "剣", "magic": "魔法", "shield": "盾", "gun": "銃"}
const STOPS := {"sword": "barrier", "magic": "chant", "shield": "curse", "gun": "regen"}

# 1段の書き方:
#  n=技名(空なら表示しない) clip=体の動き dur=全体の秒 hits=当たる時刻の列 dmg=1発の威力
#  kind: melee(前方 r の扇) / disc(投げる盾) / wave(飛ぶ斬撃) / orb(魔法の弾) / bolt(敵の真上から雷) / shot(弾) / ring(周り全部)
#  duo=二人の締め技(duo.gd が当たりと見た目を持つ)  far=遠い時に代わりに出す段  col=光の色  mag=魔法ダメージ  heal=当たるたびに回復  cut=この段の間の被ダメ倍率
const FIST := [
	{"n": "", "clip": "jab", "dur": 0.34, "hits": [0.12], "dmg": 4, "kind": "melee", "r": 1.6},
	{"n": "", "clip": "cross", "dur": 0.38, "hits": [0.14], "dmg": 5, "kind": "melee", "r": 1.6},
	{"n": "", "clip": "hook", "dur": 0.5, "hits": [0.22], "dmg": 7, "kind": "melee", "r": 1.7, "push": 1.0},
]
const SWORD_FAR := {"n": "魔神剣", "clip": "sw_b", "dur": 0.5, "hits": [0.2], "dmg": 34, "kind": "wave", "col": Color(1.0, 0.45, 0.5)}
# 盾を投げる。遠い敵にも盾の段が無駄にならない
const SHIELD_FAR := {"n": "シールドスロー", "clip": "throw", "dur": 0.55, "hits": [0.24], "dmg": 40, "kind": "disc", "cut": 0.5, "col": Color(0.75, 0.95, 0.6)}
# ジャスト回避の後の□。レンが踏み込み、リンク中の仲間も同時に攻撃する
const JUST := {"n": "リンクカウンター", "clip": "hook", "dur": 0.75, "hits": [0.24], "dmg": 90, "kind": "melee", "r": 3.0, "big": true, "just": true, "col": Color(1.0, 0.85, 0.4)}
const JUST_MATE := {
	"raiga": {"clip": "sw_big", "dmg": 95, "far": false},
	"lilica": {"clip": "cast", "dmg": 95, "far": true, "mag": true},
	"bram": {"clip": "shield", "dmg": 80, "far": false},
	"sierra": {"clip": "shoot", "dmg": 75, "far": true, "heal": 15},
}
# OVL中の△。4人分の看破を場の全員に同時にかける
const OVL_ACT := {"n": "オールブレイク", "clip": "sw_big", "dur": 0.7, "hits": [0.26], "dmg": 120, "kind": "ring", "r": 6.0, "big": true}
const MAGIC_STEPS := {
	"fire": {"n": "ファイアボール", "clip": "cast", "dur": 0.85, "hits": [0.42], "dmg": 70, "kind": "orb", "col": Color(1.0, 0.55, 0.2), "mag": true},
	"ice": {"n": "アイシクル", "clip": "cast", "dur": 0.85, "hits": [0.42], "dmg": 74, "kind": "orb", "col": Color(0.55, 0.85, 1.0), "mag": true},
	"thunder": {"n": "ライトニング", "clip": "cast", "dur": 1.0, "hits": [0.5], "dmg": 110, "kind": "bolt", "col": Color(0.8, 0.6, 1.0), "mag": true},
}
const STYLES := {
	"fist": {"combo": FIST, "act": null},
	"sword": {"combo": [
		{"n": "", "clip": "sw_a", "dur": 0.4, "hits": [0.14], "dmg": 22, "kind": "melee", "r": 2.3, "far": SWORD_FAR},
		{"n": "", "clip": "sw_b", "dur": 0.44, "hits": [0.17], "dmg": 24, "kind": "melee", "r": 2.3, "far": SWORD_FAR},
		{"n": "虎牙破斬", "clip": "sw_c", "dur": 0.62, "hits": [0.16, 0.36], "dmg": 30, "kind": "melee", "r": 2.4, "far": SWORD_FAR},
		{"n": "秋沙雨", "clip": "sw_big", "dur": 0.8, "hits": [0.2, 0.3, 0.4, 0.5, 0.6], "dmg": 14, "kind": "melee", "r": 2.6, "far": SWORD_FAR},
		SWORD_FAR,
	], "act": {"n": "バリアブレイク", "clip": "sw_big", "dur": 0.75, "hits": [0.36], "dmg": 60, "kind": "wave", "col": Color(0.6, 0.9, 1.0), "big": true},
		"passive": {"phys": 1.2, "dodge": 0.22}},
	"magic": {"combo": [MAGIC_STEPS.fire, MAGIC_STEPS.ice, MAGIC_STEPS.thunder],
		"act": {"n": "詠唱封じ", "clip": "cast", "dur": 0.8, "hits": [0.36], "dmg": 30, "kind": "orb", "col": Color(0.85, 0.65, 1.0), "mag": true, "big": true},
		"passive": {"mag": 1.25}},
	"shield": {"combo": [
		{"n": "シールドバッシュ", "clip": "shield", "dur": 0.55, "hits": [0.22], "dmg": 26, "kind": "melee", "r": 2.0, "cut": 0.5, "push": 1.2},
		{"n": "", "clip": "hook", "dur": 0.5, "hits": [0.22], "dmg": 24, "kind": "melee", "r": 2.0, "cut": 0.5},
		{"n": "獅子戦吼", "clip": "throw", "dur": 0.7, "hits": [0.34], "dmg": 48, "kind": "ring", "r": 3.0, "cut": 0.5, "push": 3.0, "col": Color(0.75, 0.95, 0.6), "far": SHIELD_FAR},
	], "act": {"n": "盾受け", "clip": "shield_hold", "dur": 0.9, "hits": [0.2], "dmg": 10, "kind": "ring", "r": 3.5, "cut": 0.0, "col": Color(0.75, 0.95, 0.6), "big": true},
		"passive": {"pdef": 0.75, "armor": true}},
	"gun": {"combo": [
		{"n": "連射", "clip": "shoot", "dur": 0.3, "hits": [0.08], "dmg": 13, "kind": "shot", "heal": 4, "col": Color(0.5, 1.0, 0.92)},
		{"n": "", "clip": "shoot", "dur": 0.3, "hits": [0.08], "dmg": 13, "kind": "shot", "heal": 4, "col": Color(0.5, 1.0, 0.92)},
		{"n": "跳弾", "clip": "shoot", "dur": 0.42, "hits": [0.08, 0.2], "dmg": 13, "kind": "shot", "heal": 4, "col": Color(0.5, 1.0, 0.92)},
		{"n": "狙撃", "clip": "shoot", "dur": 0.6, "hits": [0.3], "dmg": 46, "kind": "shot", "heal": 8, "col": Color(0.7, 1.0, 0.95), "big": true},
	], "act": {"n": "再生封じ", "clip": "shoot", "dur": 0.6, "hits": [0.2], "dmg": 20, "kind": "shot", "col": Color(0.55, 1.0, 0.6), "big": true},
		"passive": {"mdef": 0.75}},
	# ふたり憑依：コンボは専用、△は両方の効果
	"sword+magic": {"combo": [
		{"n": "魔神剣", "clip": "sw_a", "dur": 0.42, "hits": [0.16], "dmg": 40, "kind": "wave", "col": Color(1.0, 0.45, 0.5)},
		{"n": "ファイアボール", "clip": "cast", "dur": 0.55, "hits": [0.26], "dmg": 64, "kind": "orb", "col": Color(1.0, 0.55, 0.2), "mag": true},
		{"n": "魔神剣", "clip": "sw_b", "dur": 0.42, "hits": [0.16], "dmg": 40, "kind": "wave", "col": Color(1.0, 0.45, 0.5)},
		{"n": "ライトニング", "clip": "cast", "dur": 0.6, "hits": [0.3], "dmg": 90, "kind": "bolt", "col": Color(0.8, 0.6, 1.0), "mag": true},
		{"n": "魔王炎撃波", "mo": "maou", "clip": "sw_big", "dur": 0.95, "hits": [0.36, 0.54], "dmg": 85, "kind": "duo", "r": 3.0, "col": Color(1.0, 0.5, 0.15), "big": true, "mag": true, "duo": true},
	], "act": {"n": "封魔断空", "clip": "sw_big", "dur": 0.8, "hits": [0.36], "dmg": 70, "kind": "wave", "col": Color(0.85, 0.6, 1.0), "big": true}},
	"sword+shield": {"combo": [
		{"n": "シールドバッシュ", "clip": "shield", "dur": 0.5, "hits": [0.2], "dmg": 30, "kind": "melee", "r": 2.2, "cut": 0.5, "far": SWORD_FAR},
		{"n": "虎牙破斬", "clip": "sw_c", "dur": 0.6, "hits": [0.16, 0.36], "dmg": 34, "kind": "melee", "r": 2.4, "cut": 0.6, "far": SWORD_FAR},
		{"n": "獅子戦吼", "clip": "throw", "dur": 0.62, "hits": [0.3], "dmg": 56, "kind": "ring", "r": 3.0, "cut": 0.5, "push": 3.0, "col": Color(0.75, 0.95, 0.6), "far": SHIELD_FAR},
		{"n": "獅吼滅龍閃", "mo": "shiku", "clip": "sw_big", "dur": 1.0, "hits": [0.24, 0.48, 0.64], "dmg": 58, "kind": "duo", "r": 3.0, "cut": 0.4, "push": 1.0, "col": Color(1.0, 0.84, 0.42), "big": true, "duo": true},
	], "act": {"n": "破城衝", "clip": "sw_big", "dur": 0.8, "hits": [0.36], "dmg": 70, "kind": "wave", "col": Color(0.95, 0.75, 0.5), "big": true}},
	"sword+gun": {"combo": [
		{"n": "散沙雨", "clip": "sw_a", "dur": 0.36, "hits": [0.12, 0.2], "dmg": 14, "kind": "melee", "r": 2.3, "far": {"n": "", "clip": "shoot", "dur": 0.28, "hits": [0.08], "dmg": 14, "kind": "shot", "heal": 3, "col": Color(0.5, 1.0, 0.92)}},
		{"n": "連射", "clip": "shoot", "dur": 0.28, "hits": [0.06, 0.16], "dmg": 13, "kind": "shot", "heal": 3, "col": Color(0.5, 1.0, 0.92)},
		{"n": "閃空裂破", "clip": "sw_c", "dur": 0.7, "hits": [0.2, 0.34, 0.48], "dmg": 22, "kind": "melee", "r": 2.6, "far": SWORD_FAR},
		{"n": "跳弾", "clip": "shoot", "dur": 0.36, "hits": [0.06, 0.14, 0.22], "dmg": 13, "kind": "shot", "heal": 3, "col": Color(0.5, 1.0, 0.92)},
		{"n": "翔破裂光閃", "mo": "shouha", "clip": "sw_c", "dur": 1.0, "hits": [0.16, 0.27, 0.38, 0.49, 0.68], "dmg": 32, "kind": "duo", "r": 2.8, "heal": 4, "col": Color(0.72, 1.0, 0.94), "big": true, "duo": true},
	], "act": {"n": "裂空連撃", "clip": "sw_big", "dur": 0.8, "hits": [0.3, 0.45], "dmg": 40, "kind": "wave", "col": Color(0.5, 1.0, 0.75), "big": true}},
	"magic+shield": {"combo": [
		{"n": "守護方陣", "clip": "shield_hold", "dur": 0.7, "hits": [0.3], "dmg": 40, "kind": "ring", "r": 3.0, "cut": 0.3, "col": Color(0.75, 0.95, 0.6), "heal": 10, "far": SHIELD_FAR},
		{"n": "ファイアボール", "clip": "cast", "dur": 0.75, "hits": [0.38], "dmg": 70, "kind": "orb", "col": Color(1.0, 0.55, 0.2), "mag": true, "cut": 0.5},
		{"n": "インディグネイト", "clip": "cast", "dur": 1.0, "hits": [0.5], "dmg": 130, "kind": "bolt", "col": Color(0.8, 0.6, 1.0), "mag": true, "cut": 0.5},
		{"n": "守護氷槍陣", "mo": "shugo", "clip": "shield_hold", "dur": 1.0, "hits": [0.26, 0.54], "dmg": 85, "kind": "duo", "r": 3.4, "heal": 12, "mag": true, "cut": 0.3, "col": Color(0.62, 0.90, 1.0), "big": true, "duo": true},
	], "act": {"n": "封陣結界", "clip": "shield_hold", "dur": 0.9, "hits": [0.3], "dmg": 40, "kind": "bolt", "col": Color(0.85, 0.65, 1.0), "big": true}},
	"magic+gun": {"combo": [
		{"n": "連射", "clip": "shoot", "dur": 0.28, "hits": [0.06, 0.16], "dmg": 13, "kind": "shot", "heal": 3, "col": Color(0.5, 1.0, 0.92)},
		{"n": "アイシクル", "clip": "cast", "dur": 0.7, "hits": [0.36], "dmg": 74, "kind": "orb", "col": Color(0.55, 0.85, 1.0), "mag": true},
		{"n": "跳弾", "clip": "shoot", "dur": 0.36, "hits": [0.06, 0.14, 0.22], "dmg": 13, "kind": "shot", "heal": 3, "col": Color(0.5, 1.0, 0.92)},
		{"n": "ジャッジメント", "mo": "judge", "clip": "shoot", "dur": 1.1, "hits": [0.36, 0.50, 0.64, 0.84], "dmg": 45, "kind": "duo", "r": 3.4, "heal": 3, "mag": true, "col": Color(1.0, 0.84, 0.42), "big": true, "duo": true},
	], "act": {"n": "封魔弾", "clip": "shoot", "dur": 0.6, "hits": [0.2], "dmg": 40, "kind": "shot", "col": Color(0.85, 0.65, 1.0), "big": true}},
	"shield+gun": {"combo": [
		{"n": "シールドバッシュ", "clip": "shield", "dur": 0.5, "hits": [0.2], "dmg": 26, "kind": "melee", "r": 2.0, "cut": 0.4, "far": SHIELD_FAR},
		{"n": "連射", "clip": "shoot", "dur": 0.3, "hits": [0.06, 0.16], "dmg": 14, "kind": "shot", "heal": 5, "col": Color(0.5, 1.0, 0.92), "cut": 0.5},
		{"n": "獅子戦吼", "clip": "throw", "dur": 0.62, "hits": [0.3], "dmg": 50, "kind": "ring", "r": 3.0, "cut": 0.4, "push": 3.0, "col": Color(0.75, 0.95, 0.6), "far": SHIELD_FAR},
		{"n": "獅子咆弾", "mo": "shiho", "clip": "shoot", "dur": 0.95, "hits": [0.36, 0.52], "dmg": 72, "kind": "duo", "r": 3.0, "heal": 8, "cut": 0.4, "push": 2.0, "col": Color(1.0, 0.84, 0.42), "big": true, "duo": true},
	], "act": {"n": "制圧射撃", "clip": "shoot", "dur": 0.7, "hits": [0.15, 0.3, 0.45], "dmg": 18, "kind": "shot", "col": Color(0.55, 1.0, 0.6), "big": true}},
}
# 憑依の名前を正規化（"magic"+"sword" -> "sword+magic"）
static func key(a: String, b := "") -> String:
	if b == "" or a == b:
		return a
	var l := [a, b]
	l.sort_custom(func(x, y): return ORDER.find(x) < ORDER.find(y))
	return "%s+%s" % l

static func parts(k: String) -> Array:
	return k.split("+") if k != "fist" else []

# この段で力を貸しているスタイル。△と合体技は全員、ふつうの段は使っている武器の持ち主だけ
static func users(k: String, s: Dictionary, act: bool) -> Array:
	var ps := parts(k)
	if ps.size() < 2 or act or s.get("duo", false): return ps
	var u := "magic" if s.get("mag", false) else "gun" if s.kind == "shot" else "sword" if String(s.clip).begins_with("sw_") else "shield"
	return [u] if u in ps else ps
# 仲間それぞれの、力を貸す時の動き
const MATE_CLIP := {"sword": "sw_big", "magic": "cast", "shield": "shield", "gun": "shoot"}

static func label(k: String) -> String:
	if k == "fist": return "素手"
	return "".join(parts(k).map(func(s): return JP[s]))

# このスタイルの△が止めるもの
static func stops(k: String) -> Array:
	return parts(k).map(func(s): return STOPS[s])

# △の光の色。1人なら看破の色、2人なら混ぜた色
static func act_col(k: String) -> Color:
	var st := stops(k)
	if st.is_empty(): return Color(1.0, 0.85, 0.4)
	var c: Color = STOP_COL[st[0]]
	return c.lerp(STOP_COL[st[1]], 0.5) if st.size() > 1 else c

static func passive(k: String) -> Dictionary:
	var p := {"phys": 1.0, "mag": 1.0, "pdef": 1.0, "mdef": 1.0, "dodge": 0.12, "armor": false}
	for s in parts(k):
		var q: Dictionary = STYLES[s].get("passive", {})
		for n in q:
			if n == "armor": p[n] = true
			elif n == "dodge": p[n] = maxf(p[n], q[n])
			else: p[n] *= q[n]
	return p

static func mate_of(style: String) -> String:
	for m in MATE:
		if MATE[m].style == style: return m
	return ""
