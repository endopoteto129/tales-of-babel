# 戦闘の画面表示。左下にHPとOVL、右下に十字キーと仲間、中央上に技名、右上に敵、中央下にショートチャット
class_name Hud
extends CanvasLayer

const NAVY := Color(0.05, 0.07, 0.19, 0.78)
const GOLD := Color(0.94, 0.78, 0.37)
var battle: Node
var root: Control
var hp_bar: ColorRect
var ovl_bar: ColorRect
var ovl_lbl: Label
var _help_t := 0.0
var myst_bar: ColorRect
var myst_lbl: Label
var chips: HBoxContainer
var ehp: Control
var ehp_bar: ColorRect
var ehp_lag: ColorRect
var _lag_of: Node3D
var _lag_wait := 0.0
var _lag_seen := 0.0
var ehp_name: Label
var arte_box: Control
var arte_lbl: Label
var arte_mark: Polygon2D
var boss_box: Control
var boss_name: Label
var boss_bar: ColorRect
var boss_lag: ColorRect
var balls: StopBalls
var item: ItemChip
var ring: ActRing
var _boss_of: Foe
var _boss_wait := 0.0
var _cut: Control
var curse_lbl: Label
var center_lbl: Label
var sub_lbl: Label
var tiles := {}          # 仲間 -> 十字キーの札
var chat_box: Control
var chat_face: TextureRect
var chat_name: Label
var chat_text: Label
var help: Label
var reticle: Label
var _arte_t := 0.0
var _center_t := 0.0
var _faces := {}
var _shader := preload("res://shaders/cutin.gdshader")

func setup(b: Node) -> void:
	battle = b
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	for k in ["ren", "raiga", "lilica", "bram", "sierra"]:
		_faces[k] = load("res://assets/faces/face_%s.webp" % k)
	# 左下：レン
	var pl := _panel(Vector2(28, -112), Vector2(380, 84), Control.PRESET_BOTTOM_LEFT)
	var nm := _label("レン", 22, Color.WHITE, true); nm.position = Vector2(14, 6); pl.add_child(nm)
	chips = HBoxContainer.new(); chips.position = Vector2(84, 10); chips.add_theme_constant_override("separation", 6); pl.add_child(chips)
	ring = ActRing.new(); ring.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); ring.position = Vector2(0, -146); root.add_child(ring)
	item = ItemChip.new(); item.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); item.position = Vector2(28, -172); root.add_child(item)
	hp_bar = _bar(pl, Vector2(14, 44), 340, 9, Color(0.39, 0.77, 0.53))
	ovl_bar = _bar(pl, Vector2(14, 62), 340, 6, GOLD)
	ovl_lbl = _label("OVL", 13, GOLD); var ol := ovl_lbl; ol.position = Vector2(358, 54); pl.add_child(ol)
	myst_bar = _bar(pl, Vector2(14, -14), 340, 7, Color(0.85, 0.22, 0.29))
	myst_lbl = _label("秘奥義", 13, Color(1, 0.55, 0.6)); myst_lbl.position = Vector2(358, -22); pl.add_child(myst_lbl)
	myst_bar.get_parent().visible = false; myst_lbl.visible = false
	# 右上：ねらっている敵
	ehp = _panel(Vector2(-348, 22), Vector2(320, 52), Control.PRESET_TOP_RIGHT)
	ehp_name = _label("", 18, Color.WHITE); ehp_name.position = Vector2(14, 4); ehp.add_child(ehp_name)
	ehp_bar = _bar(ehp, Vector2(14, 34), 288, 7, Color(0.88, 0.28, 0.36))
	ehp_lag = ColorRect.new(); ehp_lag.color = Color(1.0, 0.90, 0.72); ehp_lag.size = Vector2(0, 7)   # 今減った分が白く残って、遅れて縮む
	ehp_bar.get_parent().add_child(ehp_lag); ehp_bar.get_parent().move_child(ehp_lag, 0)
	# 中央上：ボスのHPと、ダウンまでに必要な看破の数
	boss_box = Control.new(); boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP); boss_box.position = Vector2(-270, 14); root.add_child(boss_box)
	var bb := Polygon2D.new(); bb.polygon = PackedVector2Array([Vector2(-60, 0), Vector2(40, 0), Vector2(500, 0), Vector2(600, 0), Vector2(600, 50), Vector2(500, 50), Vector2(40, 50), Vector2(-60, 50)])
	var bn := Color(NAVY, 0.72); var b0 := Color(NAVY, 0.0); bb.vertex_colors = PackedColorArray([b0, bn, bn, b0, b0, bn, bn, b0]); boss_box.add_child(bb)
	boss_name = _label("", 20, Color.WHITE, true); boss_name.size = Vector2(540, 28); boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; boss_box.add_child(boss_name)
	boss_bar = _bar(boss_box, Vector2(0, 33), 540, 9, Color(0.88, 0.28, 0.36))
	boss_lag = ColorRect.new(); boss_lag.color = Color(1.0, 0.90, 0.72); boss_lag.size = Vector2(540, 9)
	boss_bar.get_parent().add_child(boss_lag); boss_bar.get_parent().move_child(boss_lag, 0)
	balls = StopBalls.new(); balls.position = Vector2(270, 60); boss_box.add_child(balls)
	boss_box.visible = false
	# 中央上：技名。両端が消える細い帯に、上下の線2本
	arte_box = Control.new()
	arte_box.set_anchors_preset(Control.PRESET_CENTER_TOP); arte_box.position = Vector2(-200, 118); arte_box.pivot_offset = Vector2(0, 14)
	root.add_child(arte_box)
	for q in [[0.0, 27.0, Color(0.05, 0.07, 0.19, 0.78), 60.0], [0.0, 1.5, Color(1.0, 0.97, 0.88, 0.95), 30.0], [25.5, 1.5, Color(1.0, 0.97, 0.88, 0.95), 30.0]]:
		var ab := Polygon2D.new(); var y0: float = q[0]; var y1: float = q[0] + q[1]; var e: float = q[3]; var cc: Color = q[2]; var c0 := Color(cc, 0.0)
		ab.polygon = PackedVector2Array([Vector2(0, y0), Vector2(e, y0), Vector2(400 - e, y0), Vector2(400, y0), Vector2(400, y1), Vector2(400 - e, y1), Vector2(e, y1), Vector2(0, y1)])
		ab.vertex_colors = PackedColorArray([c0, cc, cc, c0, c0, cc, cc, c0]); arte_box.add_child(ab)
	arte_lbl = _label("", 20, Color.WHITE, true); arte_lbl.position = Vector2(0, 0); arte_lbl.size = Vector2(400, 27); arte_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arte_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; arte_box.add_child(arte_lbl)
	arte_mark = Polygon2D.new(); arte_mark.polygon = PackedVector2Array([Vector2(0, -6), Vector2(6, 0), Vector2(0, 6), Vector2(-6, 0)]); arte_box.add_child(arte_mark)
	arte_box.modulate.a = 0.0
	# 中央の大きな文字
	center_lbl = _label("", 40, Color.WHITE, true)
	center_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP); center_lbl.position = Vector2(-600, 146); center_lbl.size = Vector2(1200, 80)
	center_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(center_lbl)
	sub_lbl = _label("", 22, GOLD)
	sub_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP); sub_lbl.position = Vector2(-600, 202); sub_lbl.size = Vector2(1200, 40)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(sub_lbl)
	_make_tiles()
	_make_chat()
	curse_lbl = _label("呪い：HPが減り続ける", 16, Color(0.80, 1.0, 0.35)); curse_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); curse_lbl.position = Vector2(262, -166); curse_lbl.visible = false; root.add_child(curse_lbl)
	# 右下：操作の手がかり
	help = _label("□攻撃  △看破  ×回避  ○アイテム  R3ロックオン  L3+R3 OVL", 14, Color(0.85, 0.83, 0.78))
	help.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	help.position = Vector2(-760, -34); help.size = Vector2(740, 24)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(help)
	reticle = _label("◆", 26, Color(1, 0.85, 0.4))
	root.add_child(reticle)

# 右下：十字キーの形に並べた仲間の札。借りている仲間は色が付き、看破の出番が来た札は光る
const TILE := Vector2(142, 48)
func _make_tiles() -> void:
	var at := {"up": Vector2(-243, -206), "left": Vector2(-322, -152), "right": Vector2(-164, -152), "down": Vector2(-243, -98)}
	for d in Styles.DIR:
		var who: String = Styles.DIR[d]
		var m: Dictionary = Styles.MATE[who]
		var c := Control.new()
		c.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); c.position = at[d]
		root.add_child(c)
		var glow := Polygon2D.new(); glow.polygon = _slant(TILE + Vector2(8, 8)); glow.position = Vector2(-4, -4); glow.color = Color(1, 1, 1, 0); c.add_child(glow)
		var bg := Polygon2D.new(); bg.polygon = _slant(TILE); c.add_child(bg)
		var face := TextureRect.new(); face.texture = _faces[who]
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		face.position = Vector2(12, 2); face.size = Vector2(44, 44); face.clip_contents = true; c.add_child(face)
		var arrow: String = {"up": "↑", "right": "→", "down": "↓", "left": "←"}[d]
		var l1 := _label("%s %s" % [arrow, Styles.JP[m.style]], 19, Color.WHITE); l1.position = Vector2(62, 0); c.add_child(l1)
		var l2 := _label(m.name, 13, Color(0.9, 0.88, 0.84)); l2.position = Vector2(62, 26); c.add_child(l2)
		tiles[who] = {"root": c, "bg": bg, "glow": glow, "sub": l2, "col": m.col, "name": m.name, "stop": Styles.STOPS[m.style]}

static func _slant(sz: Vector2) -> PackedVector2Array:
	return PackedVector2Array([Vector2(8, 0), Vector2(sz.x, 0), Vector2(sz.x - 8, sz.y), Vector2(0, sz.y)])

func _tick_tiles(r: Ren) -> void:
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 110.0)
	for who in tiles:
		var t: Dictionary = tiles[who]
		t.root.visible = who in battle.unlocked
		var on: bool = who in r.mates or r.ovl_t > 0.0
		t.bg.color = Color(t.col.darkened(0.15), 0.95) if on else NAVY
		var need: String = battle.gimmick_now(t.stop)
		t.glow.color = Color(Styles.STOP_COL[t.stop], 0.35 + 0.65 * pulse) if need != "" else Color(1, 1, 1, 0.75 if on else 0.0)
		t.sub.text = "△ " + need if need != "" else t.name
		t.sub.add_theme_color_override("font_color", Color(1, 0.92, 0.6) if need != "" else Color(0.9, 0.88, 0.84))

# 中央下：ショートチャット
func _make_chat() -> void:
	chat_box = Control.new()
	chat_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); chat_box.position = Vector2(-215, -104)
	root.add_child(chat_box)
	var bg := Polygon2D.new(); bg.polygon = _slant(Vector2(500, 68)); bg.color = NAVY; chat_box.add_child(bg)
	chat_face = TextureRect.new(); chat_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; chat_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	chat_face.position = Vector2(12, -6); chat_face.size = Vector2(74, 72); chat_face.clip_contents = true; chat_box.add_child(chat_face)
	chat_name = _label("", 14, GOLD); chat_name.position = Vector2(98, 4); chat_box.add_child(chat_name)
	chat_text = _label("", 19, Color.WHITE); chat_text.position = Vector2(98, 28); chat_box.add_child(chat_text)
	chat_box.modulate.a = 0.0

func chat_show(who: String, line: String) -> void:
	chat_face.texture = _faces[who]
	chat_name.text = Styles.MATE[who].name if Styles.MATE.has(who) else "レン"
	chat_name.add_theme_color_override("font_color", Styles.MATE[who].col.lightened(0.35) if Styles.MATE.has(who) else GOLD)
	chat_text.text = line
	var tw0 := chat_text.get_theme_font("font").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x   # 長い台詞は、枠に収まるまで字を小さく
	chat_text.add_theme_font_size_override("font_size", clampi(int(19.0 * 372.0 / maxf(tw0, 1.0)), 14, 19))
	chat_box.create_tween().tween_property(chat_box, "modulate:a", 1.0, 0.12)

func chat_hide() -> void:
	chat_box.create_tween().tween_property(chat_box, "modulate:a", 0.0, 0.2)

func _panel(pos: Vector2, size: Vector2, preset: int) -> Control:
	var c := Control.new()
	c.set_anchors_preset(preset)
	c.position = pos
	if preset == Control.PRESET_BOTTOM_LEFT: c.position = Vector2(pos.x, pos.y)
	c.size = size
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x - 14, size.y), Vector2(0, size.y)])
	p.color = NAVY
	c.add_child(p)
	root.add_child(c)
	return c

func _bar(parent: Control, pos: Vector2, w: float, h: float, col: Color) -> ColorRect:
	var bg := ColorRect.new(); bg.color = Color(1, 1, 1, 0.14); bg.position = pos; bg.size = Vector2(w, h)
	parent.add_child(bg)
	var f := ColorRect.new(); f.color = col; f.size = Vector2(w, h)
	bg.add_child(f)
	return f

func _label(t: String, size: int, col: Color, title := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.14))
	l.add_theme_constant_override("outline_size", max(4, size / 5))
	if title: l.add_theme_font_override("font", UiKit.title_font())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _chip(text: String, col: Color, w := 70) -> Control:
	var c := Control.new(); c.custom_minimum_size = Vector2(w, 24)
	var p := Polygon2D.new(); p.polygon = PackedVector2Array([Vector2(8, 0), Vector2(w, 0), Vector2(w - 8, 24), Vector2(0, 24)]); p.color = col
	c.add_child(p)
	var l := _label(text, 15, Color.WHITE); l.size = Vector2(w, 24); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 0)
	c.add_child(l)
	return c

func tick(delta: float) -> void:
	var r: Ren = battle.ren
	hp_bar.size.x = 340.0 * r.hp / Ren.MAX_HP
	var hp_col := Color(0.39, 0.77, 0.53)
	hp_bar.color = Color(0.16, 0.30, 0.10).lerp(Color(0.80, 1.0, 0.35), 0.5 + 0.5 * sin(Time.get_ticks_msec() / 130.0)) if battle.cursed() else hp_col
	curse_lbl.visible = battle.cursed()
	_tick_tiles(r)
	ring.put(1.0 - r.act_cd / Ren.ACT_CD, Styles.act_col(r.style))
	ovl_lbl.visible = r.ovl_ok; ovl_bar.get_parent().visible = r.ovl_ok   # まだ使えない力のゲージは出さない
	_help_t -= delta
	help.modulate.a = clampf(_help_t / 0.5, 0.0, 1.0)
	ovl_bar.size.x = 340.0 * (r.ovl_t / 14.0 if r.ovl_t > 0.0 else r.ovl)
	ovl_bar.color = GOLD.lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() / 80.0)) if r.ovl >= 1.0 and r.ovl_t <= 0.0 else GOLD
	myst_bar.size.x = 340.0 * r.mystic
	var on := r.ovl_t > 0.0
	myst_bar.get_parent().visible = on; myst_lbl.visible = on
	# チップ
	var want := "OVL" if on else str(r.mates)
	if chips.get_meta("k", "") != want:
		chips.set_meta("k", want)
		for c in chips.get_children(): c.queue_free()
		if on:
			chips.add_child(_chip("OVL  4人とリンク", GOLD.darkened(0.1), 170))
		elif r.style == "fist":
			chips.add_child(_chip("素手", Color(0.3, 0.32, 0.45)))
		else:
			for m in r.mates:
				chips.add_child(_chip(Styles.JP[Styles.MATE[m].style], Styles.MATE[m].col))
	# 敵
	var tg: Node3D = battle.target_for(r)
	ehp.visible = tg != null and not tg.d.get("boss", false)
	_tick_boss()
	reticle.visible = false
	if tg:
		var f := tg as Foe
		ehp_name.text = f.d.name + ("　バリア" if f.barrier else "")
		var w := 288.0 * f.hp / f.max_hp
		if _lag_of != f: _lag_of = f; ehp_lag.size.x = w; _lag_seen = w
		if w < _lag_seen - 0.5: _lag_wait = 0.45
		_lag_seen = w; ehp_bar.size.x = w
		var dt := get_process_delta_time(); _lag_wait -= dt
		if _lag_wait <= 0.0: ehp_lag.size.x = move_toward(ehp_lag.size.x, w, 220.0 * dt)
		ehp_lag.size.x = maxf(ehp_lag.size.x, w)
		if battle.lock == f:
			var p: Vector2 = battle.cam.unproject_position(f.center() + Vector3(0, f.size * (0.3 if f.d.get("boss", false) else 1.3), 0))
			reticle.visible = not battle.cam.is_position_behind(f.center())
			reticle.position = p - Vector2(10, 20)
	_arte_t -= delta
	arte_box.modulate.a = clampf(_arte_t / 0.25, 0.0, 1.0)
	_center_t -= delta
	center_lbl.modulate.a = clampf(_center_t / 0.3, 0.0, 1.0)
	sub_lbl.modulate.a = center_lbl.modulate.a

func _tick_boss() -> void:
	var b: Foe = null
	for f: Foe in battle.alive_foes():
		if f.d.get("boss", false): b = f
	boss_box.visible = b != null
	if b == null: _boss_of = null; return
	var w := 540.0 * b.hp / b.max_hp
	if _boss_of != b: _boss_of = b; boss_lag.size.x = w; boss_bar.size.x = w
	boss_name.text = b.d.name + ("　バリア" if b.barrier else "")
	if w < boss_bar.size.x - 0.5: _boss_wait = 0.45
	boss_bar.size.x = w
	var dt := get_process_delta_time(); _boss_wait -= dt
	if _boss_wait <= 0.0: boss_lag.size.x = move_toward(boss_lag.size.x, w, 400.0 * dt)
	boss_lag.size.x = maxf(boss_lag.size.x, w)
	balls.put(b.need, b.d.get("stops", 0))

func arte(n: String, col := Color.WHITE) -> void:
	arte_lbl.text = n
	arte_lbl.add_theme_color_override("font_color", col.lightened(0.45))
	arte_mark.color = GOLD if col == Color.WHITE else col.lightened(0.2)
	arte_mark.position = Vector2(200 - arte_lbl.get_theme_font("font").get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x * 0.5 - 17, 13.5)
	_arte_t = 1.1
	var tw := arte_box.create_tween()
	arte_box.scale = Vector2(1.0, 0.3)
	tw.tween_property(arte_box, "scale", Vector2.ONE, 0.1).set_ease(Tween.EASE_OUT)

func big_word(w: String, sub := "", col := Color.WHITE) -> void:
	center_lbl.text = w
	center_lbl.add_theme_color_override("font_color", col)
	sub_lbl.text = sub
	_center_t = 1.3
	center_lbl.scale = Vector2.ONE * 1.3
	center_lbl.pivot_offset = center_lbl.size / 2
	var tw := center_lbl.create_tween()
	tw.tween_property(center_lbl, "scale", Vector2.ONE, 0.15)

func notify(w: String, col := Color.WHITE) -> void:
	big_word(w, "", col)

func gimmick(n: String, tip: String, col: Color) -> void:
	# 最初の5つの波だけ、止め方を添える
	big_word(n, tip if battle.wave < 5 else "", col)

# カットイン：[[仲間, 台詞], ...]。1人は大きく、2人は上下、4人は横並び
# quick=true はスタイル切り替え用。画面を暗くせず、右に小さく出す
func cutin(list: Array, dur := 0.9, quick := false) -> void:
	var n := list.size()
	var vp := root.get_viewport_rect().size
	if is_instance_valid(_cut): _cut.queue_free()   # 前のカットインと重ねない
	var layer_c := Control.new()
	_cut = layer_c
	layer_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer_c.process_mode = Node.PROCESS_MODE_ALWAYS   # 画面を止めている間も動かす
	root.add_child(layer_c)
	var dim := ColorRect.new(); dim.color = Color(0.03, 0.04, 0.12, 0.35); dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.visible = not quick
	layer_c.add_child(dim)
	for i in n:
		var who: String = list[i][0]
		var line: String = list[i][1]
		var w: float; var h: float; var pos: Vector2
		if quick: w = 320; h = 136; pos = Vector2(vp.x - 344, 96)
		elif n == 1: w = 640; h = 260; pos = Vector2(vp.x * 0.5 - 320, vp.y * 0.24)
		elif n == 2: w = 540; h = 210; pos = Vector2(vp.x * 0.5 - 500 + i * 420, vp.y * 0.16 + i * 230)
		else: w = 250; h = 330; pos = Vector2(vp.x * 0.5 - 2.0 * 262 + i * 262, vp.y * 0.2)
		var tr := TextureRect.new()
		tr.texture = _faces[who]
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE   # これがないと顔絵の元の大きさより小さくできない
		tr.size = Vector2(w, h)
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		var m := ShaderMaterial.new(); m.shader = _shader
		m.set_shader_parameter("face", _faces[who])
		m.set_shader_parameter("band", Styles.MATE[who].col if Styles.MATE.has(who) else GOLD)
		m.set_shader_parameter("panel_aspect", w / h)
		var tex: Texture2D = _faces[who]
		m.set_shader_parameter("face_aspect", float(tex.get_width()) / tex.get_height())
		m.set_shader_parameter("face_h", minf(1.12, (w / h) / (float(tex.get_width()) / tex.get_height()) * 0.98))
		m.set_shader_parameter("face_x", 0.5 if n == 4 else 0.36)
		m.set_shader_parameter("skew", 0.12 if n == 4 else 0.16)
		tr.material = m
		layer_c.add_child(tr)
		var nm := _label(Styles.MATE[who].name if Styles.MATE.has(who) else "レン", 34 if n < 4 else 28, Color.WHITE, true)
		nm.position = Vector2(w - 190, h - 54) if n < 4 else Vector2(20, h - 46)
		nm.size = Vector2(160, 46) if n < 4 else Vector2(w - 40, 46)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if n < 4 else HORIZONTAL_ALIGNMENT_CENTER
		tr.add_child(nm)
		if line != "":
			var ll := _label(line, 24, GOLD if n == 1 else Color.WHITE)
			if n == 1: ll.position = Vector2(40, h + 8)
			else: ll.position = Vector2(w * 0.5, 14)
			ll.size = Vector2(w * 0.5 - 30, 30)
			if n == 2: ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			tr.add_child(ll)
		var from := pos + Vector2((-vp.x if (i % 2 == 0 and not quick) else vp.x) * 0.6, 0)
		tr.position = from
		var tw := tr.create_tween()
		tw.tween_interval(i * 0.05)
		tw.tween_property(tr, "position", pos, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.parallel().tween_method(func(v): m.set_shader_parameter("t", v), 0.0, dur, dur + 0.2)
	var tw2 := layer_c.create_tween()
	tw2.tween_interval(dur)
	tw2.tween_property(layer_c, "modulate:a", 0.0, 0.18)
	tw2.tween_callback(layer_c.queue_free)

func wave_banner(n: int, total: int, title: String, hint: String) -> void:
	big_word("WAVE %d / %d　%s" % [n, total, title], hint, GOLD)
	_center_t = 3.6

# 1章では「WAVE」を出さず、場面の題だけを短く見せる
func story_banner(title: String, hint: String) -> void:
	big_word(title, hint, GOLD)
	_center_t = 3.0

# 操作の手がかりは戦いの始めだけ。いま使える操作だけを書く
func show_help() -> void:
	var t := "□攻撃"
	if not battle.unlocked.is_empty(): t += "  △看破"
	t += "  ×回避  ○アイテム（押しながら左右で持ち替え）  R3ロックオン"
	if battle.ren.ovl_ok: t += "  L3+R3 OVL"
	help.text = t
	_help_t = 12.0

func ovl_start() -> void:
	big_word("OVER LINK", "4人とリンク！ □で超強力ラッシュ", GOLD)

func ovl_end() -> void:
	pass

func mystic_title() -> void:
	big_word("秘奥義", "秘奥義ゲージMAX", Color(1, 0.55, 0.6))

func chant_lines(lines: Array) -> void:
	for i in lines.size():
		var l := _label(lines[i], 40, Color.WHITE, true)
		l.set_anchors_preset(Control.PRESET_CENTER_TOP)
		l.position = Vector2(-600, 120 + i * 60); l.size = Vector2(1200, 60)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.modulate.a = 0.0
		root.add_child(l)
		var tw := l.create_tween()
		tw.tween_interval(i * 0.85)
		tw.tween_property(l, "modulate:a", 1.0, 0.25)
		tw.tween_interval((lines.size() - i) * 0.85 + 0.2)
		tw.tween_property(l, "modulate:a", 0.0, 0.2)
		tw.tween_callback(l.queue_free)

func mystic_name(n: String, col: Color) -> void:
	big_word(n, "", col.lightened(0.4))
	center_lbl.add_theme_font_size_override("font_size", 72)
	get_tree().create_timer(1.4).timeout.connect(func(): center_lbl.add_theme_font_size_override("font_size", 46))

# 場面の間は、戦いの表示を隠す
var _hid := []
func quiet(on: bool) -> void:
	for c in _hid: if is_instance_valid(c): c.modulate.a = 1.0
	_hid.clear()
	if on:
		_help_t = 0.0; help.modulate.a = 0.0
		for c in [hp_bar.get_parent().get_parent(), ehp, boss_box, item, ring] + tiles.values().map(func(t): return t.root):
			if c is CanvasItem and c != root: c.modulate.a = 0.0; _hid.append(c)

# 体験版の結果。右に3つだけ
func finish(sec: float, hits: int, stops: int) -> void:
	var b := Control.new(); b.set_anchors_preset(Control.PRESET_CENTER_RIGHT); b.position = Vector2(-500, -190); root.add_child(b)
	var bg := Polygon2D.new(); bg.polygon = _slant(Vector2(440, 336)); bg.color = NAVY; b.add_child(bg)
	var t := _label("体験版クリア", 40, GOLD, true); t.position = Vector2(58, 24); b.add_child(t)
	var ln := ColorRect.new(); ln.color = GOLD; ln.position = Vector2(58, 84); ln.size = Vector2(326, 2); b.add_child(ln)
	var rows := [["かかった時間", "%d:%02d" % [int(sec) / 60, int(sec) % 60]], ["看破した回数", str(stops)], ["受けた攻撃", str(hits)]]
	for i in 3:
		var a := _label(rows[i][0], 20, Color(0.86, 0.86, 0.95)); a.position = Vector2(58, 110 + i * 52); b.add_child(a)
		var v := _label(rows[i][1], 30, Color.WHITE, true); v.position = Vector2(200, 100 + i * 52); v.size = Vector2(184, 40); v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; b.add_child(v)
	var e := _label("遊んでくれてありがとう。Esc か OPTIONS で戻る", 15, Color(0.86, 0.86, 0.95)); e.position = Vector2(58, 284); b.add_child(e)
	var x := b.position.x; b.modulate.a = 0.0
	await get_tree().process_frame
	x = b.position.x; b.position.x = x + 60
	var tw := b.create_tween().set_parallel(); tw.tween_property(b, "modulate:a", 1.0, 0.35); tw.tween_property(b, "position:x", x, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
