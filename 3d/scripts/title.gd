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
	# 背景：第1層のキーアート（画面いっぱいに切り抜き）
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/title_bg.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# 右側を少し暗くして、ロゴと項目を読みやすく
	var shade := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0.03, 0.04, 0.1, 0.0)); gr.set_color(1, Color(0.03, 0.04, 0.1, 0.55))
	gt.gradient = gr; gt.fill_from = Vector2(0.35, 0); gt.fill_to = Vector2(1, 0)
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var right := VBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	right.anchor_left = 0.46
	right.offset_right = -48
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 12)
	add_child(right)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/title_logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 210)
	right.add_child(logo)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 18)
	right.add_child(gap)
	for i in ITEMS.size():
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card.custom_minimum_size = Vector2(520, 0)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		card.add_child(box)
		var head := _lbl(ITEMS[i][0], 32, Color.WHITE, 6)
		head.name = "head"
		box.add_child(head)
		var sub := _lbl(ITEMS[i][1], 15, Color(0.86, 0.87, 0.93))
		sub.name = "sub"
		box.add_child(sub)
		card.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed:
				_go(i))
		card.mouse_entered.connect(func():
			sel = i
			_refresh())
		right.add_child(card)
		cards.append(card)
	var help := _lbl("十字キー／左スティックで選んで × で決定（キーボード：↑↓ と Enter、B で体験版）\n□ 攻撃　△ 術技　× 回避　R1 交代　L1 連携　R3 ロックオン", 15, Color(0.92, 0.88, 0.78), 4)
	help.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	help.offset_top = -64
	help.offset_bottom = -16
	add_child(help)
	_refresh()
	Game.bgm("title", -10)

func _refresh() -> void:
	for i in cards.size():
		var on := i == sel
		# 斜めの帯：選択中は深紅、ほかは紺。金の細い縁
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.55, 0.08, 0.12, 0.92) if on else Color(0.06, 0.08, 0.18, 0.78)
		st.border_color = Color(0.95, 0.8, 0.45) if on else Color(0.75, 0.62, 0.36, 0.7)
		st.set_border_width_all(2 if on else 1)
		st.skew = Vector2(0.25, 0)
		st.content_margin_left = 28; st.content_margin_right = 28
		st.content_margin_top = 8; st.content_margin_bottom = 10
		st.shadow_color = Color(0, 0, 0, 0.35); st.shadow_size = 6
		cards[i].add_theme_stylebox_override("panel", st)
		var head: Label = cards[i].get_child(0).get_node("head")
		head.text = ("◆ " if on else "") + ITEMS[i][0]
		head.add_theme_color_override("font_color", Color(1, 0.93, 0.7) if on else Color(0.88, 0.88, 0.93))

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
