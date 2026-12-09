# 焚火（キャンプ）。休む／料理する／語らう から一つを選ぶ。
extends Control

var t := 0.0
var menu_panel: PanelContainer
var menu: VBoxContainer
var sparks: Array = []
var locked := false
var in_cook := false
var kitchen := false   # 町の宿の厨房（料理だけ）


func setup(p: Dictionary) -> void:
	kitchen = p.get("mode", "") == "kitchen"


func _unhandled_input(event: InputEvent) -> void:
	if in_cook and not locked and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Sfx.play("cancel")
		if kitchen:
			_leave_kitchen()
		else:
			_build_menu()


func _ready() -> void:
	UI.full(self)
	var head = UI.title_band("宿の厨房" if kitchen else "焚火", 36, "かまどを借りて、腕をふるう。" if kitchen else "揺れる炎を囲んで、ひと休み。")
	head.position = Vector2(0, 18)
	head.custom_minimum_size = Vector2(620, 62)
	add_child(head)
	# 右側の選択肢は窓に入れる
	var mp := UI.panel()
	mp.position = Vector2(770, 120)
	mp.custom_minimum_size = Vector2(490, 0)
	add_child(mp)
	menu_panel = mp
	menu = VBoxContainer.new()
	menu.add_theme_constant_override("separation", 8)
	mp.add_child(menu)
	# 層ごとの「キャンプ記録」（ストーリー）を最初に再生。
	# 中盤のストーリーマスより後の出来事なので、そこを通るまでは流さない（加入前の仲間が出てしまうため）
	if kitchen:
		_cook_menu()
		return
	var fs: Dictionary = DB.Story.FLOORS.get(Game.floor_num, {})
	var mid_done: bool = not fs.has("mid") or Game.flags.get("story_" + fs["mid"], false)
	if fs.has("camp") and mid_done and not Game.flags.get("story_" + fs["camp"], false):
		locked = true
		Main.inst.play_story(fs["camp"], func() -> void:
			locked = false
			_build_menu())
	else:
		_build_menu()


func _build_menu() -> void:
	if Game.should_tutorial("camp"):
		await Main.inst.show_tutorial("camp")
	_clear_menu()
	in_cook = false
	menu.add_child(UI.heading("どうする？", 24))
	menu.add_child(UI.label("炎を囲んで語らうと、みんなのHPが全回復", 14, UI.C_DIM))
	var tid := _pick_talk()
	var talk: Button
	if tid == "":
		talk = _opt("fire", "語らう", "HPが全回復　・　他愛ない話をする", _talk)
	else:
		var who := _talk_members(tid)
		talk = _opt("fire", "語らう", "HPが全回復　・　話したそうにしている", _talk, who)
	menu.add_child(talk)
	_party_strip()
	UI.focus_first(menu)


func _clear_menu() -> void:
	for c in menu.get_children():
		menu.remove_child(c)
		c.queue_free()


# 選択肢の1行：アイコン、題、小さな説明。faces があれば右に顔を並べる
func _opt(icon: String, title: String, sub: String, cb: Callable, faces: Array = []) -> Button:
	var b := UI.button("", cb, 20)
	b.custom_minimum_size = Vector2(470, 62)
	var ic := UI.icon(icon, 34)
	ic.position = Vector2(14, 14)
	b.add_child(ic)
	var tl := UI.label(title, 21, UI.C_TEXT, true)
	tl.position = Vector2(60, 5)
	b.add_child(tl)
	var sl := UI.label(sub, 14, UI.C_DIM)
	sl.position = Vector2(60, 34)
	sl.custom_minimum_size = Vector2(400 - faces.size() * 36, 0)
	sl.clip_text = true
	sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_child(sl)
	for i in range(faces.size()):
		var f := Portrait.new()
		f.face = true
		f.setup(faces[i], "smile")
		f.size = Vector2(32, 32)
		f.position = Vector2(470 - 12 - (faces.size() - i) * 36, 7)
		b.add_child(f)
	for c in b.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _talk_members(id: String) -> Array:
	var who: Array = []
	for line in DB.Skits.CAMP[id]["lines"]:
		if DB.Characters.DATA.has(line[0]) and not line[0] in who:
			who.append(line[0])
	return who.slice(0, 4)


# 選択肢の下に、みんなのHP
func _party_strip() -> void:
	if has_node("Strip"):
		get_node("Strip").queue_free()
	var p := UI.panel()
	p.name = "Strip"
	p.position = Vector2(770, 572)
	p.custom_minimum_size = Vector2(490, 0)
	add_child(p)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 6)
	p.add_child(g)
	for m in Game.present_party():
		var cid: String = m["id"]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		var f := Portrait.new()
		f.face = true
		f.setup(cid, "normal")
		f.custom_minimum_size = Vector2(30, 30)
		h.add_child(f)
		var bars := Control.new()
		bars.custom_minimum_size = Vector2(170, 30)
		for k in range(1):
			var ratio: float = float(m["hp"]) / maxf(1.0, Game.max_hp(cid))
			var bg := ColorRect.new()
			bg.color = Color(0, 0, 0, 0.6)
			bg.position = Vector2(0, 12 + k * 11)
			bg.size = Vector2(170, 6)
			bars.add_child(bg)
			var fg := ColorRect.new()
			fg.color = Color(0.45, 0.85, 0.45) if k == 0 else Color(0.45, 0.7, 1.0)
			fg.position = bg.position
			fg.size = Vector2(170 * clampf(ratio, 0.0, 1.0), 6)
			bars.add_child(fg)
		h.add_child(bars)
		g.add_child(h)


func _process(delta: float) -> void:
	t += delta
	if randf() < delta * 30.0:
		sparks.append([Vector2(440 + randf_range(-30, 30), 470), Vector2(randf_range(-20, 20), randf_range(-90, -40)), 0.0, randf_range(0.8, 1.6)])
	for s in sparks:
		s[0] += s[1] * delta
		s[2] += delta
	sparks = sparks.filter(func(s) -> bool: return s[2] < s[3])
	queue_redraw()


@onready var campsite: Texture2D = UI.art("camp.png")
var inn_bg: Texture2D = null
@onready var fire: Texture2D = UI.art("campfire.png")


func _draw() -> void:
	if kitchen:
		_draw_kitchen()
		return
	if campsite:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		draw_texture_rect(campsite, Rect2(0, 0, 1280, 720), false)
		# 右の選択肢の下は、絵を切らずに少しずつ暗くする
		for i in range(40):
			var x := 640.0 + i * 16.0
			draw_rect(Rect2(x, 0, 16, 720), Color(0.02, 0.02, 0.06, 0.62 * smoothstep(0.0, 1.0, i / 28.0)))
	if not campsite:
		_draw_original_fire()
	else:
		# 焚火のあかり（ゆらめく）と、ドット絵の炎
		var glow := 0.85 + sin(t * 9.0) * 0.08 + sin(t * 23.0) * 0.05
		for i in range(7):
			draw_circle(Vector2(428, 448), (330.0 - i * 42.0) * glow, Color(1.0, 0.5, 0.15, 0.045))
		var pf: Texture2D = PixelArt.tex("field/obj_campfire.png")
		if pf:
			PixelArt.draw_strip(self, pf, int(t * 8.0), Vector2(428, 430), Color.WHITE, 6.0)
		else:
			var frame := int(t * 12.0) % PixelArt.strip_frames(fire)
			var cell := float(fire.get_height())
			draw_texture_rect_region(fire, Rect2(355, 339, 140, 140), Rect2(frame * cell, 0, cell, cell))
	_draw_camp_party()


# 厨房：その層の宿の絵を背景に、かまどの火と鍋
func _draw_kitchen() -> void:
	if inn_bg == null:
		for f in ["f%d_tavern.png" % Game.floor_num, "f%d_inn.png" % Game.floor_num]:
			if ResourceLoader.exists("res://assets/field_paint/" + f):
				inn_bg = load("res://assets/field_paint/" + f)
				break
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.06, 0.04, 0.03))
	if inn_bg:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		draw_texture_rect(inn_bg, Rect2(-100, -80, 1080, 720), false, Color(0.8, 0.7, 0.6))
	for i in range(40):
		var x := 640.0 + i * 16.0
		draw_rect(Rect2(x, 0, 16, 720), Color(0.02, 0.02, 0.06, 0.62 * smoothstep(0.0, 1.0, i / 28.0)))
	var glow := 0.85 + sin(t * 9.0) * 0.08
	for i in range(6):
		draw_circle(Vector2(428, 440), (260.0 - i * 38.0) * glow, Color(1.0, 0.55, 0.2, 0.05))
	# 鍋と湯気
	draw_rect(Rect2(368, 420, 120, 24), Color(0.25, 0.2, 0.18))
	draw_circle(Vector2(428, 410), 46, Color(0.18, 0.16, 0.16))
	draw_rect(Rect2(382, 380, 92, 30), Color(0.18, 0.16, 0.16))
	draw_rect(Rect2(376, 376, 104, 8), Color(0.35, 0.3, 0.28))
	for j in range(5):
		var k: float = fmod(t * 0.6 + j * 0.2, 1.0)
		draw_circle(Vector2(400 + j * 14 + sin(t * 2.0 + j) * 8.0, 368 - k * 90.0), 8.0 + k * 10.0, Color(1, 1, 1, 0.18 * (1.0 - k)))
	_draw_camp_party()


func _draw_original_fire() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.02, 0.06))
	for i in range(60):
		var p = Vector2(fmod(i * 211.0, 1280.0), fmod(i * 97.0, 300.0))
		draw_circle(p, 1.2, Color(1, 1, 0.9, 0.3 + 0.3 * sin(t + i)))
	var glow = 0.9 + sin(t * 9.0) * 0.06 + sin(t * 23.0) * 0.04
	for i in range(10):
		draw_circle(Vector2(440, 470), (380 - i * 34) * glow, Color(1.0, 0.45, 0.12, 0.05))
	draw_rect(Rect2(0, 520, 1280, 200), Color(0.08, 0.06, 0.05))
	# 薪
	draw_line(Vector2(390, 505), Vector2(490, 480), Color(0.35, 0.22, 0.12), 14)
	draw_line(Vector2(390, 480), Vector2(490, 505), Color(0.3, 0.2, 0.1), 14)
	# 炎
	for k in range(3):
		var s = 1.0 - k * 0.28
		var col = [Color(1.0, 0.35, 0.1), Color(1.0, 0.65, 0.15), Color(1.0, 0.95, 0.6)][k]
		var pts = PackedVector2Array()
		for i in range(17):
			var a = PI + PI * i / 16.0
			var r = 50.0 * s
			var flick = sin(t * 12.0 + i * 1.7) * 6.0 * s
			var up: float = (1.0 - abs(i - 8) / 8.0) * 90.0 * s * glow
			pts.append(Vector2(440 + cos(a) * r, 490 + sin(a) * (r * 0.5 + up) + flick))
		UI.poly(self, pts, col)
	for s2 in sparks:
		var a2: float = 1.0 - s2[2] / s2[3]
		draw_circle(s2[0], 2.0, Color(1.0, 0.7, 0.3, a2))


func _draw_camp_party() -> void:
	# 焚火を囲む仲間
	var members: Array = Game.present_party().map(func(m) -> String: return m["id"])
	if not Game.flags.get("nine_absent", false):
		members.append("nine")
	var n = members.size()
	var left_n = int(ceil(n / 2.0))
	for i in range(n):
		var p2 = Vector2.ZERO
		if i < left_n:
			p2 = Vector2(170 + 190.0 * i / max(1, left_n - 1) if left_n > 1 else 270, 510 - (i % 2) * 14)
		else:
			var j = i - left_n
			var rn = n - left_n
			p2 = Vector2(530 + 180.0 * j / max(1, rn - 1) if rn > 1 else 600, 510 - (j % 2) * 14)
		var c: Color = DB.ccolor(members[i]).darkened(0.35)
		var lit = Color(1.0, 0.6, 0.3, 0.35)
		var hgt = 60.0 if members[i] != "nine" else 44.0
		var walker := PixelArt.tex("field/chara_%s.png" % members[i])
		if campsite and walker:
			PixelArt.draw_cell(self, walker, 3, 4, 1, 2 if i < left_n else 1, p2, false, Color(0.95, 0.83, 0.70), 3.0)
			# もらった贈り物を、足もとの焚火側に置いておく
			DB.Towns.draw_gifts(self, members[i], p2 + Vector2(0, 6), 1.0 if i < left_n else -1.0, 2.0, Color(0.95, 0.83, 0.70))
		else:
			draw_rect(Rect2(p2 + Vector2(-16, -hgt), Vector2(32, hgt)), c)
			draw_circle(p2 + Vector2(0, -hgt - 14), 15, c.lightened(0.1))
			draw_rect(Rect2(p2 + Vector2(-16, -hgt), Vector2(6, hgt)), lit)
		var nm := DB.cname(members[i])
		draw_string_outline(UI.FONT_BOLD, p2 + Vector2(-50, 30), nm, HORIZONTAL_ALIGNMENT_CENTER, 100, 17, 5, Color(0.05, 0.03, 0.02, 0.9))
		draw_string(UI.FONT_BOLD, p2 + Vector2(-50, 30), nm, HORIZONTAL_ALIGNMENT_CENTER, 100, 17, Color(1, 0.88, 0.72))
	if not Game.flags.get("pots_absent", false):
		var pp = Vector2(440, 330 + sin(t * 2.0) * 6)
		var pt: Texture2D = PixelArt.tex("battle/pots.png")
		if pt:
			PixelArt.draw_strip(self, pt, int(t * 6.0), pp, Color(0.95, 0.85, 0.75), 3.0)
			DB.Towns.draw_gifts(self, "pots", pp + Vector2(0, 150 - sin(t * 2.0) * 6), 1.0, 2.0, Color(0.95, 0.83, 0.70))
		else:
			draw_circle(pp, 12, Color(0.5, 0.7, 0.8))
			draw_rect(Rect2(pp + Vector2(-8, -3), Vector2(16, 6)), Color(0.1, 0.1, 0.15))
			draw_rect(Rect2(pp + Vector2(-6, -1), Vector2(4, 3)), Color(0.3, 1.0, 0.9))
			draw_rect(Rect2(pp + Vector2(2, -1), Vector2(4, 3)), Color(0.3, 1.0, 0.9))


func _heal(ratio: float, tp: bool) -> void:
	for m in Game.party:
		m["hp"] = min(Game.max_hp(m["id"]), m["hp"] + int(Game.max_hp(m["id"]) * ratio))
		if tp:
			m["tp"] = min(Game.max_tp(m["id"]), m["tp"] + int(Game.max_tp(m["id"]) * ratio))


func _rest() -> void:
	if locked:
		return
	locked = true
	Game.full_heal_party()
	Sfx.play("heal")
	Main.inst.toast("ぐっすり眠った。HPが全回復！", "info")
	_finish_with_line()


func _cook_menu() -> void:
	if locked:
		return
	_clear_menu()
	in_cook = true
	if has_node("Strip"):
		get_node("Strip").queue_free()
	menu.add_child(UI.heading("何を作る？", 24))
	menu.add_child(UI.label("効果は6戦（得意な仲間が作ると8戦）続きます", 14, UI.C_DIM))
	var here: Array = Game.present_party().map(func(m) -> String: return m["id"])
	for rid in Game.known_recipes:
		var r: Dictionary = DB.Items.RECIPES[rid]
		var id: String = rid
		var faces: Array = [r["best"]] if r["best"] in here else []
		menu.add_child(_opt("food", r["name"], r["desc"], func() -> void: _cook(id), faces))
	var back := UI.button("戻る", _leave_kitchen if kitchen else _build_menu, 18)
	menu.add_child(back)
	UI.focus_first(menu)


func _cook(rid: String) -> void:
	locked = true
	var r: Dictionary = DB.Items.RECIPES[rid]
	# 料理担当はランダム。得意なキャラが作ると4戦持つ。
	var cooks: Array = Game.present_party().map(func(m) -> String: return m["id"])
	var cook: String = cooks[Game.rng.randi() % cooks.size()]
	var best: bool = r["best"] == cook
	Game.meal = {"id": rid, "left": 8 if best else 6}
	Game.flags["cooked_f%d" % Game.floor_num] = true
	_heal(0.3, true)
	Game.count("cooked_" + cook)
	var lines: Array = DB.Skits.cook_lines(cook, rid, best) + DB.Skits.table_talk(rid)
	Main.inst.play_dialogue({"title": "料理：" + r["name"], "mode": "camp", "bg": "none" if kitchen else "camp", "lines": lines}, func() -> void:
		if cook == "john" and Game.counters.get("cooked_john", 0) >= 2:
			Game.award_title("john_bigbro", "")
		Main.inst.goto("map", {"after": "kitchen" if kitchen else "camp"}))


func _leave_kitchen() -> void:
	if locked:
		return
	locked = true
	Main.inst.goto("map", {})


func _pick_talk() -> String:
	for id in DB.Skits.CAMP_ORDER:
		if Game.seen_skits.has(id):
			continue
		var s: Dictionary = DB.Skits.CAMP[id]
		if s.get("min_floor", 1) > Game.floor_num or s.get("max_floor", 99) < Game.floor_num:
			continue
		var blocked = false
		for f in s.get("not_flags", []):
			if Game.flags.get(f, false):
				blocked = true
		if blocked:
			continue
		var ok = true
		for r in s.get("req", []):
			if not Game.is_joined(r):
				ok = false
		for f in s.get("flags", []):
			if not Game.flags.get(f, false):
				ok = false
		if ok and Game.lines_available(s["lines"]):
			return id
	return ""


func _talk() -> void:
	if locked:
		return
	var id = _pick_talk()
	locked = true
	Game.full_heal_party()
	Sfx.play("heal")
	if id == "":
		# 話題がないときは、他愛ない会話で休む
		_finish_with_line()
		return
	var s: Dictionary = DB.Skits.CAMP[id].duplicate()
	s["mode"] = "camp"
	s["bg"] = "camp"
	Main.inst.play_dialogue(s, func() -> void:
		Game.seen_skits[id] = true
		var speakers: Array = []
		for line in s["lines"]:
			if DB.Characters.DATA.has(line[0]) and not line[0] in speakers:
				speakers.append(line[0])
		for i in range(speakers.size()):
			for j in range(i + 1, speakers.size()):
				Game.add_bond(speakers[i], speakers[j], 2)
		if Game.count("camp_talks") >= 5:
			Game.award_title("campfire5", "")
		Main.inst.goto("map", {"after": "camp"}))


func _finish_with_line() -> void:
	var lines: Array = DB.Skits.rest_lines()
	Main.inst.play_dialogue({"title": "休息", "mode": "camp", "bg": "camp", "lines": lines}, func() -> void:
		Main.inst.goto("map", {"after": "camp"}))
