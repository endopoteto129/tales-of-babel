# タイトル画面：「物語」と「バトル体験版」を大きな札で選ぶ。
# 画面の大きさや縦横比が変わっても切れないよう、中央の縦並び（コンテナ）で組む
extends Control

const ITEMS := [
	["物語を始める", "第1層「塔の草原」を探索。レン1人で、ガイドつきの戦闘から", "res://scenes/field.tscn"],
	["バトル体験版", "仲間4人を R1 でどんどん交代しながら戦う（AG 3段・3連戦）", "res://scenes/battle.tscn"],
]
var sel := 0
var cards: Array = []
var fb: Font = preload("res://assets/fonts/NotoSansJP-Bold.ttf")

func _lbl(text: String, size: int, col: Color, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", fb)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0.25, 0.12, 0.08))
		l.add_theme_constant_override("outline_size", outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _ready() -> void:
	# 親が Control ではない（main の Node の子）ので、アンカーは効かない。画面の大きさを自分で合わせる
	position = Vector2.ZERO
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(func(): size = get_viewport_rect().size)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.12)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.custom_minimum_size = Vector2(min(1000.0, get_viewport_rect().size.x - 80.0), 0)
	cc.add_child(col)
	col.add_child(_lbl("テイルズ オブ バベル", 64, Color(1, 0.92, 0.7), 12))
	col.add_child(_lbl("3D 試作", 22, Color(0.8, 0.82, 0.95)))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 16)
	col.add_child(gap)
	for i in ITEMS.size():
		var card := PanelContainer.new()
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		card.add_child(box)
		var head := _lbl(ITEMS[i][0], 34, Color.WHITE, 6)
		head.name = "head"
		box.add_child(head)
		box.add_child(_lbl(ITEMS[i][1], 18, Color(0.85, 0.87, 0.95)))
		card.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed:
				_go(i))
		card.mouse_entered.connect(func():
			sel = i
			_refresh())
		col.add_child(card)
		cards.append(card)
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 10)
	col.add_child(gap2)
	col.add_child(_lbl("十字キー／左スティックで選んで × で決定（キーボード：↑↓ と Enter、B で体験版）", 18, Color(1.0, 0.88, 0.55)))
	col.add_child(_lbl("□ 攻撃（AGがたまる）　△ 術技（連打でつなぐ）　× 回避（ジャストでAG最大）\nR1 仲間と交代　L1 連携フィニッシュ　右スティック カメラ　R3 ロックオン", 17, Color(0.8, 0.83, 0.95)))
	_refresh()
	Game.bgm("title", -10)

func _refresh() -> void:
	for i in cards.size():
		var on := i == sel
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.22, 0.16, 0.1, 0.95) if on else Color(0.1, 0.1, 0.18, 0.85)
		st.border_color = Color(1.0, 0.82, 0.45) if on else Color(0.4, 0.42, 0.55)
		st.set_border_width_all(3 if on else 1)
		st.set_corner_radius_all(12)
		st.content_margin_left = 20; st.content_margin_right = 20
		st.content_margin_top = 10; st.content_margin_bottom = 12
		cards[i].add_theme_stylebox_override("panel", st)
		var head: Label = cards[i].get_child(0).get_node("head")
		head.text = ("▶ " if on else "") + ITEMS[i][0]
		head.add_theme_color_override("font_color", Color(1, 0.9, 0.55) if on else Color(0.85, 0.86, 0.92))

func _input(ev: InputEvent) -> void:
	if ev.is_action_pressed("move_up") or ev.is_action_pressed("move_down"):
		sel = (sel + 1) % ITEMS.size()
		Game.sfx("select", -10)
		_refresh()
	elif ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_B:
		_go(1)
	elif ev.is_action_pressed("confirm"):
		_go(sel)

func _go(i: int) -> void:
	Game.sfx("confirm")
	Game.encounter = {}
	set_process_input(false)
	get_tree().change_scene_to_file(ITEMS[i][2])
