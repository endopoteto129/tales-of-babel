# タイトル画面
extends Control

var debug_full_gauges := false
var t := 0.0
var menu: VBoxContainer
var stars: Array = []
var help: Control
@onready var backdrop: Texture2D = UI.art("title.png")
@onready var logo: Texture2D = UI.art("logo.png")


func _ready() -> void:
	UI.full(self)
	Game.demo = false
	for i in range(120):
		stars.append(Vector3(randf() * 1280, randf() * 720, randf()))
	var title = UI.outlined(UI.label("テイルズ オブ バベル", 64, Color(1.0, 0.95, 0.85), true), 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 120)
	title.size = Vector2(1280, 90)
	title.visible = logo == null
	add_child(title)
	var sub = UI.outlined(UI.label("TALES  OF  BABEL", 28, Color(1.0, 0.75, 0.4)), 6)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 208)
	sub.size = Vector2(1280, 40)
	sub.visible = logo == null
	add_child(sub)
	var tag = UI.outlined(UI.label("― 絶対なんてない。それでも、君と昇る ―", 20, Color(0.85, 0.85, 0.95)), 4)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.position = Vector2(0, 256)
	tag.size = Vector2(1280, 30)
	add_child(tag)
	menu = VBoxContainer.new()
	menu.position = Vector2(440, 360)
	menu.custom_minimum_size = Vector2(400, 0)
	menu.add_theme_constant_override("separation", 4)
	add_child(menu)
	menu.add_child(UI.menu_item("はじめから", _new_game, 26))
	menu.add_child(UI.menu_item("体験版（バトル）", func() -> void: Main.inst.goto("demo", {"step": 0}), 26))
	var cont = UI.menu_item("つづきから", _continue, 26)
	cont.disabled = not Game.has_save()
	menu.add_child(cont)
	menu.add_child(UI.menu_item("設定", _show_settings, 26))
	menu.add_child(UI.menu_item("操作説明", _show_help, 26))
	if not OS.has_feature("web"):
		menu.add_child(UI.menu_item("終了", func() -> void: get_tree().quit(), 26))
	# 試作版の確認用。メニューの下に小さく置く
	var dbg := HBoxContainer.new()
	dbg.position = Vector2(16, 676)
	dbg.add_theme_constant_override("separation", 8)
	add_child(dbg)
	dbg.add_child(UI.button("デバッグ：層を選んで始める", _show_debug, 14))
	dbg.add_child(UI.button("デバッグ：シナリオ・スキットを見る", _show_scene_list, 14))
	for b in dbg.get_children():
		b.modulate = Color(1, 1, 1, 0.75)
		b.focus_neighbor_top = b.get_path_to(menu.get_child(menu.get_child_count() - 1))
	menu.get_child(menu.get_child_count() - 1).focus_neighbor_bottom = menu.get_child(menu.get_child_count() - 1).get_path_to(dbg.get_child(0))
	UI.focus_first(menu)
	var ver = UI.label("社内コンペ用 試作版", 14, UI.C_DIM)
	ver.position = Vector2(1100, 690)
	add_child(ver)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	if backdrop:
		draw_texture_rect(backdrop, Rect2(0, 0, 1280, 720), false)
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.02, 0.07, 0.29))
	else:
		_draw_original_sky()
	if logo:
		draw_texture_rect(logo, Rect2(269, 97, 742, 152), false)


func _draw_original_sky() -> void:
	for i in range(24):
		draw_rect(Rect2(0, i * 30, 1280, 31), Color(0.03, 0.03, 0.09).lerp(Color(0.2, 0.12, 0.25), i / 23.0))
	for s in stars:
		var a: float = 0.4 + sin(t * 2.0 + s.z * 10.0) * 0.4
		draw_circle(Vector2(s.x, s.y), 1.0 + s.z * 1.5, Color(1, 1, 0.95, a))
	# 塔
	var base = Vector2(640, 720)
	for i in range(14):
		var w = 360.0 - i * 22.0
		var y = 720.0 - i * 52.0
		var c = Color(0.12, 0.1, 0.16).lerp(Color(0.32, 0.26, 0.36), i / 13.0)
		draw_rect(Rect2(base.x - w / 2, y - 52, w, 52), c)
		draw_rect(Rect2(base.x - w / 2, y - 52, w, 4), Color(0.6, 0.5, 0.4, 0.4))
		for j in range(int(w / 40)):
			var lit = 0.3 + 0.3 * sin(t * 1.5 + i * 3 + j)
			draw_rect(Rect2(base.x - w / 2 + 14 + j * 40, y - 36, 10, 16), Color(1.0, 0.8, 0.45, lit))
	var tip = Vector2(640, 720 - 14 * 52)
	draw_circle(tip, 26 + sin(t * 2.0) * 4, Color(1.0, 0.95, 0.7, 0.35))
	draw_circle(tip, 10, Color(1.0, 0.95, 0.8))
	draw_line(tip, tip + Vector2(0, -200), Color(1.0, 0.95, 0.7, 0.15), 6.0)
	draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.25))


func _new_game() -> void:
	Game.new_game()
	Game.flags["nine_absent"] = true
	Game.flags["pots_absent"] = true
	menu.visible = false
	var done = [false]
	Main.inst.play_story("p1_sisters", func() -> void: done[0] = true)
	while not done[0]:
		await get_tree().process_frame
	done[0] = false
	Main.inst.play_story("p2_balfour", func() -> void: done[0] = true)
	while not done[0]:
		await get_tree().process_frame
	Main.inst.goto("battle", {"enemies": ["soldier", "soldier"], "kind": "prologue", "scale": 0.55, "no_escape": true, "past": true})


func _continue() -> void:
	if Game.load_game():
		Main.inst.goto("map", {})


func _show_settings() -> void:
	if help:
		help.queue_free()
	help = ColorRect.new()
	help.color = Color(0, 0, 0, 0.6)
	UI.full(help)
	add_child(help)
	var p := UI.panel()
	p.position = Vector2(340, 200)
	help.add_child(p)
	var v := Settings.build_panel(p, func() -> void:
		help.queue_free()
		help = null
		UI.focus_first(menu))
	Settings.focus(v)


func _show_help() -> void:
	if help:
		help.queue_free()
	help = UI.panel()
	help.position = Vector2(240, 120)
	help.custom_minimum_size = Vector2(800, 0)
	add_child(help)
	var v = VBoxContainer.new()
	help.add_child(v)
	v.add_child(UI.heading("操作説明", 28))
	v.add_child(UI.rich(Game.controls_text(), 18))
	v.add_child(UI.button("閉じる", func() -> void:
		help.queue_free()
		help = null
		UI.focus_first(menu)))
	UI.focus_first(v)


func _show_debug() -> void:
	if help:
		help.queue_free()
	help = UI.panel()
	help.position = Vector2(200, 60)
	help.custom_minimum_size = Vector2(880, 0)
	add_child(help)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	help.add_child(v)
	v.add_child(UI.heading("デバッグ：層を選んで始める", 28))
	v.add_child(UI.label("レベル・スキル・所持品・仲間は、通常プレイでその時点に想定される状態にそろえます。", 16, UI.C_DIM))
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	for f in range(1, 8):
		var fname: String = DB.floor_data(f)["name"]
		for boss in [false, true]:
			var ff: int = f
			var bb: bool = boss
			var lv: int = (Game.EXPECTED_LV_BOSS if boss else Game.EXPECTED_LV_START)[f - 1]
			var label = "%s　%s（Lv%d）" % [fname, "ボス直前" if boss else "開始", lv]
			var b = UI.button(label, func() -> void: _debug_jump(ff, bb), 17)
			b.custom_minimum_size = Vector2(430, 0)
			grid.add_child(b)
	var full = CheckBox.new()
	full.text = "戦闘開始時に OVL・秘奥義ゲージを満タンにする（試し撃ち用）"
	full.button_pressed = debug_full_gauges
	full.add_theme_font_size_override("font_size", 17)
	full.toggled.connect(func(on: bool) -> void: debug_full_gauges = on)
	v.add_child(full)
	v.add_child(UI.button("閉じる", func() -> void:
		help.queue_free()
		help = null
		UI.focus_first(menu)))
	UI.focus_first(grid)


# ------------------------------------------------------------ デバッグ：シナリオ・スキット再生
var scene_tab := "story"


func _show_scene_list() -> void:
	if help:
		help.queue_free()
	help = UI.panel()
	help.position = Vector2(140, 30)
	help.custom_minimum_size = Vector2(1000, 0)
	add_child(help)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	help.add_child(v)
	v.add_child(UI.heading("デバッグ：シナリオ・スキットを見る", 28))
	v.add_child(UI.label("好きな場面を再生できます。再生してもセーブデータには影響しません。", 16, UI.C_DIM))
	var tabs = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	v.add_child(tabs)
	var first_tab: Control = null
	for tb in [["story", "メインシナリオ"], ["skit", "スキット"], ["camp", "焚火の会話"]]:
		var key: String = tb[0]
		var b = UI.button(tb[1], func() -> void:
			scene_tab = key
			_show_scene_list(), 18)
		if key == scene_tab:
			b.add_theme_color_override("font_color", UI.C_GOLD)
			first_tab = b
		tabs.add_child(b)
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1000, 480)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var lv = VBoxContainer.new()
	lv.add_theme_constant_override("separation", 4)
	sc.add_child(lv)
	for e in _scene_entries():
		var data: Dictionary = e[1]
		var mode: String = e[2]
		var b2 = UI.button(e[0], func() -> void: _play_scene(data, mode), 16)
		b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		lv.add_child(b2)
	v.add_child(UI.button("閉じる", func() -> void:
		help.queue_free()
		help = null
		UI.focus_first(menu)))
	if first_tab:
		first_tab.grab_focus()


func _scene_entries() -> Array:
	var res: Array = []
	match scene_tab:
		"story":
			for id in DB.Story.DATA:
				res.append(["%s　%s" % [id, DB.Story.DATA[id]["title"]], DB.Story.DATA[id], "story"])
			res.append(["after_credits　%s" % DB.Story.AFTER_CREDITS["title"], DB.Story.AFTER_CREDITS, "story"])
		"skit":
			for id in DB.Skits.DATA:
				var sk: Dictionary = DB.Skits.DATA[id]
				var where = "%d層" % sk["floor"] if sk.has("floor") else "%d層〜" % sk.get("min_floor", 1)
				res.append(["%s　%s（%s）" % [id, sk["title"], where], sk, "skit"])
		"camp":
			for id in DB.Skits.CAMP:
				var c: Dictionary = DB.Skits.CAMP[id]
				res.append(["%s　%s（%d層〜）" % [id, c["title"], c.get("min_floor", 1)], c, "camp"])
	return res


func _play_scene(data: Dictionary, mode: String) -> void:
	# 場面の中の加入・称号・フラグは一時的なもの。終わったら状態を作り直す。
	Game.quiet = true
	var d: Dictionary = data.duplicate()
	d["mode"] = mode
	if mode == "camp":
		d["bg"] = "camp"
	help.visible = false
	Main.inst.play_dialogue(d, func() -> void:
		Game.new_game()
		Game.quiet = false
		if is_instance_valid(help):
			help.visible = true
			_show_scene_list())


func _debug_jump(f: int, at_boss: bool) -> void:
	Game.debug_setup(f, at_boss)
	if debug_full_gauges:
		Game.flags["debug_full_gauges"] = true
	Main.inst.goto("map", {})
