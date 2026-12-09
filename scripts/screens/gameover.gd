# 全滅画面：いた層の景色が色を失い、仲間の声が届く
extends Control

var t := 0.0
var bg_tex: Texture2D


func _ready() -> void:
	UI.full(self)
	var fm: Dictionary = DB.FieldMaps.MAPS.get(Game.floor_num, {})
	var bgp := "res://assets/field_bg/%s.png" % fm.get("theme", "")
	if ResourceLoader.exists(bgp):
		bg_tex = load(bgp)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var title := UI.heading("GAME OVER", 68, Color(0.92, 0.32, 0.3))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 150)
	title.size = Vector2(1280, 90)
	add_child(title)
	var sub := UI.label("― %s ―" % str(DB.floor_data(Game.floor_num).get("name", "")), 18, Color(0.85, 0.75, 0.75))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 244)
	sub.size = Vector2(1280, 30)
	add_child(sub)
	# 仲間の声：顔と台詞の窓
	var sp: Array = _line()
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.frame())
	box.position = Vector2(290, 300)
	box.custom_minimum_size = Vector2(700, 0)
	add_child(box)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	box.add_child(h)
	if sp[0] != "":
		var f := Portrait.new()
		f.face = true
		f.setup(sp[0], "sad")
		f.custom_minimum_size = Vector2(72, 72)
		h.add_child(f)
	var tv := VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	if sp[0] != "":
		tv.add_child(UI.label(DB.cname(sp[0]), 16, DB.ccolor(sp[0]).lightened(0.4), true))
	var ln := UI.label(sp[1], 21, Color(0.95, 0.9, 0.9))
	ln.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	ln.custom_minimum_size = Vector2(560, 0)
	tv.add_child(ln)
	h.add_child(tv)
	var v = VBoxContainer.new()
	v.position = Vector2(390, 460)
	v.custom_minimum_size = Vector2(500, 0)
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var retry = UI.menu_item("この層の最初からやり直す", func() -> void:
		if Game.restore_floor_snapshot():
			Game.full_heal_party()
			Main.inst.goto("map", {})
		else:
			Main.inst.goto("title"), 26)
	retry.disabled = Game.floor_snapshot.is_empty()
	v.add_child(retry)
	v.add_child(UI.menu_item("タイトルへ戻る", func() -> void: Main.inst.goto("title"), 26))
	# 少しずつ浮かび上がる
	var i := 0
	for c in [title, sub, box, v]:
		c.modulate.a = 0.0
		c.create_tween().tween_property(c, "modulate:a", 1.0, 0.6).set_delay(0.2 + i * 0.35)
		i += 1
	await get_tree().create_timer(1.2).timeout
	if is_inside_tree():
		UI.focus_first(v)


func _line() -> Array:
	if Game.flags.get("nine_absent", false) and Game.floor_num == 1:
		return ["", "「……隊長……」"]
	# レッドマンの話が出てくるのは第二層から
	if Game.floor_num <= 1:
		return ["nine", "レン……起きて……ナインを、ひとりにしないで……"]
	return ["nine", "レン……起きて……レッドマンは、負けないんだよ……"]


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.02, 0.03))
	if bg_tex:
		# 景色は色が抜けて暗い赤に沈む
		var k := clampf(t / 1.5, 0.0, 1.0)
		draw_texture_rect(bg_tex, Rect2(0, 0, 1280, 720), false, Color(0.5, 0.32, 0.34, 0.55 * (1.0 - 0.4 * k)))
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.0, 0.02, 0.35 + 0.2 * k))
	# 灰のように舞い上がる粒
	for i in range(46):
		var x := fmod(i * 131.0 + sin(t * 0.7 + i) * 20.0, 1280.0)
		var y := 720.0 - fmod(i * 71.0 + t * (18.0 + i % 5 * 6.0), 760.0)
		draw_rect(Rect2(Vector2(x, y).floor(), Vector2(3, 3)), Color(0.9, 0.4, 0.35, 0.25))
	# 上下の黒い帯
	draw_rect(Rect2(0, 0, 1280, 60), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(0, 660, 1280, 60), Color(0, 0, 0, 0.7))
