# 層の理（data/floor_laws.gd）を戦闘に効かせる仕掛け。battle.gd が各所で呼ぶ。
# 理が無いとき（Game.floor_law が空）は、どの関数も何もしない値を返す。
extends RefCounted

const BEAT := 0.6          # 拍の間隔（秒）
const BEAT_WIN := 0.09     # 拍に合ったとみなす幅（±秒）
const MOON_PHASE := 9.0    # 満月・新月それぞれの長さ

var battle: Node
var active := false
var id := ""
var rule := ""
var lv := 1
var p: Dictionary = {}
var col := Color.WHITE
var label := ""

var beat_paid := -1                  # 合唱：この拍ぶんの回復をもう出したか
var doze_beat: Dictionary = {}       # 子守唄：敵ごとに最後に眠らせた拍
var moon_full := true
var moon_t := 0.0
var cheer := 0.0
var recent: Array = []               # 観客：最近出た術技
var ovation_t := 0.0
var chant: Dictionary = {}           # 連詠：fighter -> [重ね数, 残り時間]
var echoes: Array = []               # 余韻：[残り時間, att, tgt, spec, power]
var heat := 0.0
var od_t := 0.0
var hero_left := 0
var just_ready: Dictionary = {}      # 正義：fighter -> true
var whirl_cnt := 0
var last_magic: Dictionary = {}      # 魔力循環：敵 -> 最後に術で当てたか
var pulse := 0.0                     # 表示用（何かが起きた瞬間に光る）
var fired := 0                       # 理が働いた回数（バランス確認用）


func setup(b: Node) -> void:
	battle = b
	var fl: Dictionary = Game.floor_law
	if fl.is_empty():
		return
	var v: Dictionary = law_variant(int(fl.get("floor", Game.floor_num)), str(fl.get("id", "")))
	if v.is_empty():
		return
	active = true
	id = v["id"]
	rule = v["rule"]
	lv = clampi(int(fl.get("lv", 1)), 1, 3)
	p = v["lv"][lv - 1]
	col = DB.FloorLaws.DATA[int(fl.get("floor", Game.floor_num))]["color"]
	label = v["name"]
	hero_left = int(p.get("hero_uses", 0))
	moon_t = MOON_PHASE


static func law_variant(floor_n: int, vid: String) -> Dictionary:
	var fd: Dictionary = DB.FloorLaws.DATA.get(floor_n, {})
	for v in fd.get("variants", []):
		if v["id"] == vid:
			return v
	return {}


func f(key: String, default: float = 0.0) -> float:
	return float(p.get(key, default))


# ------------------------------------------------------------ 拍
func beat_idx() -> int:
	return int(round(battle.time / BEAT))


func on_beat() -> bool:
	var ph: float = fposmod(battle.time, BEAT)
	return ph < BEAT_WIN or ph > BEAT - BEAT_WIN


# 0〜1：拍の頭で1になる（HUDの脈動に使う）
func beat_phase() -> float:
	return fposmod(battle.time, BEAT) / BEAT


# ------------------------------------------------------------ 毎フレーム
func tick(dt: float) -> void:
	if not active or dt <= 0.0:
		return
	pulse = maxf(0.0, pulse - dt * 2.0)
	match rule:
		"moon":
			moon_t -= dt
			if moon_t <= 0.0:
				moon_t = MOON_PHASE
				moon_full = not moon_full
				_moon_turn()
		"cheer":
			if ovation_t > 0.0:
				ovation_t = maxf(0.0, ovation_t - dt)
			else:
				cheer = maxf(0.0, cheer - dt * 1.5)
		"chant":
			for k in chant.keys():
				chant[k][1] -= dt
				if chant[k][1] <= 0.0:
					chant.erase(k)
		"heat":
			if od_t > 0.0:
				od_t -= dt
				if od_t <= 0.0:
					od_t = 0.0
					heat = 0.0
					_cool_down()
			else:
				heat = maxf(0.0, heat - dt * 2.0)
	for i in range(echoes.size() - 1, -1, -1):
		var e: Array = echoes[i]
		e[0] -= dt
		if e[0] <= 0.0:
			echoes.remove_at(i)
			if is_instance_valid(e[1]) and is_instance_valid(e[2]) and e[2].alive() and not battle.ended:
				battle.spawn_fx("ring", e[2].center(), col, 0.8)
				battle.apply_hit(e[1], e[2], e[3], e[4], true)


func _moon_turn() -> void:
	pulse = 1.0
	fired += 1
	var txt := "満月" if moon_full else "新月"
	battle.popup_text(Vector2(640, 200), "― %s ―" % txt, col if moon_full else Color(0.6, 0.6, 0.9), 34)
	Sfx.play("link", 1.2 if moon_full else 0.8, -8)
	if id == "moonlight":
		for m in battle.party:
			if not m.alive():
				continue
			if moon_full:
				m.heal(m.max_hp * f("full_heal"))
				battle.spawn_fx("heal", m.center(), Color(0.85, 0.9, 1.0))
			else:
				battle.spawn_fx("buff", m.center(), Color(0.6, 0.7, 1.0))
		if not moon_full and battle.link_unlocked():
			battle.add_link(f("new_link"))


func _cool_down() -> void:
	battle.popup_text(Vector2(640, 220), "冷却", Color(0.6, 0.85, 1.0), 28)
	if id == "coolant":
		for m in battle.party:
			if m.alive():
				m.heal(m.max_hp * f("cool_heal"))
				battle.spawn_fx("heal", m.center(), Color(0.6, 0.85, 1.0))
		Sfx.play("heal")


# ------------------------------------------------------------ 与ダメージ
# 味方の攻撃にかかる倍率と、会心を確定させるか。[倍率, 会心確定, 会心率の上乗せ]
func hit_mods(att: Node, tgt: Node, magic: bool, dir: int) -> Array:
	var m := 1.0
	var force := false
	var crit_add := 0.0
	if not active:
		return [m, force, crit_add]
	match id:
		"gale":
			if att.h > 20.0:
				m *= f("air")
		"tailwind":
			if tgt.h > 20.0:
				m *= f("air_tgt")
		"rhythm":
			if on_beat():
				m *= f("on_beat")
		"fullmoon":
			m *= f("full") if moon_full else f("new")
		"newmoon":
			if not moon_full:
				m *= f("new_dmg", 1.0)
				crit_add += f("new_crit")
				if tgt.facing == dir:
					force = true
		"ovation":
			if ovation_t > 0.0:
				m *= f("ovation")
		"justice":
			if just_ready.get(att, false):
				just_ready.erase(att)
				m *= f("just_mult")
				battle.popup_text(tgt.head() + Vector2(0, -36), "正義の一撃！", col, 24, true)
				battle.shake(0.5)
		"promise":
			if battle.ovl_t > 0.0:
				m *= f("ovl_dmg")
	if rule == "heat" and od_t > 0.0:
		m *= f("od_dmg", 1.0)
	return [m, force, crit_add]


# 敵から受けるダメージの倍率
func taken_mult() -> float:
	if active and id == "runaway" and od_t > 0.0:
		return f("od_taken", 1.0)
	return 1.0


func launch_mult() -> float:
	return f("launch", 1.0) if active and id == "tailwind" else 1.0


func grav_mult(fi: Node) -> float:
	if active and id == "gale" and fi.team == 0:
		return f("grav", 1.0)
	return 1.0


# ------------------------------------------------------------ 当たった後
func after_hit(att: Node, tgt: Node, spec: Dictionary, power: float, magic: bool) -> void:
	if not active or spec.get("law", false):
		return
	last_magic[tgt] = magic
	match rule:
		"beat":
			if on_beat():
				_beat_hit(att, tgt)
		"cheer":
			_add_cheer(0.5)
		"heat":
			if od_t <= 0.0:
				heat += (2.2 if spec.has("arte_id") else 1.4) * f("heat_mult", 1.0)
				if heat >= 100.0:
					heat = 100.0
					od_t = f("od_time", 6.0)
					pulse = 1.0
					fired += 1
					battle.popup_text(Vector2(640, 200), "OVERDRIVE!", Color(1.0, 0.55, 0.25), 40, true)
					battle.flash(Color(1.0, 0.5, 0.2, 0.35))
					Sfx.play("link", 1.4, -4)
	match id:
		"echo":
			if magic and tgt.alive():
				var s2: Dictionary = spec.duplicate()
				s2["law"] = true
				s2["launch"] = 0.0
				echoes.append([0.45, att, tgt, s2, power * f("echo")])
		"whirl":
			if battle.combo_hits <= 1:
				whirl_cnt = 0
			whirl_cnt += 1
			if whirl_cnt >= int(f("every", 8)):
				whirl_cnt = 0
				_whirl(att, tgt)


func _beat_hit(att: Node, tgt: Node) -> void:
	var bi := beat_idx()
	pulse = 1.0
	fired += 1
	battle.popup_text(tgt.head() + Vector2(randf_range(-20, 20), -30), "♪", col, 30, true)
	match id:
		"chorus":
			if beat_paid != bi:
				beat_paid = bi
				if battle.link_unlocked():
					battle.add_link(f("beat_link"))
				for m in battle.party:
					if m.alive():
						m.heal(m.max_hp * f("beat_heal"))
		"lullaby":
			if doze_beat.get(tgt, -99) < bi - 3 and tgt.alive():
				doze_beat[tgt] = bi
				var t: float = f("beat_doze") * (0.4 if tgt.data.get("boss", false) else 1.0)
				tgt.ai_t = maxf(tgt.ai_t, t)
				if tgt.state in ["idle", "move"]:
					tgt.vx = 0.0
				battle.popup_text(tgt.head() + Vector2(24, -50), "Zz", Color(0.8, 0.85, 1.0), 22)


func _whirl(att: Node, tgt: Node) -> void:
	pulse = 1.0
	fired += 1
	var c: Vector2 = tgt.center()
	battle.spawn_fx("ring", c, col, 1.6)
	battle.spawn_hit(c, col, att.facing, "magic", true, false)
	battle.popup_text(c + Vector2(0, -80), "旋風！", col, 26, true)
	Sfx.play("magic", 1.3, -4)
	var spec := {"launch": 560.0, "knock": 30.0, "law": true, "color": col, "stun": 1.4, "magic": true}
	for e in battle.enemies.duplicate():
		if e.alive() and absf(e.x - tgt.x) < 170.0:
			battle.apply_hit(att, e, spec, f("power", 1.0), true, att.facing)


# ------------------------------------------------------------ 術技
func on_arte(fi: Node, aid: String) -> void:
	if not active or fi.team != 0:
		return
	if rule == "cheer" and ovation_t <= 0.0:
		_add_cheer(4.0 if aid in recent else 17.0)
		if aid in recent and fi == battle.player and randf() < 0.3:
			battle.popup_text(fi.head() + Vector2(0, -40), "観客「またそれ？」", Color(0.8, 0.75, 0.6), 16)
		recent.append(aid)
		if recent.size() > 2:
			recent.pop_front()


# 見せ場：見切り・ジャスト・仲間スキル・ため撃ち。観客が沸く
func on_big_play(kind: String, n: int = 1) -> void:
	if not active or rule != "cheer" or ovation_t > 0.0:
		return
	var v: float = {"counter": 30.0, "just": 14.0, "skill": 10.0, "chain": 6.0 * n}.get(kind, 0.0)
	if v > 0.0:
		_add_cheer(v)


# 律動：拍ぴったりで放ったため撃ちは1段多くなる
func charge_bonus(fi: Node, n: int) -> int:
	if not active or rule != "beat" or not on_beat():
		return n
	battle.popup_text(fi.head() + Vector2(0, -70), "♪ ため+1", col, 22, true)
	pulse = 1.0
	return n + 1


func _add_cheer(v: float) -> void:
	if ovation_t > 0.0:
		return
	cheer = minf(100.0, cheer + v)
	if cheer >= 100.0:
		cheer = 0.0
		pulse = 1.0
		fired += 1
		Sfx.play("link", 1.5, -4)
		battle.popup_text(Vector2(640, 190), "大歓声！", col, 40, true)
		match id:
			"ovation":
				ovation_t = 10.0
				cheer = 100.0
			"tip":
				var g := int(f("tip_gald"))
				Game.gald += g
				var msg := "%dガルド" % g
				if randf() < f("tip_item"):
					var it: String = ["apple_gel", "orange_gel", "lemon_gel", "mixed_gel"][randi() % 4]
					Game.add_item(it, 1)
					msg += "と" + DB.Items.DATA[it]["name"]
				battle.popup_text(Vector2(640, 240), "観客から %s が投げ込まれた！" % msg, Color(1.0, 0.9, 0.5), 22)
			"encore":
				for m in battle.party:
					if m.alive():
						m.heal(m.max_hp * 0.12)
						battle.spawn_fx("heal", m.center(), col)
				if battle.link_unlocked():
					battle.add_link(f("cheer_link"))


# 詠唱時間の倍率（唱え始めに呼ぶ）。唱えるたびに次が速くなる
func cast_mult(fi: Node) -> float:
	if not active or id != "chant":
		return 1.0
	var st: Array = chant.get(fi, [0, 0.0])
	var m: float = maxf(0.2, 1.0 - f("chant") * st[0])
	chant[fi] = [mini(3, st[0] + 1), 8.0]
	if st[0] > 0:
		battle.popup_text(fi.head() + Vector2(0, -30), "連詠×%d" % st[0], col, 16)
	return m


# ガードためが速くなる倍率（魔力循環・オーバードライブ中）
func charge_mult(fi: Node) -> float:
	if not active or fi.team != 0:
		return 1.0
	if rule == "heat" and od_t > 0.0:
		return 3.0
	if id == "flow":
		return f("charge", 1.0)
	return 1.0


func on_kill(tgt: Node, killer: Node) -> void:
	if not active or killer == null:
		return
	if id == "flow" and last_magic.get(tgt, false) and is_instance_valid(killer):
		if battle.link_unlocked():
			battle.add_link(f("kill_link"))
			battle.popup_text(killer.head() + Vector2(0, -30), "絆+", Color(1.0, 0.8, 0.9), 18)


# ------------------------------------------------------------ 守り
# 倒れるほどの攻撃を受けたとき。踏みとどまらせたら true
func try_hero(tgt: Node, dmg: float) -> bool:
	if not active or id != "hero" or tgt.team != 0 or hero_left <= 0 or tgt.hp - dmg >= 1.0:
		return false
	hero_left -= 1
	tgt.hp = 1.0
	tgt.invul = f("hero_inv", 2.0)
	pulse = 1.0
	fired += 1
	battle.popup_text(tgt.head() + Vector2(0, -30), "ヒーローは負けない！", col, 26, true)
	battle.flash(Color(1.0, 0.5, 0.5, 0.3))
	Sfx.play("heal", 1.3)
	return true


func just_guard_ok() -> bool:
	return active and id == "justice"


func on_just_guard(tgt: Node) -> void:
	if not active or id != "justice":
		return
	just_ready[tgt] = true
	pulse = 1.0
	fired += 1


func ovl_gain() -> float:
	return f("ovl_gain", 1.0) if active and id == "promise" else 1.0


# ------------------------------------------------------------ HUD
# 左上の小さな札：理の名前・段階と、理ごとのゲージ
func draw_hud(ci: CanvasItem, pos: Vector2, t: float) -> void:
	if not active:
		return
	var w := 236.0
	var hgt := 46.0
	var r := Rect2(pos, Vector2(w, hgt))
	ci.draw_rect(r, Color(0.04, 0.05, 0.12, 0.78))
	ci.draw_rect(r, col.darkened(0.2) + Color(pulse, pulse, pulse, 0) * 0.5, false, 2.0)
	var name := "%s Lv%d" % [label, lv]
	ci.draw_string_outline(UI.FONT_BOLD, pos + Vector2(10, 19), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 3, Color(0, 0, 0, 0.6))
	ci.draw_string(UI.FONT_BOLD, pos + Vector2(10, 19), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col)
	var gr := Rect2(pos + Vector2(10, 28), Vector2(w - 20, 9))
	match rule:
		"beat":
			# 拍の脈：拍の頭で大きく光る丸が4つ並ぶ
			var bi := beat_idx()
			for i in range(4):
				var cx: float = gr.position.x + 18 + i * 52
				var on: bool = posmod(bi, 4) == i
				var k: float = 1.0 - beat_phase() if on else 0.0
				ci.draw_circle(Vector2(cx, gr.position.y + 4), 4.0 + 5.0 * k, col if on else col.darkened(0.6))
			ci.draw_string(UI.FONT, pos + Vector2(w - 70, 19), "♪拍で当てる", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.7))
		"moon":
			var k2: float = moon_t / MOON_PHASE
			_bar(ci, gr, k2, col if moon_full else Color(0.4, 0.4, 0.75))
			ci.draw_string(UI.FONT_BOLD, pos + Vector2(w - 60, 19), "満月" if moon_full else "新月", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
			var mc := pos + Vector2(w - 78, 13)
			ci.draw_circle(mc, 7.0, Color(1, 1, 0.85) if moon_full else Color(0.25, 0.25, 0.4))
			if not moon_full:
				ci.draw_arc(mc, 7.0, 0, TAU, 20, Color(0.7, 0.7, 1.0), 1.0)
		"cheer":
			var k3: float = (ovation_t / 10.0) if ovation_t > 0.0 else cheer / 100.0
			_bar(ci, gr, k3, Color(1.0, 0.9, 0.4) if ovation_t > 0.0 else col)
			ci.draw_string(UI.FONT, pos + Vector2(w - 60, 19), "喝采中" if ovation_t > 0.0 else "歓声", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.8))
		"heat":
			var k4: float = (od_t / f("od_time", 6.0)) if od_t > 0.0 else heat / 100.0
			var hc := Color(1.0, 0.35, 0.15).lerp(Color(1, 1, 0.6), 0.5 + sin(t * 18.0) * 0.5) if od_t > 0.0 else col
			_bar(ci, gr, k4, hc)
			ci.draw_string(UI.FONT, pos + Vector2(w - 60, 19), "OD!" if od_t > 0.0 else "熱", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.8))
		_:
			var info := ""
			match id:
				"hero":
					info = "踏みとどまり 残り%d" % hero_left
				"justice":
					info = "次の一撃が強い！" if just_ready.has(battle.player) else "ジャストで次の一撃を強く"
				"chant":
					var st: Array = chant.get(battle.player, [0, 0.0])
					info = "連詠 ×%d" % st[0]
				"whirl":
					info = "竜巻まで %d HIT" % maxi(0, int(f("every", 8)) - whirl_cnt)
				_:
					info = DB.FloorLaws.DATA[Game.floor_law.get("floor", Game.floor_num)]["lore"]
			ci.draw_string(UI.FONT, pos + Vector2(10, 39), info, HORIZONTAL_ALIGNMENT_LEFT, w - 20, 12, Color(0.9, 0.9, 0.95, 0.85))


func _bar(ci: CanvasItem, r: Rect2, k: float, c: Color) -> void:
	ci.draw_rect(r, Color(0, 0, 0, 0.6))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0.0, 1.0), r.size.y)), c)
