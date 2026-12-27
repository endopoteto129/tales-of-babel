# 戦闘HUD：仲間の体力とブーストゲージ、術技とAG、ロック対象、コンボ、掛け合い、カットイン
extends CanvasLayer

var battle: Node
var roster: Array = []   # 戦う仲間のid（加入している人だけ）
var font_b: Font = preload("res://assets/fonts/NotoSansJP-Bold.ttf")
var root: Control
var panels := {}
var target_box: Control
var target_name: Label
var target_bar: ProgressBar
var target_armor: ProgressBar
var combo_lbl: Label
var combo_dmg_lbl: Label
var combo_word: Label
var arte_lbls: Array = []
var ag_pips: Array = []
var hint_lbl: Label
var hint_t := 0.0
var chat_box: Control
var chat_name: Label
var chat_text: Label
var chat_icon: ColorRect
var chat_face: TextureRect
var chat_t := 0.0
var prompt_lbl: Label
var arte_lbl: Label
var arte_t := 0.0
var letter_top: ColorRect
var letter_bot: ColorRect
var cut: Control
var help: Label
var wave_lbl: Label
var result: Control
var agplate_ref: Control

func _ready() -> void:
	layer = 5
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build()

func _lbl(text: String, size: int, col := Color.WHITE, outline := 8) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_b)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	UiKit.ink(l, outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _bar(col: Color, w: float, h: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(w, h)
	b.size = Vector2(w, h)
	# トンマナ：角を立てた細いゲージ。紺の溝に金の細い縁、少し斜め
	var bg := StyleBoxFlat.new(); bg.bg_color = Color(0.03, 0.04, 0.1, 0.85); bg.border_color = Color(0.78, 0.64, 0.38, 0.75); bg.set_border_width_all(1); bg.skew = Vector2(0.3, 0)
	var fg := StyleBoxFlat.new(); fg.bg_color = col; fg.skew = Vector2(0.3, 0)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

# 設定画の部品シート（ui_frame_parts_v1）から切り出した金枠を、端を伸ばさない9分割で貼る
func _tex_style(part: String, l: int, t: int, r: int, b: int, cm := Vector4(0, 0, 0, 0)) -> StyleBoxTexture:
	var st := StyleBoxTexture.new()
	st.texture = load("res://assets/ui/frame/%s.png" % part)
	st.texture_margin_left = l; st.texture_margin_top = t; st.texture_margin_right = r; st.texture_margin_bottom = b
	st.content_margin_left = cm.x; st.content_margin_top = cm.y; st.content_margin_right = cm.z; st.content_margin_bottom = cm.w
	return st

# 画風Cの限られた色だけで組む：クリーム・金・深紅・紺
const C_CREAM := Color(1.0, 0.94, 0.8)
const C_GOLD := Color(0.95, 0.75, 0.36)
const C_CRIMSON := Color(0.8, 0.16, 0.22)

func _slim_bar(col: Color, w: float, h: float) -> ProgressBar:
	# 細い1本のゲージ。溝は薄い黒
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(w, h); b.size = Vector2(w, h)
	var bg := StyleBoxFlat.new(); bg.bg_color = Color(0, 0, 0, 0.45)
	var fg := StyleBoxFlat.new(); fg.bg_color = col
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func _slot_bar(col: Color, w: float, h: float) -> ProgressBar:
	# 枠の溝に収める細いゲージ（溝は枠の絵が描いているので背景は透明）
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(w, h); b.size = Vector2(w, h)
	b.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	var fg := StyleBoxFlat.new(); fg.bg_color = col
	fg.set_corner_radius_all(1)
	b.add_theme_stylebox_override("fill", fg)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func _panel_style(col: Color, alpha := 0.62) -> StyleBoxFlat:
	# トンマナ：紺の斜めの帯に金の細い縁。キャラ色は左端の太い差し色だけ
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.06, 0.15, alpha + 0.16)
	s.border_color = Color(0.8, 0.66, 0.4, 0.85)
	s.set_border_width_all(1)
	s.border_width_left = 5
	s.skew = Vector2(0.18, 0)
	s.shadow_color = Color(0, 0, 0, 0.3); s.shadow_size = 4
	s.content_margin_left = 10; s.content_margin_right = 10; s.content_margin_top = 6; s.content_margin_bottom = 6
	return s

const PW := 270.0   # 仲間欄（操作中の1人）の大きさ。ほかの仲間は SMALL 倍
const PH := 60.0
const SMALL := 0.62

# 斜めに切った平らなゲージ
func _slant_bar(col: Color, w: float, h: float) -> ProgressBar:
	var b := _slim_bar(col, w, h)
	(b.get_theme_stylebox("background") as StyleBoxFlat).bg_color = Color(UiKit.INK, 0.72)
	for k in ["background", "fill"]:
		var st := b.get_theme_stylebox(k) as StyleBoxFlat
		st.skew = Vector2(0.28, 0)
		st.anti_aliasing_size = 0.6
	return b

func _build() -> void:
	var D := preload("res://data/battle_data.gd")
	# 仲間パネル（右下）
	for i in roster.size():
		var cid: String = roster[i]
		var c: Dictionary = D.CHARS[cid]
		# 仲間欄：斜めの顔札と体力だけ。操作中の1人だけ大きく、名前と数字も出す
		var p := Control.new()
		p.size = Vector2(PW, PH)
		p.pivot_offset = Vector2(PW, PH)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(p)
		var pp := "res://assets/ui/portraits/%s.png" % cid
		var edge := Polygon2D.new()   # 札の後ろの差し色（操作中は紅、交代の合図では金に光る）
		edge.polygon = PackedVector2Array([Vector2(PW - 112, -4), Vector2(PW + 6, -4), Vector2(PW - 11, PH + 4), Vector2(PW - 129, PH + 4)])
		edge.color = UiKit.CRIMSON
		p.add_child(edge)
		var face := UiKit.face_tile(load(pp) if ResourceLoader.exists(pp) else null, Vector2(124, PH), c.color)
		face.position = Vector2(PW - 124, 0)
		UiKit.set_face(face, cid, face.texture, c.color)
		p.add_child(face)
		var hpn := UiKit.use(_lbl("", 26, UiKit.CREAM, 6), UiKit.num_font())
		hpn.position = Vector2(PW - 124 - 118, 1)
		hpn.custom_minimum_size = Vector2(110, 0)
		hpn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		p.add_child(hpn)
		var hb := _slant_bar(UiKit.CREAM, PW - 128, 11)
		hb.position = Vector2(0, 36)
		p.add_child(hb)
		var bb := _slant_bar(c.color.lerp(Color.WHITE, 0.15), PW - 134, 4)
		bb.position = Vector2(-4, 51)
		p.add_child(bb)
		var agb := _slim_bar(Color(1.0, 0.86, 0.5), 0, 0)
		agb.visible = false
		p.add_child(agb)
		var ready := _lbl("", 12, Color.WHITE, 4)
		ready.visible = false
		p.add_child(ready)
		panels[cid] = {"panel": p, "hp": hb, "hpn": hpn, "boost": bb, "ag": agb, "ready": ready, "edge": edge, "face": face, "was_ready": false, "k": 0.0, "y": -1.0}
	# ため段階と操作（左下）。表示は PS4 コントローラーのボタン
	var ab := VBoxContainer.new()
	ab.anchor_top = 1.0; ab.anchor_bottom = 1.0
	ab.position = Vector2(18, -178)
	ab.add_theme_constant_override("separation", 3)
	ab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ab)
	# AG（いちばん大事な資源）は画面下の中央に大きく
	# AGは紺の板（設定画の部品）に載せる
	var agplate := Panel.new()
	agplate.visible = false
	agplate.anchor_left = 0.5; agplate.anchor_right = 0.5; agplate.anchor_top = 1.0; agplate.anchor_bottom = 1.0
	agplate.position = Vector2(-186, -131)
	agplate.size = Vector2(432, 38)
	agplate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(agplate)
	agplate_ref = agplate
	var agrow := HBoxContainer.new()
	agrow.add_theme_constant_override("separation", 5)
	agrow.anchor_left = 0.5; agrow.anchor_right = 0.5; agrow.anchor_top = 1.0; agrow.anchor_bottom = 1.0
	agrow.position = Vector2(-128, -54)   # 画面下の中央に小さく
	agrow.pivot_offset = Vector2(128, 4)
	agrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var agl := UiKit.use(_lbl("AG", 17, UiKit.GOLD.lightened(0.3), 5), UiKit.num_font())
	agl.custom_minimum_size = Vector2(30, 0)
	agrow.add_child(agl)
	for k in 3:
		var pip := _bar(Color(1, 1, 1), 72, 7)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		agrow.add_child(pip)
		ag_pips.append(pip)
	root.add_child(agrow)
	# 左下のコマンド欄（練習の戦闘だけ）：飾り枠なしの文字だけ
	for k in 4:
		var l := RichTextLabel.new()
		l.bbcode_enabled = true
		l.fit_content = true
		l.scroll_active = false
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		l.custom_minimum_size = Vector2(250, 0)
		var lb := StyleBoxEmpty.new()
		lb.content_margin_left = 6; lb.content_margin_top = 3; lb.content_margin_bottom = 3
		l.add_theme_stylebox_override("normal", lb)
		l.add_theme_font_size_override("normal_font_size", 19)
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ab.add_child(l)
		arte_lbls.append(l)
	# ロック対象（上）
	target_box = Control.new()
	target_box.anchor_left = 0.5; target_box.anchor_right = 0.5
	target_box.position = Vector2(-260, 12)
	target_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(target_box)
	# 敵の名前とゲージを、紺の斜め帯＋金の細枠に載せる（モックアップのボス欄）
	# 敵：名前と細いHP・ブレイクの2本だけ（板や枠は敷かない）
	target_name = UiKit.use(_lbl("", 26, UiKit.CREAM, 9), UiKit.title_font())
	target_name.custom_minimum_size = Vector2(520, 0)
	target_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.shade(target_name, 0.5)
	target_box.add_child(target_name)
	target_bar = _slant_bar(UiKit.CRIMSON.lightened(0.08), 520, 8)
	target_bar.position = Vector2(0, 40)
	target_box.add_child(target_bar)
	target_armor = _slant_bar(UiKit.GOLD, 520, 4)
	target_armor.position = Vector2(-3, 51)
	target_box.add_child(target_armor)
	var bl := Label.new()
	bl.name = "armor_lbl"
	bl.visible = false
	target_box.add_child(bl)
	# コンボ（左）
	# コンボ数：モックアップどおり右側に、金の大きな数字を深紅の縁取りで
	combo_lbl = UiKit.use(_lbl("", 68, UiKit.CREAM, 10), UiKit.num_font())
	combo_lbl.anchor_left = 1.0; combo_lbl.anchor_right = 1.0
	combo_lbl.position = Vector2(-302, 176)
	combo_lbl.custom_minimum_size = Vector2(200, 0)
	combo_lbl.pivot_offset = Vector2(200, 50)
	combo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(combo_lbl)
	combo_word = UiKit.use(_lbl("HITS", 24, UiKit.GOLD, 6), UiKit.num_font())
	combo_word.position = Vector2(206, 42)
	combo_lbl.add_child(combo_word)
	combo_dmg_lbl = UiKit.use(_lbl("", 20, UiKit.CREAM, 5), UiKit.num_font())
	combo_dmg_lbl.anchor_left = 1.0; combo_dmg_lbl.anchor_right = 1.0
	combo_dmg_lbl.position = Vector2(-292, 260)
	combo_dmg_lbl.custom_minimum_size = Vector2(260, 0)
	combo_dmg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(combo_dmg_lbl)
	# 掛け合い（左上）
	chat_box = Panel.new()
	chat_box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var cg := Gradient.new()   # 右へ消えていく紺の帯
	cg.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	cg.colors = PackedColorArray([Color(UiKit.INK, 0.82), Color(UiKit.INK, 0.6), Color(UiKit.INK, 0.0)])
	var cgt := GradientTexture2D.new()
	cgt.gradient = cg; cgt.width = 128; cgt.height = 4
	var cband := TextureRect.new()
	cband.texture = cgt
	cband.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cband.position = Vector2(40, 6); cband.size = Vector2(500, 52)
	cband.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_box.add_child(cband)
	# ボスのHPバーと重ならないよう、その下の段に出す
	chat_box.position = Vector2(24, 108)
	chat_box.size = Vector2(440, 64)
	chat_box.modulate.a = 0.0
	chat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(chat_box)
	chat_icon = ColorRect.new()
	chat_icon.color = Color(0, 0, 0, 0)
	chat_box.add_child(chat_icon)
	chat_face = UiKit.face_tile(null, Vector2(104, 64), Color.WHITE)
	chat_box.add_child(chat_face)
	chat_name = _lbl("", 15, Color.WHITE, 4)
	chat_name.position = Vector2(112, 5)
	chat_box.add_child(chat_name)
	chat_text = _lbl("", 18, UiKit.CREAM, 4)
	chat_text.position = Vector2(110, 28)
	chat_box.add_child(chat_text)
	# 中央の案内
	# 中央下の案内は1か所の帯にまとめる（AGゲージのすぐ上。パーティ欄に届かない幅）
	hint_lbl = _lbl("", 20, Color.WHITE, 7)
	hint_lbl.anchor_left = 0.5; hint_lbl.anchor_right = 0.5; hint_lbl.anchor_top = 1.0; hint_lbl.anchor_bottom = 1.0
	# 下端をAGゲージの上に固定し、2行になったら上へ伸ばす（AGに重ならない）
	hint_lbl.offset_left = -300; hint_lbl.offset_right = 300
	hint_lbl.offset_top = -82; hint_lbl.offset_bottom = -80
	hint_lbl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint_lbl.custom_minimum_size = Vector2(600, 0)
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY   # 長い案内は折り返して、右のパーティ欄へはみ出さない

	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.shade(hint_lbl, 0.5)
	root.add_child(hint_lbl)
	prompt_lbl = UiKit.use(_lbl("", 26, UiKit.CREAM, 11), UiKit.title_font())
	# 画面下に固定し、黒い帯を敷いてエフェクトの上でも読めるように
	# カメラを寄せたので画面下の中央は操作キャラの体。連携の合図は上（術技名の帯の下）に出す
	prompt_lbl.anchor_left = 0.5; prompt_lbl.anchor_right = 0.5; prompt_lbl.anchor_top = 1.0; prompt_lbl.anchor_bottom = 1.0
	prompt_lbl.offset_left = -300; prompt_lbl.offset_right = 300
	prompt_lbl.offset_top = -114; prompt_lbl.offset_bottom = -112
	prompt_lbl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prompt_lbl.custom_minimum_size = Vector2(600, 0)

	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(prompt_lbl)
	arte_lbl = UiKit.use(_lbl("", 34, UiKit.CREAM, 8), UiKit.title_font())
	arte_lbl.anchor_left = 0.5; arte_lbl.anchor_right = 0.5
	arte_lbl.position = Vector2(-100, 96)   # 中央より少し右。左上の掛け合いの枠（右端 x≈500）に重ねない
	arte_lbl.custom_minimum_size = Vector2(380, 0)
	arte_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# 術技名：紺の薄い帯と、両端へ消える紅の細線
	UiKit.shade(arte_lbl, 0.55)
	var aline := TextureRect.new()
	aline.texture = UiKit.fade_band(Color(0.88, 0.2, 0.26))
	aline.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	aline.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	aline.offset_top = 0; aline.offset_bottom = 3
	aline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arte_lbl.add_child(aline)
	root.add_child(arte_lbl)
	wave_lbl = UiKit.use(_lbl("", 72, UiKit.CREAM, 10), UiKit.title_font())
	wave_lbl.anchor_left = 0.5; wave_lbl.anchor_right = 0.5; wave_lbl.anchor_top = 0.5; wave_lbl.anchor_bottom = 0.5
	wave_lbl.position = Vector2(-400, -222)   # 人物の頭より上。体に重ねない
	wave_lbl.custom_minimum_size = Vector2(800, 0)
	wave_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_lbl.modulate.a = 0.0
	var wr := UiKit.rule(420.0, 4.0)
	wr.position = Vector2(190, 112)
	wave_lbl.add_child(wr)
	root.add_child(wave_lbl)
	# 操作説明（下中央）
	help = _lbl("キーボード：移動 WASD　攻撃 J　術技 K　回避 Space　交代 C　連携 F　ロック Tab　カメラ マウス", 15, Color(1, 1, 1, 0.75), 5)
	help.anchor_left = 0.5; help.anchor_right = 0.5; help.anchor_top = 1.0; help.anchor_bottom = 1.0
	help.position = Vector2(-450, -30)
	help.custom_minimum_size = Vector2(900, 0)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# 地面の岩や草の上でも読めるよう、うすい帯を敷く
	var hb := StyleBoxFlat.new()
	hb.bg_color = Color(0.03, 0.03, 0.08, 0.5)
	hb.set_corner_radius_all(8)
	hb.content_margin_top = 2; hb.content_margin_bottom = 3
	help.add_theme_stylebox_override("normal", hb)
	root.add_child(help)
	# ブレイクの大きな知らせ（中央）と、ブレイク中の敵の頭上の札
	break_lbl = UiKit.use(_lbl("BREAK", 104, UiKit.GOLD.lightened(0.25), 12), UiKit.num_font())
	break_lbl.add_theme_color_override("font_outline_color", Color(0.35, 0.03, 0.07, 1))
	break_lbl.anchor_left = 0.5; break_lbl.anchor_right = 0.5; break_lbl.anchor_top = 0.5; break_lbl.anchor_bottom = 0.5
	break_lbl.position = Vector2(-400, -250)
	break_lbl.custom_minimum_size = Vector2(800, 0)
	break_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	break_lbl.pivot_offset = Vector2(400, 50)
	break_lbl.modulate.a = 0.0
	root.add_child(break_lbl)
	break_sub = _lbl("", 20, UiKit.CREAM, 6)
	break_sub.anchor_left = 0.5; break_sub.anchor_right = 0.5; break_sub.anchor_top = 0.5; break_sub.anchor_bottom = 0.5
	break_sub.position = Vector2(-450, -84)
	break_sub.custom_minimum_size = Vector2(900, 0)
	break_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	break_sub.modulate.a = 0.0
	root.add_child(break_sub)
	break_tag = UiKit.use(_lbl("", 22, UiKit.GOLD.lightened(0.2), 7), UiKit.num_font())
	break_tag.custom_minimum_size = Vector2(240, 0)
	break_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	break_tag.visible = false
	root.add_child(break_tag)
	# 連携交代の受付（左下の操作欄の上）
	link_lbl = RichTextLabel.new()
	link_lbl.bbcode_enabled = true
	link_lbl.fit_content = true
	link_lbl.scroll_active = false
	link_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	link_lbl.custom_minimum_size = Vector2(520, 0)
	link_lbl.add_theme_font_size_override("normal_font_size", 20)
	link_lbl.add_theme_font_override("normal_font", font_b)
	link_lbl.add_theme_constant_override("outline_size", 9)
	link_lbl.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.0, 0.95))
	link_lbl.anchor_top = 1.0; link_lbl.anchor_bottom = 1.0
	link_lbl.position = Vector2(24, -272)   # 中央下の案内の帯（-178/-232）より上に出して重ねない
	link_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	link_lbl.visible = false
	root.add_child(link_lbl)
	# レターボックス
	letter_top = ColorRect.new(); letter_top.color = Color.BLACK
	letter_top.anchor_right = 1.0; letter_top.size = Vector2(0, 0); letter_top.custom_minimum_size = Vector2(0, 0)
	root.add_child(letter_top)
	letter_bot = ColorRect.new(); letter_bot.color = Color.BLACK
	letter_bot.anchor_right = 1.0; letter_bot.anchor_top = 1.0; letter_bot.anchor_bottom = 1.0
	root.add_child(letter_bot)
	_set_letterbox(0.0)

func _set_letterbox(h: float) -> void:
	letter_top.offset_top = 0; letter_top.offset_bottom = h
	letter_bot.offset_top = -h; letter_bot.offset_bottom = 0

func refresh() -> void:
	if battle == null:
		return
	var dt = get_process_delta_time() / max(Engine.time_scale, 0.001)
	for f in battle.party:
		var p: Dictionary = panels[f.cid]
		p.hp.max_value = f.max_hp
		p.hp.value = f.hp
		p.hpn.text = str(f.hp) if not f.dead else ""
		p.boost.value = f.boost
		var ready: bool = f.boost >= 100.0 and not f.dead and f != battle.ctrl
		if battle.calls:
			var se: Enemy = battle.calls.signal_enemy()
			ready = se != null and se.atk_cur.call == f.cid and battle.calls.ready(f.cid)
			p.boost.visible = false
		p.ag.max_value = max(f.ag_max(), 1.0)
		p.ag.value = f.ag
		if ready and not p.was_ready:
			Game.sfx("charge", -8, 1.4)
		p.was_ready = ready
		var sel: bool = f == battle.ctrl
		# 操作中の1人は一番下に大きく。ほかは加入順にその上へ小さく並べる（交代すると入れ替わる）
		p.k = lerpf(p.k, 1.0 if sel else 0.0, 1.0 - exp(-dt * 14.0))
		var up := 0
		if not sel:
			up = 1
			for g in battle.party:
				if battle.party.find(g) > battle.party.find(f) and g != battle.ctrl: up += 1
		var vp := root.size
		var want: float = vp.y - 26.0 - PH - (0.0 if up == 0 else 14.0 + up * (PH * SMALL + 11.0) - PH * SMALL + PH * SMALL)
		p.y = want if p.y < 0.0 else lerpf(p.y, want, 1.0 - exp(-dt * 14.0))
		p.panel.position = Vector2(vp.x - 34.0 - PW - (1.0 - p.k) * 2.0, p.y)
		p.panel.scale = Vector2.ONE * lerpf(SMALL, 1.0, p.k)
		p.panel.modulate = Color(1, 1, 1, 1.0 if not f.dead else 0.7)
		# まだ呼べない仲間は顔を暗く
		if battle.calls and f != battle.ctrl:
			p.face.modulate = Color.WHITE if battle.calls.ready(f.cid) else Color(0.45, 0.45, 0.55)
		p.hpn.modulate.a = p.k
		var pulse: float = 0.5 + 0.5 * sin(battle.elapsed * 9.0)
		p.edge.color = UiKit.CRIMSON if not ready else UiKit.GOLD.lerp(Color.WHITE, pulse * 0.6)
		p.edge.modulate.a = maxf(p.k, 1.0 if ready else 0.0)
		(p.face.material as ShaderMaterial).set_shader_parameter("gray", 1.0 if f.dead else 0.0)
		# 残り3割を切ったら深紅にして、色だけで危険が分かるように
		(p.hp.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = UiKit.CRIMSON.lightened(0.15) if p.hp.value < p.hp.max_value * 0.3 else UiKit.CREAM
	var c: Fighter = battle.ctrl
	var cm: int = int(c.ag_max())
	for k in 3:
		var pb: ProgressBar = ag_pips[k]
		pb.visible = k < cm
		pb.max_value = 1.0
		pb.value = clamp(c.ag - k, 0.0, 1.0)
		var full: bool = c.ag >= k + 1.0
		var fg: StyleBoxFlat = pb.get_theme_stylebox("fill")
		fg.bg_color = C_GOLD.lightened(0.15) if full else C_GOLD.darkened(0.4)
		var bgs: StyleBoxFlat = pb.get_theme_stylebox("background")
		if bgs:
			bgs.bg_color = Color(0.9, 0.15, 0.1, 0.85) if ag_warn > 0.0 and fmod(ag_warn, 0.15) > 0.07 else Color(0.06, 0.05, 0.1, 0.7)
	var names := []
	for k in cm:
		names.append(c.data.artes[k % c.data.artes.size()].name)
	var nx: Fighter = battle._next_alive(c)
	var full_help: bool = battle.elapsed < 12.0 or battle.tut != null
	var lines := [
		"%s [color=#ffe6a0]術技[/color]　%s" % [btn("△"), "→".join(names)],
		"%s 攻撃%s" % [btn("□"), "（AGをためる）" if full_help and battle.calls == null else ""],
		"%s 回避%s" % [btn("×"), ("（ジャストでAG最大）" if battle.calls == null else "（引きつけて避けると、敵がよろめく）") if full_help else ""],
		"%s 交代%s　%s 連携" % [btn("R1"), ("（%s）" % nx.disp_name) if nx and nx != c else "", btn("L1")],
	]
	var widths := [420, 300 if full_help else 150, 460 if full_help else 150, 300]
	for k in 4:
		arte_lbls[k].text = lines[k]
		arte_lbls[k].custom_minimum_size.x = widths[k]
		# 操作の一覧はチュートリアルの戦闘だけ出す（ふだんは画面をすっきりさせる）
		arte_lbls[k].visible = battle.tut != null and (k < 3 or battle.party.size() > 1)
	ag_warn = max(0.0, ag_warn - dt)
	ag_pips[0].get_parent().visible = battle.calls == null
	# ため段階の光り（上がった瞬間に大きく）
	charge_flash = max(0.0, charge_flash - dt * 3.0)
	ag_pips[0].get_parent().scale = Vector2.ONE * (1.0 + charge_flash * 0.25)
	# ロック対象
	var t: Node3D = battle.target if battle.target and is_instance_valid(battle.target) and not battle.target.dead else null
	if t == null:
		for e in battle.enemies:
			if is_instance_valid(e) and not e.dead and e.data.get("boss", false):
				t = e
	target_box.visible = t != null
	if t:
		target_name.text = t.disp_name + ("　［ブレイク中］" if t.armor_broken > 0.0 else "") + ("　［撃墜］" if t.shot_down > 0.0 else "")
		target_bar.max_value = t.max_hp
		target_bar.value = t.hp
		target_armor.visible = t.armor_max > 0.0
		target_box.get_node("armor_lbl").visible = t.armor_max > 0.0
		target_armor.max_value = max(t.armor_max, 1.0)
		target_armor.value = t.armor if t.armor_broken <= 0.0 else t.armor_max
		var afg: StyleBoxFlat = target_armor.get_theme_stylebox("fill")
		afg.bg_color = Color(0.95, 0.8, 0.35) if t.armor_broken <= 0.0 else Color(1.0, 0.95, 0.6).lerp(Color(1.0, 0.5, 0.2), 0.5 + 0.5 * sin(battle.elapsed * 14.0))
	# コンボ
	if battle.combo >= 2:
		if combo_lbl.text != str(battle.combo):
			combo_lbl.text = str(battle.combo)
			combo_lbl.scale = Vector2.ONE * 1.18   # 当たるたびに一瞬ふくらむ
		combo_lbl.visible = true
		combo_dmg_lbl.text = "%d DAMAGE" % battle.combo_dmg
		combo_lbl.scale = combo_lbl.scale.lerp(Vector2.ONE, 0.3)
	else:
		combo_lbl.text = ""
		combo_lbl.visible = false
		combo_dmg_lbl.text = ""
	# 連携フィニッシュの案内
	if battle.strike_ready and not battle.paused_for_cut:
		prompt_lbl.text = "L1：連携フィニッシュ　%s" % battle.strike_name(battle.ctrl.cid, battle.strike_partner.cid)
		prompt_lbl.modulate.a = 0.85 + 0.15 * sin(battle.elapsed * 10.0)
		prompt_lbl.visible = true
	else:
		prompt_lbl.text = ""
		prompt_lbl.visible = false
	# キーボードの説明はコントローラーをつないでいる時は出さない
	help.modulate.a = clamp((9.0 - battle.elapsed) * 0.5, 0.0, 0.8) if battle.tut != null and not battle.finished and Input.get_connected_joypads().is_empty() else 0.0
	if not Input.get_connected_joypads().is_empty():
		help.visible = false
	if battle.party.size() < 2 and "交代" in help.text:
		help.text = help.text.replace("交代 C　連携 F　", "")
	# 連携フィニッシュの案内が出ている間は、ほかの案内文を消して重ねない
	if prompt_lbl.visible:
		hint_t = min(hint_t, 0.0)
	if prompt_lbl.visible or link_on:
		for cid in panels:
			panels[cid].ready.visible = false
	hint_t -= dt
	hint_lbl.modulate.a = clamp(hint_t * 2.0, 0.0, 1.0)
	chat_t -= dt
	chat_box.modulate.a = clamp(chat_t * 3.0, 0.0, 1.0)
	arte_t -= dt
	arte_lbl.modulate.a = clamp(arte_t * 4.0, 0.0, 1.0)
	# ブレイクの知らせ
	break_t -= dt
	# 大きな文字や合図の印が出ている間は、ダメージ数字を重ねない
	Fx.hide_numbers = battle.calls != null and (break_t > 0.2 or battle.calls.say_t > 0.3 or battle.calls.sign_box.visible)
	Fx.num_gap = 0.3 if battle.calls and be_down() else 0.12   # 倒れた敵の上に数字を積み上げない
	if battle.calls and break_t > 0.3:
		arte_t = 0.0   # 「総攻撃！」の大文字と術技名を重ねない
	break_lbl.modulate.a = clamp(break_t * 2.5, 0.0, 1.0)
	break_sub.modulate.a = break_lbl.modulate.a
	break_lbl.scale = Vector2.ONE * (1.0 + max(0.0, break_t - 1.6) * 1.5)
	# ブレイク中の敵の頭上に札（残り時間つき）
	var be: Node3D = null
	for e in battle.enemies:
		if is_instance_valid(e) and not e.dead and e.armor_broken > 0.0:
			be = e
	# 体験版では、上の名前の横に［総攻撃！］が出るので札は出さない
	break_tag.visible = battle.calls == null and be != null and break_t < 0.4 and not battle.paused_for_cut and not battle.cam.is_position_behind(be.center())
	if break_tag.visible:
		var sp: Vector2 = battle.cam.unproject_position(be.center() + Vector3(0, be.radius + 1.3, 0))
		break_tag.text = "BREAK  %.1f" % be.armor_broken
		break_tag.position = sp - Vector2(120, 20)
		break_tag.position.x = clamp(break_tag.position.x, 10.0, get_viewport().get_visible_rect().size.x - 250.0)
		# 上の体力バーと、左上の掛け合いの枠に重ねない
		break_tag.position.y = max(break_tag.position.y, 190.0 if break_tag.position.x < 480.0 else 100.0)
		break_tag.scale = Vector2.ONE * (1.0 + 0.08 * sin(battle.elapsed * 12.0))
	# 連携交代の受付
	if battle.calls:   # 倒れている間だけ「ダウン中」と出す（大きな文字が出ている間は重ねない）
		var lying: bool = be != null and be.down > 0.0 and break_t <= 0.3
		target_name.text = target_name.text.replace("　［ブレイク中］", "　［ダウン中］" if lying else "")
	if link_lbl.visible:
		link_lbl.modulate.a = 0.75 + 0.25 * sin(battle.elapsed * 14.0)

var charge_flash := 0.0
var break_lbl: Label
var break_sub: Label
var break_tag: Label
var break_t := 0.0
var link_lbl: RichTextLabel
var link_on := false
func charge_pulse(n: int, full: bool) -> void:
	charge_flash = 1.0
	if battle.calls:
		return
	if full and not prompt_lbl.visible:
		hint("AG MAX！　△ 連打で術技をつなげ", Color(1.0, 0.9, 0.5))

func break_banner(e: Node3D) -> void:
	break_sub.text = "チャンス！　術技%sで畳みかけろ" % ("と連携" if battle.party.size() > 1 else "")
	break_lbl.text = "BREAK" if battle.calls == null else "ダウン！" if battle.calls.solo else "総攻撃！"
	if battle.calls:
		UiKit.use(break_lbl, UiKit.title_font(), 84)
		break_sub.text = ""   # ダメージ数字と重なるので大文字だけ
	break_t = 2.2 if battle.calls == null else 1.5
	hint_t = 0.0

# 連携交代の受付を出す（f=入ってくる仲間。null で消す）
func link_prompt(f: Node) -> void:
	link_on = f != null
	link_lbl.visible = link_on
	if f:
		link_lbl.text = "%s [color=#ffd870]連携交代[/color] → %s" % [btn("R1"), f.disp_name]

# PS4 のボタン表示（△緑・○赤・×青・□桃、L1/R1 などは白枠の文字）
static func btn(b: String) -> String:
	var f: String = {"□": "square", "×": "cross", "○": "circle", "△": "triangle", "L1": "l1", "R1": "r1", "R3": "r3", "右スティック": "rstick"}.get(b, "")
	if f == "":
		return "[b]%s[/b]" % b
	var w := 26 if b.length() == 1 or f == "rstick" else 39
	return "[img width=%d height=26]res://assets/ui/btn_%s.png[/img]" % [w, f]

var ag_warn := 0.0
func hint(text: String, col: Color) -> void:
	if text.begins_with("AGが足りない"):
		ag_warn = 0.45   # AGゲージを赤く点滅させて、どこを見ればいいか示す
	hint_lbl.text = text
	hint_lbl.add_theme_color_override("font_color", col)
	hint_t = 2.0

func chat(cid: String, text: String) -> void:
	var D := preload("res://data/battle_data.gd")
	var c: Dictionary = D.CHARS.get(cid, {"name": "ポッツ" if cid == "pots" else cid, "color": Color(0.45, 0.75, 0.9)})
	chat_name.text = c.name
	chat_name.add_theme_color_override("font_color", c.color.lerp(Color.WHITE, 0.3))
	chat_text.text = text
	chat_face.texture = Game.portrait(cid, "normal")
	UiKit.set_face(chat_face, cid, chat_face.texture, c.color)
	chat_name.add_theme_color_override("font_color", c.color.lerp(Color.WHITE, 0.45))
	chat_t = 1.9
	Game.sfx("chat", -14)

func arte_name(f: Node, nm: String, col: Color) -> void:
	if f != battle.ctrl:
		return
	arte_lbl.text = nm
	if battle.tut != null:   # 操作ガイドが出ている間は左へ。ガイドにもダメージの数字にも重ねない
		arte_lbl.position = Vector2(root.size.x * 0.5 - 530.0, 176.0)
	arte_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
	arte_t = 0.9

func wave_banner(text: String) -> void:
	wave_lbl.text = text
	wave_lbl.position.x = root.size.x * 0.5 - (620.0 if battle.boss_wave or int(Game.encounter.get("tutorial", 0)) > 0 else 400.0)   # 右上の操作ガイドや、奥の巨獣と重ねない
	wave_lbl.position.y = root.size.y * 0.5 - (198.0 if battle.boss_wave else 222.0)   # 巨獣戦は左上の掛け合いの枠のすぐ下に来るので、少し離す
	var tw := create_tween()
	wave_lbl.scale = Vector2(1.4, 1.4)
	wave_lbl.pivot_offset = Vector2(400, 40)
	tw.tween_property(wave_lbl, "modulate:a", 1.0, 0.2)
	tw.parallel().tween_property(wave_lbl, "scale", Vector2.ONE, 0.25)
	tw.tween_interval(1.0)
	tw.tween_property(wave_lbl, "modulate:a", 0.0, 0.4)

func switch_flash(f: Node) -> void:
	var p: Dictionary = panels[f.cid]
	var tw := create_tween()
	p.panel.modulate = Color(2, 2, 2)
	tw.tween_property(p.panel, "modulate", Color.WHITE, 0.3)

# ブースト攻撃のカットイン（右から帯が入る）
func cutin(f: Node, nm: String) -> void:
	var band := Panel.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(f.data.color.r * 0.5, f.data.color.g * 0.5, f.data.color.b * 0.5, 0.85)
	st.skew = Vector2(0.3, 0)
	band.add_theme_stylebox_override("panel", st)
	band.anchor_left = 1.0; band.anchor_right = 1.0; band.anchor_top = 0.5; band.anchor_bottom = 0.5
	band.size = Vector2(560, 92)
	band.position = Vector2(40, -210)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(band)
	var face := TextureRect.new()
	face.texture = Game.portrait(f.cid, "serious")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.size = Vector2(150, 92)
	face.position = Vector2(20, 0)
	band.add_child(face)
	var l := UiKit.use(_lbl(nm, 40, UiKit.CREAM, 8), UiKit.title_font())
	l.position = Vector2(184, 8)
	band.add_child(l)
	var s := _lbl(f.disp_name + "　ブースト攻撃", 16, f.data.color.lerp(Color.WHITE, 0.5), 5)
	s.position = Vector2(188, 60)
	band.add_child(s)
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(band, "position:x", -600.0, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(0.8)
	tw.tween_property(band, "modulate:a", 0.0, 0.25)
	tw.tween_callback(band.queue_free)

func strike_cut(a: Node, p: Node, nm: String) -> void:
	_hud_visible(false)
	var tw := create_tween()
	tw.tween_method(_set_letterbox, 0.0, 86.0, 0.25)
	for i in 2:
		var who: Node = a if i == 0 else p
		var face := TextureRect.new()
		face.texture = Game.portrait(who.cid, "serious")
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		face.size = Vector2(300, 375)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(face)
		var W: float = root.get_viewport_rect().size.x
		var H: float = root.get_viewport_rect().size.y
		face.position = Vector2(-320.0 if i == 0 else W + 20.0, H * 0.5 - 200.0)
		if i == 1:
			face.flip_h = true
		var t2 := create_tween()
		t2.tween_property(face, "position:x", 20.0 if i == 0 else W - 320.0, 0.22).set_delay(0.08 * i).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		t2.tween_interval(0.45)
		t2.tween_property(face, "modulate:a", 0.0, 0.25)
		t2.tween_callback(face.queue_free)
	var l := UiKit.use(_lbl(nm, 62, UiKit.CREAM, 10), UiKit.title_font())
	l.anchor_left = 0.5; l.anchor_right = 0.5; l.anchor_top = 1.0; l.anchor_bottom = 1.0
	l.position = Vector2(-450, -170)
	l.custom_minimum_size = Vector2(900, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.name = "strike_name"
	root.add_child(l)
	l.modulate.a = 0.0
	var t3 := create_tween()
	t3.tween_property(l, "modulate:a", 1.0, 0.2).set_delay(0.3)

func _hud_visible(v: bool) -> void:
	for k in panels:
		panels[k].panel.visible = v
	for l in arte_lbls: l.visible = v
	for pp in ag_pips: pp.get_parent().visible = v
	combo_dmg_lbl.visible = v

# 技名を今すぐ消す（顔札と重ねない）
func strike_name_off() -> void:
	var l := root.get_node_or_null("strike_name")
	if l:
		l.visible = false

func strike_end() -> void:
	_hud_visible(true)
	var tw := create_tween()
	tw.tween_method(_set_letterbox, 86.0, 0.0, 0.3)
	var l := root.get_node_or_null("strike_name")
	if l:
		var t2 := create_tween()
		t2.tween_interval(0.6 if battle.calls == null else 0.1)
		t2.tween_property(l, "modulate:a", 0.0, 0.3 if battle.calls == null else 0.15)
		t2.tween_callback(l.queue_free)

func victory() -> void:
	var tw := create_tween()
	for q in panels.values():   # 勝利の立ち姿に重ねない
		q.panel.visible = false
	# 帯は細め（右下の仲間パネルを隠さない）。操作説明・AG・コンボ数は消して勝利画面だけにする
	tw.tween_method(_set_letterbox, 0.0, 22.0, 0.4)
	var fade: Array = arte_lbls + [combo_dmg_lbl, hint_lbl, prompt_lbl]
	create_tween().tween_property(combo_lbl, "modulate:a", 0.0, 0.25)
	for n in fade:
		create_tween().tween_property(n, "self_modulate:a", 0.0, 0.25)
	create_tween().tween_property(ag_pips[0].get_parent(), "modulate:a", 0.0, 0.25)
	create_tween().tween_property(agplate_ref, "modulate:a", 0.0, 0.25)
	# すっきりした勝利表示：大きな題字と金の飾り線、数字は2つだけ
	result = Control.new()
	result.anchor_left = 1.0; result.anchor_right = 1.0; result.anchor_top = 0.5; result.anchor_bottom = 0.5
	result.position = Vector2(-460, -230)
	result.size = Vector2(420, 200)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if battle.tut:
		battle.tut.panel.visible = false
	root.add_child(result)
	# 木や遺跡に文字が埋もれないよう、右端へ向かって濃くなる紺を敷く
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gr.colors = PackedColorArray([Color(0.07, 0.06, 0.19, 0.0), Color(0.07, 0.06, 0.19, 0.55), Color(0.07, 0.06, 0.19, 0.82)])
	var gt := GradientTexture2D.new()
	gt.gradient = gr; gt.width = 128; gt.height = 4
	var bg := TextureRect.new()
	bg.texture = gt
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.position = Vector2(-150, -400); bg.size = Vector2(720, 1200)   # 上下は画面の外まで
	result.add_child(bg)
	var t := UiKit.use(_lbl("VICTORY", 84, UiKit.CREAM, 8), UiKit.title_font())
	t.custom_minimum_size = Vector2(420, 0)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	result.add_child(t)
	var vr := UiKit.rule(400.0, 4.0)   # 題字の下に紅の線。右から左へ走る
	vr.position = Vector2(424, 112); vr.scale.x = 0.0
	result.add_child(vr)
	create_tween().tween_property(vr, "scale:x", -1.0, 0.35).set_delay(0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var col := 0
	for row in [["時間", "%d:%02d" % [int(battle.elapsed) / 60, int(battle.elapsed) % 60]], ["最大ヒット", str(battle.max_combo)]]:
		var k := _lbl(row[0], 19, UiKit.CREAM, 4)
		k.position = Vector2(110, 130 + col * 36); result.add_child(k)
		var v := UiKit.use(_lbl(row[1], 28, UiKit.CREAM, 6), UiKit.num_font())
		v.custom_minimum_size = Vector2(200, 0); v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.position = Vector2(220, 124 + col * 36); result.add_child(v)
		col += 1
	var r := _lbl("× / ○ / Enter：つづける", 14, Color(1, 1, 1, 0.9), 4)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.custom_minimum_size = Vector2(420, 0)
	r.position = Vector2(0, 210)
	result.add_child(r)
	link_lbl.modulate.a = 0.0
	# 右からすべり込む
	result.modulate.a = 0.0
	var ox := result.position.x
	result.position.x = ox + 60
	var t2 := create_tween().set_parallel()
	t2.tween_property(result, "modulate:a", 1.0, 0.3)
	t2.tween_property(result, "position:x", ox, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	help.visible = false
	target_box.visible = false

func game_over() -> void:
	hint("全滅……　R / Enter でやり直す", Color(1, 0.5, 0.5))
	hint_t = 9999.0

func be_down() -> bool:
	return battle.enemies.any(func(e): return is_instance_valid(e) and not e.dead and e.down > 0.0)
