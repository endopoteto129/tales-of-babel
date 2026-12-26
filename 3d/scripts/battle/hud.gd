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
var arte_lbls: Array = []
var ag_pips: Array = []
var hint_lbl: Label
var hint_t := 0.0
var chat_box: Control
var chat_name: Label
var chat_text: Label
var chat_icon: ColorRect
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
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.1, 0.95))
	l.add_theme_constant_override("outline_size", outline)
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

const PW := 230.0   # 仲間欄（1人ぶん）の大きさ
const PH := 40.0

func _build() -> void:
	var D := preload("res://data/battle_data.gd")
	# 仲間パネル（右下）
	for i in roster.size():
		var cid: String = roster[i]
		var c: Dictionary = D.CHARS[cid]
		# すっきりした仲間欄：丸い顔・名前・細いHPとブーストだけ。枠や板は敷かない
		var p := Control.new()
		p.size = Vector2(PW, PH)
		p.anchor_left = 1.0; p.anchor_right = 1.0; p.anchor_top = 1.0; p.anchor_bottom = 1.0
		p.position = Vector2(-PW - 24, -PH - 22 - (roster.size() - 1 - i) * (PH + 6))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(p)
		var shade := TextureRect.new()   # 右へ濃くなる薄い影（文字を読みやすく）
		var gt := GradientTexture2D.new()
		var gr := Gradient.new()
		gr.set_color(0, Color(0.02, 0.03, 0.08, 0.0)); gr.set_color(1, Color(0.02, 0.03, 0.08, 0.3))
		gt.gradient = gr; gt.width = 64; gt.height = 4
		shade.texture = gt
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.position = Vector2(-30, 4); shade.size = Vector2(PW + 54, PH - 8)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(shade)
		var key := _lbl(str(i + 1), 14, Color(1, 1, 1, 0.6), 5)
		key.position = Vector2(-16, 12)
		key.pivot_offset = Vector2(6, 10)
		p.add_child(key)
		var pp := "res://assets/ui/portraits/%s.png" % cid
		if ResourceLoader.exists(pp):
			var ring := Panel.new()   # 顔のまわりのキャラ色の細い輪
			var rs := StyleBoxFlat.new()
			rs.bg_color = Color(0.04, 0.05, 0.12, 0.85)
			rs.set_corner_radius_all(20); rs.set_border_width_all(2); rs.border_color = c.color
			ring.add_theme_stylebox_override("panel", rs)
			ring.position = Vector2(0, 0); ring.size = Vector2(40, 40)
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_child(ring)
			var face := TextureRect.new()
			face.texture = load(pp)
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			face.position = Vector2(2, 2)
			face.size = Vector2(36, 36)
			var cm := ShaderMaterial.new()
			cm.shader = preload("res://shaders/ui_circle.gdshader")
			face.material = cm
			face.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ring.add_child(face)
		var nm := _lbl(c.name, 15, Color.WHITE, 5)
		nm.position = Vector2(48, 0)
		p.add_child(nm)
		var hpn := _lbl("", 14, Color(1, 1, 1, 0.9), 5)
		hpn.position = Vector2(PW - 110, 2)
		hpn.custom_minimum_size = Vector2(110, 0)
		hpn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		p.add_child(hpn)
		var hb := _slim_bar(C_CREAM, PW - 48, 4)
		hb.position = Vector2(48, 24)
		p.add_child(hb)
		var bb := _slim_bar(c.color, PW - 48, 2)
		bb.position = Vector2(48, 31)
		p.add_child(bb)
		var agb := _slim_bar(Color(1.0, 0.86, 0.5), 0, 0)
		agb.visible = false
		p.add_child(agb)
		var ready := _lbl("", 12, c.color.lerp(Color.WHITE, 0.5), 4)
		ready.position = Vector2(-130, 12)
		ready.custom_minimum_size = Vector2(110, 0)
		ready.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		p.add_child(ready)
		panels[cid] = {"panel": p, "hp": hb, "hpn": hpn, "boost": bb, "ag": agb, "ready": ready, "name": nm, "key": key, "was_ready": false}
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
	var agl := _lbl("AG", 15, Color(1.0, 0.88, 0.55), 5)
	agl.custom_minimum_size = Vector2(26, 0)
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
	target_box.position = Vector2(-260, 22)
	target_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(target_box)
	# 敵の名前とゲージを、紺の斜め帯＋金の細枠に載せる（モックアップのボス欄）
	# 敵：名前と細いHP・ブレイクの2本だけ（板や枠は敷かない）
	target_name = _lbl("", 18, Color(1, 0.95, 0.88), 6)
	target_name.custom_minimum_size = Vector2(520, 0)
	target_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_box.add_child(target_name)
	target_bar = _slim_bar(C_CRIMSON.lightened(0.1), 520, 5)
	target_bar.position = Vector2(0, 30)
	target_box.add_child(target_bar)
	target_armor = _slim_bar(C_GOLD, 520, 3)
	target_armor.position = Vector2(0, 38)
	target_box.add_child(target_armor)
	var bl := Label.new()
	bl.name = "armor_lbl"
	bl.visible = false
	target_box.add_child(bl)
	# コンボ（左）
	# コンボ数：モックアップどおり右側に、金の大きな数字を深紅の縁取りで
	combo_lbl = _lbl("", 40, Color(1.0, 0.88, 0.5), 10)
	combo_lbl.add_theme_color_override("font_outline_color", Color(0.4, 0.05, 0.08))
	combo_lbl.anchor_left = 1.0; combo_lbl.anchor_right = 1.0
	combo_lbl.position = Vector2(-290, 200)
	combo_lbl.custom_minimum_size = Vector2(260, 0)
	combo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(combo_lbl)
	combo_dmg_lbl = _lbl("", 18, Color(1, 1, 1, 0.9), 5)
	combo_dmg_lbl.anchor_left = 1.0; combo_dmg_lbl.anchor_right = 1.0
	combo_dmg_lbl.position = Vector2(-290, 254)
	combo_dmg_lbl.custom_minimum_size = Vector2(260, 0)
	combo_dmg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(combo_dmg_lbl)
	# 掛け合い（左上）
	chat_box = Panel.new()
	var cbs := StyleBoxFlat.new()
	cbs.bg_color = Color(0.02, 0.03, 0.08, 0.4)
	cbs.set_corner_radius_all(4)
	chat_box.add_theme_stylebox_override("panel", cbs)
	# ボスのHPバーと重ならないよう、その下の段に出す
	chat_box.position = Vector2(24, 108)
	chat_box.size = Vector2(440, 64)
	chat_box.modulate.a = 0.0
	chat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(chat_box)
	chat_icon = ColorRect.new()
	chat_icon.size = Vector2(54, 54)
	chat_icon.position = Vector2(8, 8)
	chat_box.add_child(chat_icon)
	var tex := TextureRect.new()
	tex.name = "face"
	tex.size = Vector2(54, 54)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	chat_icon.add_child(tex)
	chat_name = _lbl("", 16, Color.WHITE, 5)
	chat_name.position = Vector2(72, 4)
	chat_box.add_child(chat_name)
	chat_text = _lbl("", 18, Color.WHITE, 6)
	chat_text.position = Vector2(72, 26)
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
	root.add_child(hint_lbl)
	prompt_lbl = _lbl("", 24, Color(1.0, 0.85, 0.4), 9)
	# 画面下に固定し、黒い帯を敷いてエフェクトの上でも読めるように
	# カメラを寄せたので画面下の中央は操作キャラの体。連携の合図は上（術技名の帯の下）に出す
	prompt_lbl.anchor_left = 0.5; prompt_lbl.anchor_right = 0.5; prompt_lbl.anchor_top = 1.0; prompt_lbl.anchor_bottom = 1.0
	prompt_lbl.offset_left = -300; prompt_lbl.offset_right = 300
	prompt_lbl.offset_top = -114; prompt_lbl.offset_bottom = -112
	prompt_lbl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prompt_lbl.custom_minimum_size = Vector2(600, 0)

	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(prompt_lbl)
	arte_lbl = _lbl("", 24, Color(1, 0.94, 0.85), 8)
	arte_lbl.anchor_left = 0.5; arte_lbl.anchor_right = 0.5
	arte_lbl.position = Vector2(-100, 96)   # 中央より少し右。左上の掛け合いの枠（右端 x≈500）に重ねない
	arte_lbl.custom_minimum_size = Vector2(380, 0)
	arte_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# 術技名：深紅の斜めの帯に金の細線
	var ast := StyleBoxFlat.new()   # 術技名：文字の下に紅の細線だけ
	ast.bg_color = Color(0, 0, 0, 0)
	ast.border_color = Color(0.85, 0.2, 0.25, 0.9); ast.border_width_bottom = 2
	ast.content_margin_bottom = 2
	arte_lbl.add_theme_stylebox_override("normal", ast)
	root.add_child(arte_lbl)
	wave_lbl = _lbl("", 64, Color(1, 0.95, 0.85), 12)
	wave_lbl.anchor_left = 0.5; wave_lbl.anchor_right = 0.5; wave_lbl.anchor_top = 0.5; wave_lbl.anchor_bottom = 0.5
	wave_lbl.position = Vector2(-400, -120)
	wave_lbl.custom_minimum_size = Vector2(800, 0)
	wave_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_lbl.modulate.a = 0.0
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
	break_lbl = _lbl("BREAK!", 72, Color(1.0, 0.88, 0.5), 14)
	break_lbl.add_theme_color_override("font_outline_color", Color(0.35, 0.03, 0.07, 1))
	break_lbl.anchor_left = 0.5; break_lbl.anchor_right = 0.5; break_lbl.anchor_top = 0.5; break_lbl.anchor_bottom = 0.5
	break_lbl.position = Vector2(-400, -250)
	break_lbl.custom_minimum_size = Vector2(800, 0)
	break_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	break_lbl.pivot_offset = Vector2(400, 50)
	break_lbl.modulate.a = 0.0
	root.add_child(break_lbl)
	break_sub = _lbl("", 22, Color.WHITE, 7)
	break_sub.anchor_left = 0.5; break_sub.anchor_right = 0.5; break_sub.anchor_top = 0.5; break_sub.anchor_bottom = 0.5
	break_sub.position = Vector2(-450, -150)
	break_sub.custom_minimum_size = Vector2(900, 0)
	break_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	break_sub.modulate.a = 0.0
	root.add_child(break_sub)
	break_tag = _lbl("", 18, Color(1.0, 0.88, 0.35), 7)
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
		p.hpn.text = "%d / %d" % [f.hp, f.max_hp] if not f.dead else "戦闘不能"
		p.boost.value = f.boost
		var ready: bool = f.boost >= 100.0 and not f.dead and f != battle.ctrl
		var is_next: bool = f == battle._next_alive(battle.ctrl) and f != battle.ctrl
		p.ready.visible = is_next and not prompt_lbl.visible and not link_on and not battle.finished
		p.ready.text = ""   # 交代できる合図は、番号がキャラの色で脈打つことだけで伝える
		p.ready.modulate.a = 0.6 + 0.4 * sin(battle.elapsed * 8.0)
		var pulse: float = 0.5 + 0.5 * sin(battle.elapsed * 9.0)
		p.key.scale = Vector2.ONE * (1.0 + (0.45 * pulse if ready else 0.0))
		p.key.add_theme_color_override("font_color", f.data.color.lerp(Color.WHITE, 0.3) if ready else Color(1, 1, 1, 0.75))
		p.name.add_theme_color_override("font_color", Color.WHITE)
		p.ag.max_value = max(f.ag_max(), 1.0)
		p.ag.value = f.ag
		if ready and not p.was_ready:
			Game.sfx("charge", -8, 1.4)
		p.was_ready = ready
		var sel: bool = f == battle.ctrl
		p.panel.offset_left = lerp(p.panel.offset_left, -PW - 40.0 if sel else -PW - 24.0, 0.25)
		p.panel.offset_right = p.panel.offset_left + PW
		p.panel.modulate = Color(1, 1, 1, 1) if not f.dead else Color(0.6, 0.5, 0.5, 0.8)
		p.name.text = f.disp_name
		# 残り3割を切ったら深紅にして、色だけで危険が分かるように
		(p.hp.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = C_CRIMSON.lightened(0.15) if p.hp.value < p.hp.max_value * 0.3 else C_CREAM
		p.panel.modulate.a = (1.0 if sel else 0.92) * (1.0 if not f.dead else 0.6)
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
		"%s 攻撃%s" % [btn("□"), "（AGをためる）" if full_help else ""],
		"%s 回避%s" % [btn("×"), "（ジャストでAG最大）" if full_help else ""],
		"%s 交代%s　%s 連携" % [btn("R1"), ("（%s）" % nx.disp_name) if nx and nx != c else "", btn("L1")],
	]
	var widths := [420, 300 if full_help else 150, 300 if full_help else 150, 300]
	for k in 4:
		arte_lbls[k].text = lines[k]
		arte_lbls[k].custom_minimum_size.x = widths[k]
		# 操作の一覧はチュートリアルの戦闘だけ出す（ふだんは画面をすっきりさせる）
		arte_lbls[k].visible = battle.tut != null and (k < 3 or battle.party.size() > 1)
	ag_warn = max(0.0, ag_warn - dt)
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
		combo_lbl.text = "%d HITS" % battle.combo
		combo_dmg_lbl.text = "%d DAMAGE" % battle.combo_dmg
		combo_lbl.scale = combo_lbl.scale.lerp(Vector2.ONE, 0.3)
	else:
		combo_lbl.text = ""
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
	break_lbl.modulate.a = clamp(break_t * 2.5, 0.0, 1.0)
	break_sub.modulate.a = break_lbl.modulate.a
	break_lbl.scale = Vector2.ONE * (1.0 + max(0.0, break_t - 1.6) * 1.5)
	# ブレイク中の敵の頭上に札（残り時間つき）
	var be: Node3D = null
	for e in battle.enemies:
		if is_instance_valid(e) and not e.dead and e.armor_broken > 0.0:
			be = e
	break_tag.visible = be != null and not battle.paused_for_cut and not battle.cam.is_position_behind(be.center())
	if break_tag.visible:
		var sp: Vector2 = battle.cam.unproject_position(be.center() + Vector3(0, be.radius + 1.3, 0))
		break_tag.text = "BREAK  %.1f" % be.armor_broken
		break_tag.position = sp - Vector2(120, 20)
		break_tag.position.x = clamp(break_tag.position.x, 10.0, get_viewport().get_visible_rect().size.x - 250.0)
		# 上の体力バーと、左上の掛け合いの枠に重ねない
		break_tag.position.y = max(break_tag.position.y, 190.0 if break_tag.position.x < 480.0 else 100.0)
		break_tag.scale = Vector2.ONE * (1.0 + 0.08 * sin(battle.elapsed * 12.0))
	# 連携交代の受付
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
	if full and not prompt_lbl.visible:
		hint("AG MAX！　△ 連打で術技をつなげ", Color(1.0, 0.9, 0.5))

func break_banner(e: Node3D) -> void:
	break_sub.text = "チャンス！　術技%sで畳みかけろ" % ("と連携" if battle.party.size() > 1 else "")
	break_t = 2.2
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
	chat_icon.color = c.color
	var face: TextureRect = chat_icon.get_node("face")
	face.texture = Game.portrait(cid, "normal")
	chat_name.add_theme_color_override("font_color", c.color.lerp(Color.WHITE, 0.45))
	chat_t = 1.9
	Game.sfx("chat", -14)

func arte_name(f: Node, nm: String, col: Color) -> void:
	if f != battle.ctrl:
		return
	arte_lbl.text = nm
	arte_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
	arte_t = 0.9

func wave_banner(text: String) -> void:
	wave_lbl.text = text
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
	var l := _lbl(nm, 40, Color.WHITE, 10)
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
	var l := _lbl(nm, 58, Color(1, 0.92, 0.6), 14)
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

func strike_end() -> void:
	_hud_visible(true)
	var tw := create_tween()
	tw.tween_method(_set_letterbox, 86.0, 0.0, 0.3)
	var l := root.get_node_or_null("strike_name")
	if l:
		var t2 := create_tween()
		t2.tween_interval(0.6)
		t2.tween_property(l, "modulate:a", 0.0, 0.3)
		t2.tween_callback(l.queue_free)

func victory() -> void:
	var tw := create_tween()
	# 帯は細め（右下の仲間パネルを隠さない）。操作説明・AG・コンボ数は消して勝利画面だけにする
	tw.tween_method(_set_letterbox, 0.0, 22.0, 0.4)
	var fade: Array = arte_lbls + [combo_lbl, combo_dmg_lbl, hint_lbl, prompt_lbl]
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
	var t := _lbl("VICTORY", 60, Color(1, 0.92, 0.72), 12)
	t.add_theme_color_override("font_outline_color", Color(0.3, 0.03, 0.06, 1))
	t.custom_minimum_size = Vector2(420, 0)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	result.add_child(t)
	var dv := TextureRect.new()
	dv.texture = load("res://assets/ui/frame/divider_tower.png")
	dv.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dv.size = Vector2(312, 54) * 0.9
	dv.position = Vector2(420 - 312 * 0.9, 80)
	dv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.add_child(dv)
	var s: Dictionary = battle.stats
	var body := _lbl("戦闘時間　%d秒　　最大コンボ　%d HITS" % [int(battle.elapsed), battle.max_combo], 20, Color.WHITE, 6)
	body.custom_minimum_size = Vector2(420, 0)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	body.position = Vector2(0, 136)
	result.add_child(body)
	var r := _lbl("× / ○ / Enter：つづける", 14, Color(1, 1, 1, 0.7), 5)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.custom_minimum_size = Vector2(420, 0)
	r.position = Vector2(0, 172)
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
