# タイトル画面：キービジュアルを隠さず、下に題字と1行のメニュー。操作方法は別ページ
class_name TitleScreen
extends Control

signal chosen(what: String)          # story / resume / wave1 / wave6 / wave2

const GOLD := Color(1.0, 0.82, 0.42)
var resume_name := ""
var cleared := false
var bare := false                    # 読み込み画面の絵を作る時は題字だけ
var _art: Control
var _row: HBoxContainer
var _logo: Control
var _line: Polygon2D
var _help: Control
var _note: Label
var _glow: TextureRect
var _t := 0.0
var _sub := false
var _done := false

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var back := ColorRect.new(); back.color = Color(0.05, 0.05, 0.15); back.set_anchors_preset(PRESET_FULL_RECT); add_child(back)
	_art = Control.new(); _art.set_anchors_preset(PRESET_FULL_RECT); add_child(_art)
	var bg := TextureRect.new(); bg.texture = load("res://assets/ui/keyart.jpg"); bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _art.add_child(bg)
	_glow = TextureRect.new(); _glow.texture = _soft(); _glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE   # レンの手のひらの光
	var add := CanvasItemMaterial.new(); add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; _glow.material = add
	_glow.size = Vector2(300, 300); _glow.pivot_offset = Vector2(150, 150); _glow.modulate = Color(1.0, 0.72, 0.30, 0.0); _art.add_child(_glow)
	if not bare: _sparks()
	var sh := TextureRect.new(); var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 0.78, 1.0]); g.colors = PackedColorArray([Color(0.04, 0.04, 0.13, 0.0), Color(0.04, 0.04, 0.13, 0.62), Color(0.04, 0.04, 0.13, 0.93), Color(0.03, 0.03, 0.10, 0.97)])
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill_to = Vector2(0, 1); gt.width = 4; gt.height = 128
	sh.texture = gt; sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; sh.stretch_mode = TextureRect.STRETCH_SCALE; sh.mouse_filter = MOUSE_FILTER_IGNORE
	sh.anchor_top = 0.54; sh.anchor_right = 1.0; sh.anchor_bottom = 1.0; add_child(sh)
	# 題字
	_logo = Control.new(); _logo.anchor_left = 0.5; _logo.anchor_right = 0.5; _logo.anchor_top = 1.0; _logo.anchor_bottom = 1.0; add_child(_logo)
	var t := Label.new(); t.text = "テイルズオブハンド"; UiKit.use(t, UiKit.title_font(), 76)
	t.add_theme_color_override("font_color", Color(1.0, 0.97, 0.90)); t.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.16)); t.add_theme_constant_override("outline_size", 14)
	t.position = Vector2(-500, -232); t.size = Vector2(1000, 100); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _logo.add_child(t)
	_line = Polygon2D.new(); _line.color = GOLD; _line.position = Vector2(0, -118)
	_line.polygon = PackedVector2Array([Vector2(-360, 0), Vector2(0, -1.6), Vector2(360, 0), Vector2(0, 1.6)]); _logo.add_child(_line)
	if bare: return
	_row = HBoxContainer.new(); _row.alignment = BoxContainer.ALIGNMENT_CENTER; _row.add_theme_constant_override("separation", 14)
	_row.anchor_right = 1.0; _row.anchor_top = 1.0; _row.anchor_bottom = 1.0; _row.offset_top = -100; _row.offset_bottom = -52; add_child(_row)
	_note = Label.new(); _note.add_theme_font_size_override("font_size", 15); _note.add_theme_color_override("font_color", Color(0.86, 0.84, 0.90))
	_note.anchor_right = 1.0; _note.anchor_top = 1.0; _note.anchor_bottom = 1.0; _note.offset_top = -46; _note.offset_bottom = -22; _note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; add_child(_note)
	var cr := Label.new(); cr.text = "音楽: HorrorPen, Matthew Pablo, Alexandr Zhelanov (CC BY 3.0), Kistol, cynicmusic / OpenGameArt.org"
	cr.add_theme_font_size_override("font_size", 11); cr.modulate.a = 0.55; cr.anchor_right = 1.0; cr.anchor_top = 1.0; cr.anchor_bottom = 1.0; cr.offset_top = -20; cr.offset_bottom = -4; cr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; add_child(cr)
	_menu(false)
	# 出だし: 絵、題字、線、メニューの順に現れる
	_logo.modulate.a = 0.0; _row.modulate.a = 0.0; _note.modulate.a = 0.0; _line.scale.x = 0.0
	var tw := create_tween(); tw.tween_property(_logo, "modulate:a", 1.0, 0.7)
	tw.parallel().tween_property(_line, "scale:x", 1.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.2)
	tw.parallel().tween_property(_row, "modulate:a", 1.0, 0.4).set_delay(0.5); tw.parallel().tween_property(_note, "modulate:a", 1.0, 0.4).set_delay(0.5)

func _menu(sub: bool) -> void:
	_sub = sub
	for c in _row.get_children(): _row.remove_child(c); c.queue_free()
	var items: Array
	if sub:
		items = [["はじめから", "wave1", "敵の仕掛けを一つずつ覚える全6戦。仲間4人の力を使える"], ["ボス戦", "wave6", "大きな敵と、いきなり戦う"], ["剣の練習", "wave2", "赤いバリアを張る兵士を、剣の△で崩す"], ["もどる", "back", ""]]
	else:
		if resume_name != "": items.append(["つづきから", "resume", "1章「%s」から" % resume_name])
		items.append(["1章をはじめる", "story", "差し出した手　　歩く、話す、戦う" if not cleared else "差し出した手　　クリア済み"])
		items.append(["バトル体験版", "battle", "戦いだけをすぐに遊ぶ"])
		items.append(["操作方法", "help", "コントローラーとキーボードの操作"])
	for it in items:
		var b := item(it[0])
		b.focus_entered.connect(func() -> void:
			_note.text = it[2]
			if _t > 0.2: Se.play("select", -10.0))
		b.pressed.connect(_pick.bind(it[1]))
		_row.add_child(b)
	(_row.get_child(0) as Button).grab_focus()

static func item(t: String) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(210, 46); b.add_theme_font_size_override("font_size", 22)
	var none := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "focus", "disabled"]: b.add_theme_stylebox_override(s, none)
	b.add_theme_stylebox_override("focus", _focus_box())
	for c in ["font_color", "font_hover_color"]: b.add_theme_color_override(c, Color(0.80, 0.79, 0.88))
	for c in ["font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(c, Color(1.0, 0.95, 0.80))
	b.mouse_entered.connect(b.grab_focus)
	return b

static func _focus_box() -> StyleBox:   # 選んでいる項目: 金色の光を下に敷き、細い線を引く
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.5, 1.0]); g.colors = PackedColorArray([Color(GOLD, 0.0), Color(GOLD, 1.0), Color(GOLD, 0.0)])
	var im := Image.create(128, 46, false, Image.FORMAT_RGBA8)
	for y in 46:
		for x in 128:
			var a := g.sample(x / 127.0).a
			im.set_pixel(x, y, Color(GOLD, a if y >= 42 and y < 44 else a * 0.20 * (y / 46.0)))
	var sb := StyleBoxTexture.new(); sb.texture = ImageTexture.create_from_image(im); return sb

func _pick(what: String) -> void:
	if _done or _help: return
	Se.play("confirm", -7.0)
	match what:
		"battle": _menu(true)
		"back": _menu(false)
		"help": _show_help()
		_:
			_done = true; chosen.emit(what)

const PAD := [["左スティック", "移動"], ["右スティック", "カメラ"], ["□", "攻撃"], ["△", "看破アクション"], ["×", "回避（直後の□で反撃）"], ["○", "アイテム（押しながら十字キー左右で持ち替え）"], ["十字キー", "仲間の力を借りる"], ["R3", "ロックオン"], ["L3 + R3", "オーバーリンク（OVL）"], ["OPTIONS", "ひと休み（メニュー）"]]
const KEYS := [["W A S D", "移動"], ["矢印 / 右ドラッグ", "カメラ"], ["J / 左クリック", "攻撃"], ["I", "看破アクション"], ["K / スペース", "回避（直後のJで反撃）"], ["R", "アイテム（押しながら2と4で持ち替え）"], ["1  2  3  4", "仲間の力を借りる"], ["Tab", "ロックオン"], ["F", "オーバーリンク（OVL）"], ["Esc", "ひと休み（メニュー）"]]
func _show_help() -> void:
	_help = help_page(); add_child(_help); _row.visible = false
	_help.modulate.a = 0.0; create_tween().tween_property(_help, "modulate:a", 1.0, 0.2)

static func help_page() -> Control:   # 途中のメニューからも使う
	var h := Control.new(); h.set_anchors_preset(PRESET_FULL_RECT)
	var d := ColorRect.new(); d.color = Color(0.04, 0.04, 0.13, 0.90); d.set_anchors_preset(PRESET_FULL_RECT); h.add_child(d)
	var c := Control.new(); c.anchor_left = 0.5; c.anchor_right = 0.5; c.anchor_top = 0.5; c.anchor_bottom = 0.5; h.add_child(c)
	_put(c, "操作方法", Vector2(-300, -290), 600, 36, Color(1.0, 0.95, 0.80), HORIZONTAL_ALIGNMENT_CENTER, true)
	for side in 2:
		var x := -560.0 if side == 0 else 40.0
		_put(c, "コントローラー" if side == 0 else "キーボードとマウス", Vector2(x, -206), 520, 22, GOLD, HORIZONTAL_ALIGNMENT_LEFT, true)
		var ln := ColorRect.new(); ln.color = Color(GOLD, 0.6); ln.position = Vector2(x, -170); ln.size = Vector2(520, 1); c.add_child(ln)
		var y := -154.0
		for r in (PAD if side == 0 else KEYS):
			_put(c, r[0], Vector2(x, y), 200, 20, Color(1, 1, 1)); _put(c, r[1], Vector2(x + 210, y), 320, 20, Color(0.82, 0.81, 0.90)); y += 38.0
	_put(c, "十字キーと数字：　↑ 1 ライガ（剣）　→ 2 リリカ（魔法）　↓ 3 ブラム（盾）　← 4 シエラ（銃）", Vector2(-560, 214), 1120, 18, Color(0.90, 0.88, 0.94), HORIZONTAL_ALIGNMENT_CENTER)
	_put(c, "×・Enter・クリックで戻る", Vector2(-560, 268), 1120, 15, Color(0.70, 0.69, 0.80), HORIZONTAL_ALIGNMENT_CENTER)
	return h

static func _put(p: Control, s: String, at: Vector2, w: float, size: int, col: Color, al := HORIZONTAL_ALIGNMENT_LEFT, serif := false) -> void:
	var l := Label.new(); l.text = s; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col); l.horizontal_alignment = al
	if serif: l.add_theme_font_override("font", UiKit.title_font())
	l.position = at; l.size = Vector2(w, 30); p.add_child(l)

# どの項目も選ばれていない時にボタンやスティックを触ったら、選択を戻す
static func refocus(box: Control, e: InputEvent) -> void:
	if not (e is InputEventJoypadButton or e is InputEventJoypadMotion or e is InputEventKey) or not box.is_visible_in_tree(): return
	var f := box.get_viewport().gui_get_focus_owner()
	if f == null or not box.is_ancestor_of(f): (box.get_child(0) as Button).grab_focus()

func _input(e: InputEvent) -> void:
	if bare: return
	refocus(_row, e)
	if not _help and not _done and e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:   # OPTIONSでも決定
		var f := get_viewport().gui_get_focus_owner() as Button
		if f: get_viewport().set_input_as_handled(); f.pressed.emit(); return
	var back := e.is_action_pressed("ui_cancel")
	if _help:
		if back or e.is_action_pressed("ui_accept") or (e is InputEventMouseButton and e.pressed):
			get_viewport().set_input_as_handled(); Se.play("select", -8.0)
			_help.queue_free(); _help = null; _row.visible = true; (_row.get_child(_row.get_child_count() - 1) as Button).grab_focus()
	elif back and _sub and not _done:
		get_viewport().set_input_as_handled(); Se.play("select", -8.0); _menu(false)

func _process(d: float) -> void:
	_t += d
	# 絵はごくゆっくり寄る。手のひらの光は脈を打つ
	_art.pivot_offset = _art.size * Vector2(0.445, 0.61)
	_art.scale = Vector2.ONE * (1.0 if bare else 1.0 + 0.035 * (0.5 - 0.5 * cos(_t * 0.16)))
	var s := maxf(size.x / 1672.0, size.y / 941.0)
	var hand := (size - Vector2(1672, 941) * s) * 0.5 + Vector2(742, 578) * s
	_glow.position = hand - Vector2(150, 150)
	var k := 0.5 + 0.5 * sin(_t * 1.7)
	_glow.modulate.a = 0.20 + 0.22 * k; _glow.scale = Vector2.ONE * (0.9 + 0.18 * k)

func _soft() -> GradientTexture2D:
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.35, 1.0]); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5); t.width = 128; t.height = 128; return t

func _sparks() -> void:   # 手のひらから風に流れる金の粒
	var p := CPUParticles2D.new(); p.amount = 34; p.lifetime = 6.0; p.preprocess = 6.0; p.texture = _soft()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; p.emission_rect_extents = Vector2(620, 120); p.position = Vector2(640, 470)
	p.direction = Vector2(0.5, -1.0); p.spread = 25.0; p.gravity = Vector2.ZERO; p.initial_velocity_min = 14.0; p.initial_velocity_max = 44.0
	p.scale_amount_min = 0.03; p.scale_amount_max = 0.085
	var c := Gradient.new(); c.offsets = PackedFloat32Array([0.0, 0.25, 1.0]); c.colors = PackedColorArray([Color(1.0, 0.8, 0.4, 0), Color(1.0, 0.84, 0.48, 0.9), Color(1.0, 0.7, 0.3, 0)]); p.color_ramp = c
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; p.material = m; _art.add_child(p)
