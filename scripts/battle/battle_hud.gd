# 戦闘HUD（パーティ状態・敵HP・コンボ・絆ゲージ・リザルト・ポーズメニュー）
extends Control

var battle: Node
var banner: Label
var arte_label: Label
var arte_t := 0.0
var warn_label: Label
var warn_t := 0.0
var warn_layer: Control   # ボスの大技の予告アイコン。吹き出しより手前に描く
var combo_label: Label
var combo_sub: Label
var results: Control
var pause_menu: Control
var t := 0.0
var shatter_t := 0.0   # OVLに入った瞬間の、ガラスが割れる演出
var _shards: Array = []
var link_full_t := 0.0
var myst_flash_t := 0.0
var just_rel_t := 0.0
# カットインは攻撃・ジャンプ・決定で飛ばせる。同じものの2回目以降は短縮版
var cut_active := false
var cut_skip := false
var skip_hint: Label
var cut_t := 0.0
var seen_cuts: Dictionary = {}


static func officer_of(eid: String) -> String:
	match eid:
		"boss_nene":
			return "nene"
		"boss_val":
			return "val"
		"boss_zone":
			return "zone"
		"boss_shasta":
			return "shasta"
	return ""


func build() -> void:
	UI.full(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner = UI.outlined(UI.label("", 54, Color.WHITE, true), 10)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.position = Vector2(0, 250)
	banner.size = Vector2(1280, 80)
	banner.modulate.a = 0.0
	add_child(banner)
	arte_label = UI.outlined(UI.label("", 30, Color(1, 0.95, 0.8), true), 8)
	arte_label.position = Vector2(0, 92)
	arte_label.size = Vector2(1280, 50)
	arte_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(arte_label)
	warn_layer = Control.new()
	warn_layer.size = Vector2(1280, 720)
	warn_layer.z_index = 10
	warn_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warn_layer.draw.connect(func() -> void: _draw_warning(warn_layer))
	add_child(warn_layer)
	warn_label = UI.outlined(UI.label("", 30, Color(1, 0.4, 0.35), true), 8)
	warn_label.position = Vector2(0, 150)
	warn_label.size = Vector2(1280, 50)
	warn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(warn_label)
	combo_label = UI.outlined(UI.label("", 46, Color(1, 0.85, 0.3), true), 8)
	combo_label.add_theme_font_override("font", UI.font_head())
	combo_label.position = Vector2(1000, 180)
	combo_label.size = Vector2(260, 60)
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(combo_label)
	combo_sub = UI.outlined(UI.label("", 18, Color(1, 1, 1), false), 5)
	combo_sub.position = Vector2(1000, 236)
	combo_sub.size = Vector2(260, 30)
	combo_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(combo_sub)
	skip_hint = UI.outlined(UI.label("", 16, Color(1, 1, 1, 0.8)), 4)
	skip_hint.position = Vector2(1100, 680)
	skip_hint.size = Vector2(160, 24)
	skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip_hint.z_index = 100
	skip_hint.visible = false
	add_child(skip_hint)


func _process(delta: float) -> void:
	t += delta
	cut_t += delta
	shatter_t = maxf(0.0, shatter_t - delta)
	# 演出を飛ばせるのはメニューボタンだけ。攻撃ボタンを連打していても飛ばない
	if cut_active and not cut_skip and cut_t > 0.3:
		if Input.is_action_just_pressed("pause"):
			cut_skip = true
	if skip_hint:
		skip_hint.visible = cut_active and not cut_skip and cut_t > 0.3
		if skip_hint.visible:
			skip_hint.text = Game.btn("pause") + " スキップ"
	if warn_layer:
		warn_layer.queue_redraw()
	if arte_t > 0.0:
		arte_t -= delta
		if arte_t <= 0.0:
			create_tween().tween_property(arte_label, "modulate:a", 0.0, 0.25)
	if warn_t > 0.0:
		warn_t -= delta
		warn_label.modulate.a = 0.6 + sin(t * 14.0) * 0.4
		if warn_t <= 0.0:
			warn_label.modulate.a = 0.0
	if battle.combo_hits >= 2:
		combo_label.text = "%d HITS" % battle.combo_hits
		combo_sub.text = "%d DAMAGE" % battle.combo_dmg
		combo_label.modulate.a = 1.0
		combo_sub.modulate.a = 1.0
		combo_label.scale = Vector2.ONE
	elif combo_label.modulate.a > 0.0 and battle.combo_hits == 0:
		combo_label.modulate.a = max(0.0, combo_label.modulate.a - delta * 1.5)
		combo_sub.modulate.a = combo_label.modulate.a
	if battle.link >= battle.LINK_STOCK:
		link_full_t += delta
	myst_flash_t = maxf(0.0, myst_flash_t - delta)
	myres_t = maxf(0.0, myres_t - delta)
	combo_label.visible = myres_t <= 0.0
	combo_sub.visible = myres_t <= 0.0
	just_rel_t = maxf(0.0, just_rel_t - delta)


func _draw() -> void:
	# 画面フラッシュ
	if battle.flash_col.a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), battle.flash_col)
	if battle.ovl_t > 0.0:
		_draw_ovl_frame()
	if battle.just_slow or just_rel_t > 0.0:
		_draw_just_slow()
	if shatter_t > 0.0:
		_draw_shatter()
	_draw_party()
	_draw_enemies()
	_draw_offscreen()
	if myres_t > 0.0:
		_draw_mystic_result()
	_draw_link()
	_draw_ovl_gauge()
	if battle.ovl_t > 0.0 and not battle.frozen:
		_draw_myst()
	_draw_finish_prompt()
	if battle.combo_tut >= 0:
		_draw_combo_tut()
	_draw_buffs()
	if battle.law:
		var ly: float = 16.0 if not battle.enemies.any(func(e) -> bool: return e.data.get("boss", false)) else 92.0
		battle.law.draw_hud(self, Vector2(1034, ly), t)
	if battle.started and not battle.ended and not Game.touch_mode:
		# 絆技・OVLは物語で解放されるまで出さない
		var hint = "WASD:移動  J:攻撃  U長押し→J:術技  Space:ジャンプ  U:ガード(+方向で回避)  Tab:ターゲット"
		if Game.pad_mode:
			hint = "□:攻撃  L1長押し→□:術技  ×:ジャンプ  L1:ガード(+スティックで回避)  右スティック:ターゲット"
		if battle.party.size() > 1:
			hint += "  十字キー:仲間スキル(上でレン)" if Game.pad_mode else "  1〜4:仲間スキル(1でレン)"
		if battle.link_unlocked():
			hint += "  LT:共鳴秘技" if Game.pad_mode else "  E:共鳴秘技"
		if battle.ovl_unlocked():
			hint += "  L3:オーバーリミッツ" if Game.pad_mode else "  R:オーバーリミッツ"
		hint += "  START:メニュー" if Game.pad_mode else "  Esc:メニュー"
		# 操作の案内は戦闘の始めだけ帯に乗せて出し、少しすると消える（メニューの「操作説明」で読める）
		var ha: float = clamp(1.0 - (t - 6.0) / 1.5, 0.0, 1.0)
		if ha > 0.0:
			var hw: float = UI.FONT.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 60.0
			draw_texture_rect(UI.tex("ribbon.png"), Rect2(0, 590, max(hw, 400.0), 26), false, Color(1, 1, 1, ha))
			draw_string_outline(UI.FONT, Vector2(30, 609), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 3, Color(0, 0, 0, 0.6 * ha))
			draw_string(UI.FONT, Vector2(30, 609), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.85 * ha))


# 仲間のパネル：顔・名前・Lv・HP/TP。操作中は金の枠、HP が少ないと赤い枠
var faces: Dictionary = {}
var _sb_card: StyleBox
var _sb_card_on: StyleBox
var _sb_card_low: StyleBox
var _sb_bar: StyleBox
var _sb_plate: StyleBox


func _styles() -> void:
	if _sb_card:
		return
	_sb_card = UI.frame("panel_card.png", 20, Vector4.ZERO)
	_sb_card_on = UI.frame("panel_card_on.png", 20, Vector4.ZERO)
	_sb_card_low = UI.frame("panel_card_low.png", 20, Vector4.ZERO)
	_sb_bar = UI.frame("bar_frame.png", 6, Vector4.ZERO)
	_sb_plate = UI.frame("plate.png", 24, Vector4.ZERO)
	(_sb_plate as StyleBoxTexture).texture_margin_top = 12
	(_sb_plate as StyleBoxTexture).texture_margin_bottom = 12


# 敵の誰かが、この仲間のスキルで止められる技を溜めていて、仲間のスキルが使えるか
func _counter_wanted(cid: String) -> bool:
	if battle.skill_ready_in(cid) > 0.0:
		return false
	for e in battle.enemies:
		if not e.alive() or e.state != "act" or e.act_t >= e.act.get("startup", 0.0):
			continue
		var kind: String = DB.AllySkills.counter_of(e.act)
		if kind != "" and DB.AllySkills.owner_of(kind) == cid:
			return true
	return false


func _party_rect(i: int) -> Rect2:
	return Rect2(8 + i * 318, 618, 310, 98)


func _sync_faces() -> void:
	for i in range(battle.party.size()):
		var f: Fighter = battle.party[i]
		var fc: Portrait = faces.get(f, null)
		if fc == null:
			var clip := Control.new()
			clip.clip_contents = true
			clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(clip)
			move_child(clip, 0)
			fc = Portrait.new()
			fc.face = true
			fc.setup(f.cid, "normal")
			fc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			clip.add_child(fc)
			faces[f] = fc
		var r := _party_rect(i)
		var clip2: Control = fc.get_parent()
		clip2.position = r.position + Vector2(10, 10)
		clip2.size = Vector2(78, 78)
		fc.position = Vector2.ZERO
		fc.size = Vector2(78, 78)
		fc.modulate = Color(1, 1, 1) if f.alive() else Color(0.45, 0.4, 0.45)


func _gauge(r: Rect2, ratio: float, col: Color) -> void:
	_sb_bar.draw(get_canvas_item(), r)
	var inner := Rect2(r.position + Vector2(4, 4), r.size - Vector2(8, 8))
	var w: float = inner.size.x * clamp(ratio, 0.0, 1.0)
	if w > 0.0:
		draw_rect(Rect2(inner.position, Vector2(w, inner.size.y)), col.darkened(0.2))
		draw_rect(Rect2(inner.position, Vector2(w, max(1.0, inner.size.y * 0.4))), col.lightened(0.25))


var skill_layer: Control


func _draw_party() -> void:
	_styles()
	_sync_faces()
	# 十字キーの印と準備中の扇は、顔（子ノード）より上に描く
	if skill_layer == null:
		skill_layer = Control.new()
		skill_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		skill_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		skill_layer.z_index = 5
		skill_layer.draw.connect(func() -> void:
			for i in range(battle.party.size()):
				_draw_skill_badge(battle.party[i], _party_rect(i)))
		add_child(skill_layer)
	skill_layer.queue_redraw()
	var n: int = battle.party.size()
	for i in range(n):
		var f: Fighter = battle.party[i]
		var r := _party_rect(i)
		var hp_r: float = f.hp_ratio()
		var sb: StyleBox = _sb_card_on if f.is_player else (_sb_card_low if (hp_r <= 0.25 or not f.alive()) else _sb_card)
		sb.draw(get_canvas_item(), r)
		var x0: float = r.position.x + 98
		var nc: Color = Color.WHITE if f.alive() else Color(0.6, 0.6, 0.6)
		draw_string_outline(UI.font_head(), Vector2(x0, r.position.y + 30), f.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 4, Color(0, 0, 0, 0.6))
		draw_string(UI.font_head(), Vector2(x0, r.position.y + 30), f.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, nc)
		var lv: int = Game.member(f.cid).get("level", 1)
		draw_string(UI.FONT, Vector2(r.end.x - 74, r.position.y + 29), "Lv.%d" % lv, HORIZONTAL_ALIGNMENT_RIGHT, 60, 14, Color(0.85, 0.82, 0.7))
		var hpc = Color(0.35, 0.85, 0.45) if hp_r > 0.5 else (Color(1.0, 0.78, 0.3) if hp_r > 0.25 else Color(1.0, 0.32, 0.3))
		var tc := Color(1, 0.45, 0.4) if hp_r <= 0.25 else Color.WHITE
		draw_string(UI.FONT_BOLD, Vector2(x0, r.position.y + 54), "HP", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 0.82, 0.7))
		draw_string_outline(UI.FONT_BOLD, Vector2(x0 + 26, r.position.y + 54), "%d / %d" % [int(f.hp), int(f.max_hp)], HORIZONTAL_ALIGNMENT_RIGHT, r.end.x - x0 - 42, 17, 3, Color(0, 0, 0, 0.6))
		draw_string(UI.FONT_BOLD, Vector2(x0 + 26, r.position.y + 54), "%d / %d" % [int(f.hp), int(f.max_hp)], HORIZONTAL_ALIGNMENT_RIGHT, r.end.x - x0 - 42, 17, tc)
		_gauge(Rect2(x0 - 2, r.position.y + 58, r.end.x - x0 - 12, 14), hp_r, hpc)
		# TPは廃止。操作中のキャラだけ、ガードためで何連まで術技をつなげられるかを玉で見せる
		if f.is_player and f.alive():
			draw_string(UI.FONT_BOLD, Vector2(x0, r.position.y + 87), "ため", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 0.82, 0.7))
			var cm: int = f.charge_max()
			var cs: int = f.charge_stage() if (f.state == "guard" or f.charge_keep_t > 0.0) else 0
			if f.in_just_window():
				cs = cm
			for ci in range(cm):
				var cc := Vector2(x0 + 44 + ci * 15, r.position.y + 82)
				draw_circle(cc, 6.0, Color(0, 0, 0, 0.55))
				if ci < cs:
					draw_circle(cc, 4.5, Color(1.0, 0.85, 0.35) if f.in_just_window() else Color(0.55, 0.9, 1.0))
				else:
					draw_arc(cc, 4.5, 0, TAU, 12, Color(0.55, 0.9, 1.0, 0.35), 1.5)
		# この仲間のスキルで止められる敵の技が来ている：枠を仲間の色で点滅させ、ボタンを見せる
		if f.alive() and not f.is_player and _counter_wanted(f.cid):
			var cp: float = 0.55 + sin(t * 18.0) * 0.45
			var cc := Color(1.0, 0.82, 0.25)
			draw_rect(r.grow(2), Color(cc.r, cc.g, cc.b, cp), false, 5.0)
			draw_rect(r, Color(cc.r, cc.g, cc.b, 0.12 * cp))
			var d: String = battle.skill_dir_of(f.cid)
			var lab: String = "%s 止める！" % Game.btn("skill_" + d)
			draw_string_outline(UI.FONT_BOLD, r.position + Vector2(8, -10), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color(0, 0, 0, 0.85))
			draw_string(UI.FONT_BOLD, r.position + Vector2(8, -10), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(cc.r, cc.g, cc.b, 0.7 + cp * 0.3))
		# 状態（顔の上に重ねる）
		var st := ""
		var sc := Color.WHITE
		if not f.alive():
			st = "戦闘不能"
			sc = Color(1, 0.45, 0.45)
		elif f.state == "cast":
			st = "詠唱中"
			sc = Color(0.75, 0.9, 1.0)
		if st != "":
			# 顔は上に重なる子ノードなので、状態は Lv の左に出す
			draw_string_outline(UI.FONT_BOLD, Vector2(r.end.x - 160, r.position.y + 29), st, HORIZONTAL_ALIGNMENT_RIGHT, 80, 14, 4, Color(0, 0, 0, 0.7))
			draw_string(UI.FONT_BOLD, Vector2(r.end.x - 160, r.position.y + 29), st, HORIZONTAL_ALIGNMENT_RIGHT, 80, 14, sc)
		if f.buffs.size() > 0:
			draw_string(UI.FONT_BOLD, Vector2(r.end.x - 76, r.position.y + 29), "▲", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.6, 0.9, 1.0))


const DIR_GLYPH := {"up": "↑", "left": "←", "right": "→", "down": "↓"}


# 顔の左上：十字キーのどこで呼べるか。スキルの準備中は顔に暗い扇、使えるときは光る
func _draw_skill_badge(f: Fighter, r: Rect2) -> void:
	if battle.party.size() < 2:
		return
	var d: String = battle.skill_dir_of(f.cid)
	if d == "":
		return
	var c := r.position + Vector2(18, 18)
	var wait: float = battle.skill_ready_in(f.cid) if d != "up" else 0.0
	var face := Rect2(r.position + Vector2(8, 8), Vector2(82, 82))
	if wait > 0.0 and f.alive():
		var k: float = wait / DB.AllySkills.CD
		var pts := PackedVector2Array([face.get_center()])
		for i in range(25):
			var a: float = -PI / 2.0 + TAU * k * i / 24.0
			pts.append(face.get_center() + Vector2(cos(a), sin(a)) * 60.0)
		var clip := PackedVector2Array()
		for p in pts:
			clip.append(Vector2(clampf(p.x, face.position.x, face.end.x), clampf(p.y, face.position.y, face.end.y)))
		if clip.size() >= 3:
			skill_layer.draw_colored_polygon(clip, Color(0, 0, 0, 0.55))
		skill_layer.draw_string_outline(UI.FONT_BOLD, face.get_center() + Vector2(-8, 8), str(ceili(wait)), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 4, Color(0, 0, 0, 0.8))
		skill_layer.draw_string(UI.FONT_BOLD, face.get_center() + Vector2(-8, 8), str(ceili(wait)), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	var ready: bool = wait <= 0.0 and f.alive() and not f.is_player
	var bg := Color(0.95, 0.8, 0.35) if ready else Color(0.15, 0.15, 0.22, 0.9)
	skill_layer.draw_circle(c, 13, Color(0, 0, 0, 0.6))
	skill_layer.draw_circle(c, 11, bg)
	skill_layer.draw_string(UI.FONT_BOLD, c + Vector2(-8, 7), DIR_GLYPH[d], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.1, 0.08, 0.05) if ready else Color(0.85, 0.85, 0.9))


func _draw_enemies() -> void:
	var boss: Fighter = null
	for e in battle.enemies:
		if e.data.get("boss", false) and e.alive():
			boss = e
		# 詠唱（止められる技）：頭上に紫の帯。下の細い帯が「あとどれだけ殴れば止まるか」
		if e.alive() and e.state == "act" and e.act.has("interrupt") and e.act_t < e.act.get("startup", 0.0):
			var cp: Vector2 = battle.to_screen(e.head()) + Vector2(-44, -34)
			var su: float = maxf(0.01, e.act.get("startup", 1.0))
			var need: float = maxf(1.0, e.max_hp * float(e.act["interrupt"]))
			draw_rect(Rect2(cp - Vector2(2, 2), Vector2(92, 16)), Color(0, 0, 0, 0.7))
			draw_rect(Rect2(cp, Vector2(88 * e.act_t / su, 7)), Color(0.75, 0.55, 1.0))
			draw_rect(Rect2(cp + Vector2(0, 8), Vector2(88 * clampf(1.0 - e.cast_dmg / need, 0.0, 1.0), 4)), Color(1.0, 0.85, 0.4))
			draw_string(UI.FONT_BOLD, cp + Vector2(0, -4), "詠唱 ― 殴って止めろ", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 0.75, 1.0))
		# 頭上の小さなHPバー
		if e.alive() and not e.data.get("boss", false) and battle.combo_tut < 0:
			var p: Vector2 = battle.to_screen(e.head()) + Vector2(-30, -6)
			draw_rect(Rect2(p, Vector2(60, 6)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(p, Vector2(60 * e.hp_ratio(), 6)), Color(1.0, 0.35, 0.3))
			if e.break_t > 0.0:
				draw_rect(Rect2(p + Vector2(0, 7), Vector2(60 * e.break_t / e.BREAK_TIME, 3)), Color(1.0, 0.5, 0.2))
			elif e.armor_max > 0:
				draw_rect(Rect2(p + Vector2(0, 7), Vector2(60 * e.armor / e.armor_max, 3)), Color(0.9, 0.9, 0.6))
	if boss:
		_styles()
		# 中央に名札、その下に HP と装甲のゲージ
		var nm: String = boss.display_name
		var nw: float = UI.font_head().get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 90.0
		_sb_plate.draw(get_canvas_item(), Rect2(640 - nw / 2, 6, nw, 40))
		draw_string_outline(UI.font_head(), Vector2(640 - nw / 2, 35), nm, HORIZONTAL_ALIGNMENT_CENTER, nw, 24, 5, Color(0.02, 0.02, 0.06, 0.9))
		draw_string(UI.font_head(), Vector2(640 - nw / 2, 35), nm, HORIZONTAL_ALIGNMENT_CENTER, nw, 24, UI.C_GOLD_HI)
		var r := Rect2(240, 50, 800, 22)
		_gauge(r, boss.hp_ratio(), Color(0.9, 0.2, 0.25))
		var ar := Rect2(440, 74, 400, 12)
		if boss.break_t > 0.0:
			_gauge(ar, boss.break_t / boss.BREAK_TIME, Color(1.0, 0.5, 0.2))
			draw_string_outline(UI.FONT_BOLD, Vector2(848, 86), "BREAK!", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.8))
			draw_string(UI.FONT_BOLD, Vector2(848, 86), "BREAK!", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.6, 0.3))
		elif boss.armor_max > 0:
			_gauge(ar, boss.armor / boss.armor_max, Color(0.95, 0.85, 0.45))
			draw_string_outline(UI.FONT_BOLD, Vector2(396, 86), "装甲", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.8))
			draw_string(UI.FONT_BOLD, Vector2(396, 86), "装甲", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.9, 0.5))
	# ターゲット表示
	var tg: Fighter = battle.player_target
	if tg and tg.alive():
		var hp2: Vector2 = battle.to_screen(tg.head()) + Vector2(0, -22)
		var bobv = sin(t * 6.0) * 4.0
		UI.poly(self, PackedVector2Array([hp2 + Vector2(-9, -14 + bobv), hp2 + Vector2(9, -14 + bobv), hp2 + Vector2(0, -2 + bobv)]), Color(1, 0.85, 0.3))
		if not tg.data.get("boss", false) and battle.combo_tut < 0:
			# 狙っている敵：左上に小さな名札と HP（ボスの名札と同じ見た目）
			_styles()
			var nw: float = max(220.0, UI.font_head().get_string_size(tg.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 70.0)
			_sb_plate.draw(get_canvas_item(), Rect2(10, 8, nw, 32))
			draw_string_outline(UI.font_head(), Vector2(10, 31), tg.display_name, HORIZONTAL_ALIGNMENT_CENTER, nw, 18, 4, Color(0.02, 0.02, 0.06, 0.9))
			draw_string(UI.font_head(), Vector2(10, 31), tg.display_name, HORIZONTAL_ALIGNMENT_CENTER, nw, 18, Color(1.0, 0.92, 0.85))
			_gauge(Rect2(22, 42, nw - 24, 12), tg.hp_ratio(), Color(0.9, 0.2, 0.25))


# タッチ操作のときは右下にボタンが並ぶので、絆とOVLのゲージを上へ逃がす
func _gauge_dy() -> float:
	return -420.0 if Game.touch_mode else 0.0


# 絆ゲージ：3本のストック。1本で共鳴秘技、1本でオーバーリミッツ、OVL中は残り全部で秘奥義
func _draw_link() -> void:
	if not battle.link_unlocked():
		return
	var x = 1000.0
	var y = 574.0 + _gauge_dy()
	var w = 264.0
	var pulse = 0.6 + sin(t * 8.0) * 0.4
	var stocks: int = battle.link_stocks()
	var ovl_on: bool = battle.ovl_t > 0.0
	draw_rect(Rect2(x - 10, y - 4, w + 20, 26), Color(0, 0, 0, 0.45))
	draw_string(UI.FONT_BOLD, Vector2(x, y + 15), "絆", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	var bx = x + 32.0
	var sw = (w - 32.0 - 8.0) / 3.0
	var seg_cols = [Color(1.0, 0.55, 0.75), Color(1.0, 0.7, 0.5), Color(1.0, 0.92, 0.45)]
	for i in range(3):
		var r = Rect2(bx + i * (sw + 4), y, sw, 14)
		draw_rect(r, Color(0.1, 0.06, 0.1, 0.8))
		var k: float = clamp((battle.link - i * battle.LINK_STOCK) / battle.LINK_STOCK, 0.0, 1.0)
		var c: Color = seg_cols[i]
		if k < 1.0:
			c = c.darkened(0.35)
		draw_rect(Rect2(r.position, Vector2(sw * k, 14)), c)
		if k >= 1.0:
			draw_rect(r, Color(1, 1, 1, 0.25 * pulse), false, 2.0)
	# OVLゲージ（守りでたまる）。絆の帯のすぐ下に細く
	if battle.ovl_unlocked() and not ovl_on:
		var ok: float = battle.ovl_gauge / battle.OVL_MAX
		var orr := Rect2(bx, y + 17, w - 40, 5)
		draw_rect(orr, Color(0.1, 0.08, 0.02, 0.85))
		draw_rect(Rect2(orr.position, Vector2(orr.size.x * ok, 5)), Color(1.0, 0.85, 0.35) if ok >= 1.0 else Color(0.85, 0.65, 0.3))
		draw_string(UI.FONT_BOLD, Vector2(x - 2, y + 24), "OVL", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.85, 0.4))
	# 使えるもの
	var tips: Array = []
	if not ovl_on:
		if stocks >= 1:
			tips.append(["共鳴秘技 " + Game.btn("link"), Color(1, 0.75, 0.9, pulse)])
		if battle.ovl_unlocked() and battle.ovl_gauge >= battle.OVL_MAX:
			tips.append(["OVL " + Game.btn("overlimit"), Color(1.0, 0.85, 0.4, pulse)])
	var tx = bx
	for tp in tips:
		draw_string(UI.FONT_BOLD, Vector2(tx, y - 8), tp[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, tp[1])
		tx += UI.FONT_BOLD.get_string_size(tp[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 16.0


# 12-23 秘奥義の余韻：戦いを止めたまま、技名と与えたダメージを中央に出す
var myres_t := 0.0
var myres_names: Array = []
var myres_dmg := 0
const MYRES_LEN := 1.5


func mystic_result(names: Array, dmg: int) -> void:
	myres_names = names
	myres_dmg = dmg
	myres_t = MYRES_LEN


func _draw_mystic_result() -> void:
	var k: float = MYRES_LEN - myres_t
	var a: float = clampf(k / 0.12, 0.0, 1.0) * clampf(myres_t / 0.25, 0.0, 1.0)
	# 画面を少し沈め、帯の上に結果
	draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.35 * a))
	var y := 250.0
	draw_rect(Rect2(0, y - 60, 1280, 170), Color(UI.C_INK.r, UI.C_INK.g, UI.C_INK.b, 0.82 * a))
	draw_rect(Rect2(0, y - 60, 1280, 3), Color(UI.C_GOLD.r, UI.C_GOLD.g, UI.C_GOLD.b, a))
	draw_rect(Rect2(0, y + 107, 1280, 3), Color(UI.C_GOLD.r, UI.C_GOLD.g, UI.C_GOLD.b, a))
	var title := "     ".join(myres_names)
	var fs := 52
	var font := UI.font_head()
	var tw: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if tw > 1160.0:
		fs = int(fs * 1160.0 / tw)
	draw_string_outline(font, Vector2(0, y + 8), title, HORIZONTAL_ALIGNMENT_CENTER, 1280, fs, 8, Color(0, 0, 0, a))
	draw_string(font, Vector2(0, y + 8), title, HORIZONTAL_ALIGNMENT_CENTER, 1280, fs, Color(1.0, 0.95, 0.8, a))
	# 数字は叩きつけるように
	var sk: float = clampf((k - 0.15) / 0.18, 0.0, 1.0)
	if sk > 0.0:
		var sc: float = lerpf(1.8, 1.0, sk)
		var txt := "%d DAMAGE" % myres_dmg
		draw_set_transform(Vector2(640, y + 78), 0.0, Vector2(sc, sc))
		draw_string_outline(UI.FONT_BOLD, Vector2(-640, 0), txt, HORIZONTAL_ALIGNMENT_CENTER, 1280, 56, 9, Color(0.2, 0.05, 0.0, a))
		draw_string(UI.FONT_BOLD, Vector2(-640, 0), txt, HORIZONTAL_ALIGNMENT_CENTER, 1280, 56, Color(1.0, 0.8, 0.35, a))
		draw_set_transform(Vector2.ZERO)


# 12-23 広いフィールド：画面の外にいる敵の向きを、画面の端に矢印で示す。攻撃を構えていれば赤く点滅
func _draw_offscreen() -> void:
	if battle.ended or battle.frozen:
		return
	for e in battle.enemies:
		if not is_instance_valid(e) or not e.alive():
			continue
		var sp: Vector2 = battle.to_screen(e.position + Vector2(0, -50))
		if sp.x >= -10.0 and sp.x <= 1290.0:
			continue
		var right: bool = sp.x > 1280.0
		var ex: float = 1250.0 if right else 30.0
		var ey: float = clampf(sp.y, 150.0, 560.0)
		var warn: bool = e.state == "act" and e.act_t < float(e.act.get("startup", 0.0))
		var pulse: float = 0.6 + 0.4 * sin(t * (16.0 if warn else 5.0))
		var col := Color(1.0, 0.25, 0.2, pulse) if warn else Color(1.0, 0.85, 0.5, 0.75 * pulse + 0.2)
		var d: float = 1.0 if right else -1.0
		var tri := PackedVector2Array([Vector2(ex + d * 18.0, ey), Vector2(ex - d * 8.0, ey - 16.0), Vector2(ex - d * 8.0, ey + 16.0)])
		UI.poly(self, tri, Color(0, 0, 0, 0.6))
		var tri2 := PackedVector2Array([Vector2(ex + d * 14.0, ey), Vector2(ex - d * 5.0, ey - 12.0), Vector2(ex - d * 5.0, ey + 12.0)])
		UI.poly(self, tri2, col)
		if warn:
			draw_string_outline(UI.FONT_BOLD, Vector2(ex - d * 30.0 - 8.0, ey + 9.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 5, Color(0, 0, 0, 0.9))
			draw_string(UI.FONT_BOLD, Vector2(ex - d * 30.0 - 8.0, ey + 9.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0, 0.35, 0.3))


# OVLゲージ：右下。藍の札に金の二重枠、明朝の「OVER LIMIT」。満タンで光が走り、ボタンを出す。OVL中は残り時間
func _draw_ovl_gauge() -> void:
	if not battle.ovl_unlocked():
		return
	# 12-18：足元の戦いに被らないよう、右上の空いた所へ小さく
	var w := 220.0
	var x := 1268.0 - w
	var y := 12.0
	var on: bool = battle.ovl_t > 0.0
	var k: float = battle.ovl_t / battle.OVL_TIME if on else battle.ovl_gauge / battle.OVL_MAX
	var full: bool = not on and k >= 1.0
	var pulse: float = 0.55 + sin(t * 8.0) * 0.45
	var r := Rect2(x, y, w, 40)
	draw_rect(r, Color(0.04, 0.03, 0.12, 0.88))
	draw_rect(r, UI.C_GOLD if (full or on) else Color(0.6, 0.5, 0.3), false, 2.0)
	draw_rect(r.grow(-4), Color(UI.C_GOLD.r, UI.C_GOLD.g, UI.C_GOLD.b, 0.35), false, 1.0)
	if full or on:
		draw_rect(r.grow(3), Color(1.0, 0.85, 0.4, 0.45 * pulse), false, 3.0)
	# 星の飾りと題字
	var sx := x + 8.0
	var sy := y + 20.0
	UI.poly(self, PackedVector2Array([Vector2(sx, sy - 8), Vector2(sx + 3, sy - 2), Vector2(sx + 9, sy), Vector2(sx + 3, sy + 2), Vector2(sx, sy + 8), Vector2(sx - 3, sy + 2), Vector2(sx - 9, sy), Vector2(sx - 3, sy - 2)]), UI.C_GOLD_HI if (full or on) else UI.C_GOLD)
	draw_string(UI.font_head(), Vector2(x + 20, y + 17), "OVER LIMIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.C_GOLD_HI if (full or on) else UI.C_GOLD)
	# ゲージ本体（10目盛）
	var br := Rect2(x + 20, y + 22, w - 30, 11)
	draw_rect(br, Color(0.12, 0.08, 0.04, 0.95))
	var fc := Color(1.0, 0.95, 0.75) if on else (Color(1.0, 0.82, 0.35) if full else Color(0.85, 0.6, 0.25))
	draw_rect(Rect2(br.position, Vector2(br.size.x * clampf(k, 0.0, 1.0), br.size.y)), fc)
	draw_rect(Rect2(br.position, Vector2(br.size.x * clampf(k, 0.0, 1.0), 3)), Color(1, 1, 1, 0.35))
	for i in range(1, 10):
		var tx: float = br.position.x + br.size.x * i / 10.0
		draw_line(Vector2(tx, br.position.y), Vector2(tx, br.end.y), Color(0.05, 0.03, 0.1, 0.6), 1.0)
	if full:
		# 光が走る
		var sw: float = fmod(t * 1.6, 1.6) / 1.6
		var gx: float = br.position.x + br.size.x * sw
		draw_rect(Rect2(gx - 18, br.position.y, 36, br.size.y), Color(1, 1, 1, 0.45))
	# 右上の数字・案内
	var tip := ""
	var tc := UI.C_DIM
	if on:
		tip = "発動中"
		tc = Color(1.0, 0.95, 0.75, pulse)
	elif full:
		tip = "%s で発動！" % Game.btn("overlimit")
		tc = Color(1.0, 0.9, 0.5, pulse)
	else:
		tip = "%d%%" % int(k * 100.0)
	draw_string_outline(UI.FONT_BOLD, Vector2(x + w - 150, y + 17), tip, HORIZONTAL_ALIGNMENT_RIGHT, 140, 15, 4, Color(0, 0, 0, 0.8))
	draw_string(UI.FONT_BOLD, Vector2(x + w - 150, y + 17), tip, HORIZONTAL_ALIGNMENT_RIGHT, 140, 15, tc)


# OVL中だけ、画面の上中央に大きな秘奥義ゲージ。3段で、1段ごとに加わる人数が増える
func _draw_myst() -> void:
	# 12-18：画面の上に大きく出すと戦いが見えなくなるので、右下のOVLゲージのすぐ上に小さくまとめる
	var w := 212.0
	var h := 12.0
	var x := 1264.0 - w
	var y := 90.0
	var pulse: float = 0.6 + sin(t * 9.0) * 0.4
	var segs: int = int(battle.myst / battle.MYST_SEG)
	draw_rect(Rect2(x - 8, y - 26, w + 16, h + 34), Color(0.02, 0.02, 0.08, 0.7))
	draw_rect(Rect2(x - 8, y - 26, w + 16, h + 34), Color(1.0, 0.85, 0.4, 0.6), false, 2.0)
	var tip := "%s 秘奥義 ×%d" % [Game.btn("overlimit"), segs] if segs >= 1 else "秘奥義"
	draw_string_outline(UI.FONT_BOLD, Vector2(x, y - 8), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.8))
	draw_string(UI.FONT_BOLD, Vector2(x, y - 8), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.85, 0.45, pulse if segs >= 1 else 0.9))
	UI.bar(self, Rect2(x + 130, y - 16, w - 130, 5), battle.ovl_t / battle.OVL_TIME, Color(1.0, 0.85, 0.35))
	var cols := [Color(1.0, 0.55, 0.35), Color(1.0, 0.75, 0.35), Color(1.0, 0.95, 0.5)]
	var sw: float = (w - 8.0) / 3.0
	for i in range(3):
		var r := Rect2(x + i * (sw + 4.0), y, sw, h)
		var k: float = clampf((battle.myst - i * battle.MYST_SEG) / battle.MYST_SEG, 0.0, 1.0)
		draw_rect(r, Color(0.08, 0.04, 0.02, 0.9))
		var c: Color = cols[i]
		if k < 1.0:
			c = c.darkened(0.4)
		draw_rect(Rect2(r.position, Vector2(sw * k, h)), c)
		draw_rect(r, Color(1.0, 0.85, 0.45, 0.9 if k < 1.0 else pulse), false, 2.0)
	if myst_flash_t > 0.0:
		draw_rect(Rect2(x - 6, y - 4, w + 12, h + 8), Color(1, 1, 0.8, myst_flash_t), false, 4.0)


# ジャストのスロー：画面の縁を青く沈め、操作キャラの頭上に「攻撃でフルチャージ」
func just_release() -> void:
	just_rel_t = 0.25
	battle.flash(Color(0.8, 1.0, 1.0, 0.35))


func _draw_just_slow() -> void:
	var k: float = 1.0 if battle.just_slow else just_rel_t / 0.25
	for i in range(8):
		var w := 10.0 + i * 12.0
		var c := Color(0.25, 0.7, 1.0, 0.12 * k * (1.0 - i / 8.0))
		draw_rect(Rect2(0, 0, 1280, w), c)
		draw_rect(Rect2(0, 720 - w, 1280, w), c)
		draw_rect(Rect2(0, 0, w, 720), c)
		draw_rect(Rect2(1280 - w, 0, w, 720), c)
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.15, 0.3, 0.28 * k))
	var p: Fighter = battle.player
	if battle.just_slow and is_instance_valid(p):
		var hp: Vector2 = battle.to_screen(p.head()) + Vector2(0, -70)
		var pulse: float = 0.75 + sin(t * 14.0) * 0.25
		var txt := "%s フルチャージ！" % Game.btn("attack")
		draw_string_outline(UI.FONT_BOLD, hp + Vector2(-160, 0), txt, HORIZONTAL_ALIGNMENT_CENTER, 320, 28, 7, Color(0, 0.05, 0.15, 0.9))
		draw_string(UI.FONT_BOLD, hp + Vector2(-160, 0), txt, HORIZONTAL_ALIGNMENT_CENTER, 320, 28, Color(0.7, 1.0, 1.0, pulse))


# 初戦の術技コンボ練習：やることを上中央の札に出す
func _draw_combo_tut() -> void:
	var p: Fighter = battle.player
	if not is_instance_valid(p):
		return
	var w := 560.0
	var x := 640.0 - w / 2.0
	var y := 96.0
	draw_rect(Rect2(x, y, w, 112), Color(0.03, 0.03, 0.1, 0.78))
	draw_rect(Rect2(x, y, w, 112), Color(1.0, 0.85, 0.45, 0.9), false, 2.0)
	var jt: bool = battle.combo_tut >= battle.COMBO_TUT_JUST_STAGE
	var head := ("練習：ジャストでフルチャージ" if jt else "練習：術技コンボ　%d / %d" % [battle.combo_tut, battle.COMBO_TUT_JUST_STAGE])
	draw_string(UI.font_head(), Vector2(x, y + 30), head, HORIZONTAL_ALIGNMENT_CENTER, w, 22, UI.C_GOLD_HI)
	var full: bool = p.charge_stage() >= p.charge_max() or p.in_chain()
	var steps := [
		["%s を長押しして、玉を%dつためる" % [Game.btn("guard"), p.charge_max()], full],
		["%s で術技を放ち、最後まで当てる" % Game.btn("attack"), false],
	]
	if jt:
		full = battle.just_slow or p.in_chain()
		steps = [
			["敵の攻撃が当たる直前に %s（ガード＋方向で回避）" % Game.btn("guard"), full],
			["スローの間に %s ― ためなしでフルチャージ！" % Game.btn("attack"), false],
		]
	var pulse: float = 0.7 + sin(t * 7.0) * 0.3
	for i in range(steps.size()):
		var ok: bool = steps[i][1]
		var now: bool = (i == 0 and not ok) or (i == 1 and full)
		var c := Color(0.6, 1.0, 0.7) if ok else (Color(1.0, 0.95, 0.8, pulse) if now else Color(0.75, 0.75, 0.8))
		var mark := "✓" if ok else ("▶" if now else "・")
		draw_string(UI.FONT_BOLD, Vector2(x + 30, y + 64 + i * 30), mark + "  " + steps[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, c)


# オーバーリミッツ中は画面の縁を金色に光らせる
func start_shatter() -> void:
	shatter_t = 0.8
	_shards.clear()
	var c := Vector2(640, 360)
	for i in range(28):
		var a0 := TAU * i / 28.0 + randf_range(-0.08, 0.08)
		var a1 := a0 + TAU / 28.0 * randf_range(0.8, 1.2)
		var r0 := randf_range(40.0, 220.0)
		var r1 := r0 + randf_range(160.0, 520.0)
		var pts := PackedVector2Array([c + Vector2.from_angle(a0) * r0, c + Vector2.from_angle(a1) * r0, c + Vector2.from_angle((a0 + a1) / 2.0) * r1])
		_shards.append({"pts": pts, "v": Vector2.from_angle((a0 + a1) / 2.0) * randf_range(500.0, 1100.0), "rot": randf_range(-3.0, 3.0)})


# ガラスが砕けて飛び散る：画面いっぱいの破片が外へ。一瞬だけ白く光る
func _draw_shatter() -> void:
	var k: float = 1.0 - shatter_t / 0.8
	if k < 0.15:
		draw_rect(Rect2(0, 0, 1280, 720), Color(1, 1, 0.9, 0.5 * (1.0 - k / 0.15)))
	for sh in _shards:
		var off: Vector2 = sh["v"] * k * k * 0.9
		var pts: PackedVector2Array = sh["pts"]
		var cen: Vector2 = (pts[0] + pts[1] + pts[2]) / 3.0
		var out := PackedVector2Array()
		for q in pts:
			out.append(cen + (q - cen).rotated(sh["rot"] * k) + off)
		var a := 1.0 - k
		draw_colored_polygon(out, Color(1.0, 0.92, 0.65, 0.28 * a))
		draw_polyline(PackedVector2Array([out[0], out[1], out[2], out[0]]), Color(1, 1, 0.95, 0.85 * a), 2.0)


func _draw_ovl_frame() -> void:
	# 空間の変化は ovl_field（キャラの下）。ここでは画面の縁だけ、控えめに金で縁取る
	var pulse = 0.5 + sin(t * 7.0) * 0.2
	var c = Color(1.0, 0.8, 0.3, 0.22 * pulse)
	for i in range(5):
		var w = 3.0 + i * 4.0
		var a = c * Color(1, 1, 1, 1.0 - i / 5.0)
		draw_rect(Rect2(0, 0, 1280, w), a)
		draw_rect(Rect2(0, 720 - w, 1280, w), a)
		draw_rect(Rect2(0, 0, w, 720), a)
		draw_rect(Rect2(1280 - w, 0, w, 720), a)


# ボスがHP1になったら、頭上に △ とどめボタンを出す
func _draw_finish_prompt() -> void:
	var f: Fighter = battle.finish_target
	if f == null or not is_instance_valid(f) or battle.frozen:
		return
	var p: Vector2 = battle.to_screen(f.head()) + Vector2(0, -70)
	var pulse = 1.0 + sin(t * 9.0) * 0.12
	var r = 30.0 * pulse
	draw_circle(p, r + 8, Color(0, 0, 0, 0.6))
	draw_arc(p, r + 8, 0, TAU, 40, Color(1.0, 0.85, 0.3), 3.0)
	var tri = PackedVector2Array([p + Vector2(0, -r * 0.7), p + Vector2(r * 0.65, r * 0.45), p + Vector2(-r * 0.65, r * 0.45)])
	draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(0.4, 1.0, 0.75), 5.0)
	var txt = "とどめ " + Game.btn("attack")
	draw_string(UI.FONT_BOLD, p + Vector2(-110, r + 40), txt, HORIZONTAL_ALIGNMENT_CENTER, 220, 26, Color(1.0, 0.9, 0.4, 0.75 + sin(t * 9.0) * 0.25))


func _draw_buffs() -> void:
	var y = 70.0 if not battle.enemies.any(func(e) -> bool: return e.data.get("boss", false)) else 86.0
	var x = 16.0
	var names: Array = []
	for b in Game.floor_buffs:
		names.append(DB.buff(b)["name"].replace("の加護", ""))
	if not Game.meal.is_empty():
		names.append("料理:" + DB.Items.RECIPES[Game.meal["id"]]["name"])
	for nm in names:
		var w: float = nm.length() * 14 + 16
		draw_rect(Rect2(x, y, w, 22), Color(0.1, 0.2, 0.35, 0.75))
		draw_string(UI.FONT, Vector2(x + 8, y + 17), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.75, 0.9, 1.0))
		x += w + 6
		if x > 900:
			break


# 交代：入ってきたキャラの名前を足元に小さく出す
func on_switch(f: Fighter) -> void:
	var l = UI.outlined(UI.label(f.display_name, 22, DB.ccolor(f.cid).lightened(0.3), true), 5)
	l.position = battle.to_screen(f.head()) + Vector2(-40, -70)
	add_child(l)
	var tw = l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 16, 0.5)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.3)
	tw.tween_callback(l.queue_free)


# 交代技のカットイン：入ってきた仲間の帯が右から滑り込み、すぐ抜ける（戦闘は止めない）
const SWITCH_LINES := {
	"ren": ["任せろ！", "下がれ、俺が行く！", "ここだ……！"],
	"angie": ["あたしの番ね！", "燃やしてあげる！", "どいて、詠唱いくわよ！"],
	"sona": ["援護するわ！", "狙い撃つ！", "背中は任せて！"],
	"jin": ["ほな、出番やな！", "お次はボクや！", "ちょいと失礼！"],
	"john": ["オレが行く！", "砕けろ！", "下がってろ！"],
}
var _cut_band: Control = null


func switch_cutin(cid: String, chained: bool) -> void:
	if is_instance_valid(_cut_band):
		_cut_band.queue_free()
	var lines: Array = SWITCH_LINES.get(cid, ["行くぞ！"])
	var h := 120.0
	var w := 720.0
	var y := 150.0
	var node: Control
	var art_path := "res://assets/pixel/cutin/%s.png" % cid
	if ResourceLoader.exists(art_path):
		var tr := TextureRect.new()
		tr.texture = load(art_path)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		node = tr
		h = 160.0
		w = 480.0
	else:
		var band := CutinBand.new()
		band.cid = cid
		band.col = DB.ccolor(cid)
		band.from_left = false
		band.line = lines[randi() % lines.size()]
		node = band
	node.size = Vector2(w, h)
	node.position = Vector2(1300, y)
	node.rotation = -0.03
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.modulate.a = 0.96
	add_child(node)
	_cut_band = node
	var tw := node.create_tween()
	tw.tween_property(node, "position:x", 1280.0 - w + 30.0, 0.12).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.62 if chained else 0.5)
	tw.tween_property(node, "position:x", 1320.0, 0.14).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	tw.tween_callback(node.queue_free)


# ------------------------------------------------------------ 演出
func show_banner(text: String, col: Color) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", col)
	banner.modulate.a = 0.0
	banner.scale = Vector2(1.0, 1.0)
	var tw = create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.15)
	tw.tween_interval(0.8)
	tw.tween_property(banner, "modulate:a", 0.0, 0.3)


func show_arte_name(name: String, level: int) -> void:
	arte_label.text = ("【秘奥義】" if level == 3 else "") + name
	var col = Color(1, 0.95, 0.8)
	if level == 2:
		col = Color(1.0, 0.75, 0.4)
	elif level == 3:
		col = Color(1.0, 0.4, 0.4)
	arte_label.add_theme_color_override("font_color", col)
	arte_label.modulate.a = 1.0
	arte_t = 1.0


# 術技コンボ：技名の前に「3 / 7」をつけて、いま何個目かを見せる
func on_chain_step(f: Fighter) -> void:
	if f.chain_total < 2 or not f.is_player:
		return
	var nm: String = arte_label.text
	var cut: int = nm.find("　")
	if nm.begins_with("[") and cut >= 0:
		nm = nm.substr(cut + 1)
	arte_label.text = "[%d/%d]　%s" % [f.chain_pos, f.chain_total, nm]
	arte_label.modulate.a = 1.0
	arte_t = 1.0
	arte_label.pivot_offset = arte_label.size / 2.0
	arte_label.scale = Vector2(1.18, 1.18)
	create_tween().tween_property(arte_label, "scale", Vector2.ONE, 0.15)


func on_chain_end(f: Fighter, done: bool) -> void:
	if f.chain_total < 2 or not f.is_player:
		return
	if done:
		arte_label.text = "COMBO FINISH"
		arte_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	else:
		arte_label.text = "コンボ中断"
		arte_label.add_theme_color_override("font_color", Color(0.75, 0.8, 0.9))
	arte_label.modulate.a = 1.0
	arte_t = 0.6


func show_warning(text: String) -> void:
	warn_label.text = "！ " + text + " ！"
	warn_t = 2.0


func show_combo_end(hits: int, dmg: int) -> void:
	var l = UI.outlined(UI.label("%d HITS!" % hits, 34, Color(1.0, 0.7, 0.3), true), 8)
	l.position = Vector2(1020, 270)
	add_child(l)
	var tw = l.create_tween()
	tw.tween_property(l, "position:x", 1000.0, 0.2)
	tw.tween_interval(0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)


# 戦闘中のショートチャット・仲間の声。顔アイコンつきで大きめに出す。urgent は敵の攻撃予告など
# 勝利の掛け合い：しゃべる人の頭のすぐ上に、しっぽつきの小さな吹き出し
var _vbubbles: Array = []


func victory_bubble(sp: String, text: String, head: Vector2, life: float) -> void:
	var known: bool = DB.Characters.DATA.has(sp)
	var col: Color = DB.ccolor(sp) if known else UI.C_GOLD
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.frame("panel_small.png", 12, Vector4(14, 8, 14, 8)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	p.add_child(v)
	v.add_child(UI.outlined(UI.label(DB.cname(sp), 14, col.lightened(0.35), true), 3))
	var l := UI.label(text, 21, UI.C_TEXT)
	v.add_child(l)
	p.z_index = 60
	add_child(p)
	p.reset_size()
	var sz: Vector2 = p.get_combined_minimum_size()
	p.position = Vector2(clampf(head.x - sz.x / 2.0, 8.0, 1272.0 - sz.x), maxf(8.0, head.y - sz.y - 22.0))
	# しっぽ（頭を指す）
	var tail := Polygon2D.new()
	var tx: float = clampf(head.x - p.position.x, 18.0, sz.x - 18.0)
	tail.polygon = PackedVector2Array([Vector2(tx - 10, sz.y - 3), Vector2(tx + 10, sz.y - 3), Vector2(head.x - p.position.x, sz.y + 16)])
	tail.color = Color(0.06, 0.07, 0.16, 0.95)
	p.add_child(tail)
	# 前の吹き出しは少し薄く、上へ押し上げる（掛け合いの流れが追える）
	for old in _vbubbles:
		if is_instance_valid(old):
			old.modulate.a = minf(old.modulate.a, 0.55)
	_vbubbles = _vbubbles.filter(func(b) -> bool: return is_instance_valid(b))
	_vbubbles.append(p)
	p.modulate.a = 0.0
	p.pivot_offset = Vector2(sz.x / 2.0, sz.y)
	p.scale = Vector2(0.6, 0.6)
	var tw := p.create_tween()
	tw.set_parallel()
	tw.tween_property(p, "modulate:a", 1.0, 0.1)
	tw.tween_property(p, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(life)
	tw.chain().tween_property(p, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(p.queue_free)


func make_bubble(sp: String, text: String, urgent: bool = false) -> Control:
	var known: bool = DB.Characters.DATA.has(sp)
	var col: Color = DB.ccolor(sp) if known else UI.C_GOLD
	var p = PanelContainer.new()
	# 藍の地に金の細枠（会話の窓と同じ見た目）。急ぎの声だけ赤い枠
	var bsb := UI.frame("panel_red.png" if urgent else "panel_small.png", 12, Vector4(14, 10, 18, 10))
	p.add_theme_stylebox_override("panel", bsb)
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	p.add_child(hb)
	if known:
		var clip = Control.new()
		clip.clip_contents = true
		clip.custom_minimum_size = Vector2(56, 56)
		var face = Portrait.new()
		face.setup(sp, "surprise" if urgent else "")
		face.size = Vector2(120, 142)
		face.position = Vector2(28, 30) - face.face_point()
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(face)
		hb.add_child(clip)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	hb.add_child(v)
	v.add_child(UI.outlined(UI.label(DB.cname(sp), 15, col.lightened(0.35), true), 3))
	# ポッツは画面の左上（HUDのそば）でしゃべるので、ひとまわり小さくする
	var fs: int = 23 if urgent else (17 if sp == "pots" else 21)
	var maxw: float = 300.0 if sp == "pots" and not urgent else 420.0
	var l = UI.label(text, fs, Color(1.0, 0.85, 0.75) if urgent else UI.C_TEXT, urgent)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(min(maxw, 30.0 + text.length() * fs), 0)
	v.add_child(l)
	p.z_index = 31 if urgent else 30
	add_child(p)
	p.modulate.a = 0.0
	p.pivot_offset = Vector2(60, 40)
	p.scale = Vector2(0.7, 0.7)
	var tw = p.create_tween().set_parallel()
	tw.tween_property(p, "modulate:a", 1.0, 0.1)
	tw.tween_property(p, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return p


# ターン表示：上中央に、いまどちらのターンか・残り時間
# ボスの大技の予告：対処方法のアイコンと、当たる瞬間に向けて縮んでいく輪
func _draw_warning(ci: CanvasItem) -> void:
	var w: Array = battle.warning_state()
	if w.is_empty() or battle.player == null:
		return
	var kind: String = w[0]
	var left: float = w[1]
	var ratio: float = clampf(left / w[2], 0.0, 1.0)
	var col := Color(0.45, 0.9, 1.0) if kind == "jump" else (Color(1.0, 0.82, 0.25) if kind == "stop" else (Color(1.0, 0.3, 0.3) if kind == "mystic" else Color(1.0, 0.65, 0.25)))
	# 吹き出しと重ならない画面中央の上寄りに、大きく出す
	var c := Vector2(640, 215)
	var now := left < 0.5
	var pulse := 0.5 + sin(t * 20.0) * 0.5
	# 画面のふちを薄く染める
	var edge := Color(col.r, col.g, col.b, 0.18 + (0.2 * pulse if now else 0.0))
	ci.draw_rect(Rect2(0, 0, 1280, 720), edge, false, 14.0)
	# 縮んでいく輪（内側の円に重なったときが当たる瞬間）
	var r_in := 54.0
	ci.draw_arc(c, r_in + 90.0 * ratio, 0, TAU, 48, Color(col.r, col.g, col.b, 0.35 + 0.6 * (1.0 - ratio)), 4.0)
	ci.draw_circle(c, r_in, Color(col.r, col.g, col.b, 0.95) if now else Color(0.06, 0.08, 0.14, 0.9))
	ci.draw_arc(c, r_in, 0, TAU, 40, col.lightened(0.3), 4.0)
	var ic: Color = Color(0.05, 0.05, 0.1) if now else col.lightened(0.2)
	if kind == "jump":
		# 上向きの矢印と地面
		UI.poly(ci, PackedVector2Array([c + Vector2(0, -30), c + Vector2(22, -6), c + Vector2(8, -6), c + Vector2(8, 16), c + Vector2(-8, 16), c + Vector2(-8, -6), c + Vector2(-22, -6)]), ic)
		ci.draw_line(c + Vector2(-26, 26), c + Vector2(26, 26), ic, 4.0)
	elif kind == "stop":
		# 入れ替えの矢印（上は右へ、下は左へ）
		UI.poly(ci, PackedVector2Array([c + Vector2(-24, -14), c + Vector2(10, -14), c + Vector2(10, -24), c + Vector2(28, -8), c + Vector2(10, 8), c + Vector2(10, -2), c + Vector2(-24, -2)]), ic)
		UI.poly(ci, PackedVector2Array([c + Vector2(24, 8), c + Vector2(-10, 8), c + Vector2(-10, -2), c + Vector2(-28, 14), c + Vector2(-10, 30), c + Vector2(-10, 20), c + Vector2(24, 20)]), ic)
	else:
		# 盾
		UI.poly(ci, PackedVector2Array([c + Vector2(-22, -26), c + Vector2(22, -26), c + Vector2(22, 0), c + Vector2(0, 28), c + Vector2(-22, 0)]), ic)
	var key := Game.btn("jump") if kind == "jump" else (Game.btn("skill") + " 交代で止める" if kind == "stop" else (Game.btn("guard") + " 構えて耐える" if kind == "mystic" else Game.btn("guard")))
	var kl := Color(1, 1, 1) if not now else col.lightened(0.5)
	var kw: float = maxf(120.0, UI.FONT_BOLD.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 24.0)
	ci.draw_rect(Rect2(c + Vector2(-kw / 2.0, r_in + 8), Vector2(kw, 32)), Color(0, 0, 0, 0.7))
	ci.draw_string(UI.FONT_BOLD, c + Vector2(-kw / 2.0, r_in + 33), key, HORIZONTAL_ALIGNMENT_CENTER, kw, 22, kl)


# 飛ばされたら途中で戻る待ち時間
func _cut_wait(sec: float) -> void:
	var e := 0.0
	while e < sec and not cut_skip and is_inside_tree():
		await get_tree().process_frame
		e += get_process_delta_time()


func _cut_begin(key: String) -> bool:
	cut_active = true
	cut_skip = false
	cut_t = 0.0
	var short: bool = seen_cuts.has(key) or Game.flags.get("cut_" + key, false)
	seen_cuts[key] = true
	Game.flags["cut_" + key] = true
	return short


func _cut_end() -> void:
	cut_active = false
	cut_skip = false


func play_link_cutin(a: String, b: String, ld: Dictionary) -> void:
	var short := _cut_begin("link_" + a + b)
	var root = Control.new()
	UI.full(root)
	add_child(root)
	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.0)
	UI.full(dim)
	root.add_child(dim)
	create_tween().tween_property(dim, "color:a", 0.65, 0.2)
	var bands: Array = []
	var lines: Array = ld.get("lines", [])
	for i in range(0 if short else 2):
		var cid = a if i == 0 else b
		var band = ColorRect.new()
		band.color = DB.ccolor(cid).darkened(0.3)
		band.color.a = 0.9
		band.size = Vector2(1400, 170)
		band.position = Vector2(-1400 if i == 0 else 1400, 120 + i * 220)
		band.rotation = -0.06
		root.add_child(band)
		var por = Portrait.new()
		por.size = Vector2(240, 280)
		por.position = Vector2(80 if i == 0 else 960, -110)
		por.setup(cid, "serious" if cid != "nine" else "smile", i == 1)
		band.add_child(por)
		var txt = ""
		for ln in lines:
			if ln[0] == cid:
				txt = ln[1]
				break
		var l = UI.outlined(UI.label(txt, 30, Color.WHITE, true), 6)
		l.position = Vector2(360 if i == 0 else 300, 60)
		band.add_child(l)
		bands.append(band)
		var tw = create_tween()
		tw.tween_property(band, "position:x", -60.0, 0.25).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		Sfx.play("slash", 0.7)
		await _cut_wait(0.75)
	# 必殺技名
	var title = UI.outlined(UI.label(ld.get("name", ""), 64, Color(1.0, 0.9, 0.5), true), 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(1280, 100)
	title.position = Vector2(0, 515)
	title.pivot_offset = Vector2(640, 50)
	title.scale = Vector2(2.0, 2.0)
	title.modulate.a = 0.0
	root.add_child(title)
	var tw2 = create_tween().set_parallel()
	tw2.tween_property(title, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw2.tween_property(title, "modulate:a", 1.0, 0.15)
	Sfx.play("explode", 0.8)
	await _cut_wait(0.6 if short else 1.0)
	_cut_end()
	var tw3 = create_tween()
	tw3.tween_property(root, "modulate:a", 0.0, 0.25)
	tw3.tween_callback(root.queue_free)
	await get_tree().create_timer(0.1).timeout


# 画面を斜めに横切る大きな斬撃（とどめの一撃）
func screen_slash(col: Color) -> void:
	var s := ScreenSlash.new()
	s.col = col
	s.ang = randf_range(-0.42, -0.22) * (1.0 if randf() < 0.5 else -1.0)
	UI.full(s)
	add_child(s)


# 秘奥義のカットイン。参加者が順に現れ、最後に技名を大きく出す
func play_mystic_cutin(md: Dictionary) -> void:
	var members: Array = md["members"]
	var lines: Dictionary = md["lines"]
	var short := _cut_begin("my_" + str(md.get("name", "")))
	var col: Color = md.get("color", Color(1, 0.4, 0.3))
	var root = Control.new()
	UI.full(root)
	add_child(root)
	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.0)
	UI.full(dim)
	root.add_child(dim)
	var rays = MysticRays.new()
	rays.col = col
	UI.full(rays)
	rays.modulate.a = 0.0
	root.add_child(rays)
	var tw0 = create_tween().set_parallel()
	tw0.tween_property(dim, "color:a", 0.88, 0.25)
	tw0.tween_property(rays, "modulate:a", 1.0, 0.4)
	# 上下の黒帯
	var bars: Array = []
	for i in range(2):
		var bar = ColorRect.new()
		bar.color = Color.BLACK
		bar.size = Vector2(1280, 70)
		bar.position = Vector2(0, -70 if i == 0 else 720)
		root.add_child(bar)
		bars.append(bar)
		create_tween().tween_property(bar, "position:y", 0.0 if i == 0 else 650.0, 0.3)
	var head = UI.outlined(UI.label(md.get("header", "秘奥義"), 30, Color(1.0, 0.9, 0.6), true), 6)
	head.position = Vector2(40, 18)
	root.add_child(head)
	var n = members.size()
	var band_h = 168.0 if n > 1 else 220.0
	var top = 360.0 - (n * band_h + (n - 1) * 18.0) / 2.0
	for i in range(n):
		var cid: String = members[i]
		var from_left = i % 2 == 0
		# 目元を大きく切り出した帯（左右から交互に滑り込む）
		var band := CutinBand.new()
		band.cid = cid
		band.col = col
		band.from_left = from_left
		band.line = lines.get(cid, "")
		band.size = Vector2(1400, band_h)
		band.pivot_offset = Vector2(700, band_h / 2.0)
		band.position = Vector2(-1500 if from_left else 1400, top + i * (band_h + 18.0))
		band.rotation = -0.035
		band.add_to_group("cutin_band")
		root.add_child(band)
		var tw = create_tween()
		tw.tween_property(band, "position:x", -60.0, 0.2).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		Sfx.play("slash", 0.6 + i * 0.12)
		battle.flash(Color(col.r, col.g, col.b, 0.3))
		battle.shake(0.5)
		await _cut_wait(0.2 if short else 0.95)
	# 叫び（一語ずつ大きく）
	for word in ([] if short or cut_skip else md.get("shout", [])):
		var w = UI.outlined(UI.label(word, 110, Color(1.0, 0.3, 0.25), true), 16, Color(1, 1, 1, 0.95))
		w.add_theme_font_override("font", UI.font_head())
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		w.size = Vector2(1280, 160)
		w.position = Vector2(0, 280)
		w.pivot_offset = Vector2(640, 80)
		w.scale = Vector2(2.4, 2.4)
		root.add_child(w)
		var tws = create_tween()
		tws.tween_property(w, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play("hit_heavy", 0.7)
		battle.shake(1.0)
		battle.flash(Color(1.0, 0.3, 0.25, 0.4))
		await _cut_wait(0.62)
		w.queue_free()
		if cut_skip:
			break
	# 技名
	var flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0.9)
	UI.full(flash_rect)
	root.add_child(flash_rect)
	create_tween().tween_property(flash_rect, "color:a", 0.0, 0.5)
	for b in get_tree().get_nodes_in_group("cutin_band"):
		create_tween().tween_property(b, "modulate:a", 0.22, 0.2)
	# 技名：金の明朝で叩きつけ、左右に金の線が走る
	var plate := CutinTitle.new()
	plate.text = md.get("name", "")
	plate.col = col
	plate.size = Vector2(1280, 200)
	plate.position = Vector2(0, 260)
	root.add_child(plate)
	Sfx.play("explode", 0.6)
	Sfx.play("crit", 0.8)
	battle.shake(1.0)
	await _cut_wait(0.8 if short else 1.3)
	_cut_end()
	var tw3 = create_tween()
	tw3.tween_property(root, "modulate:a", 0.0, 0.25)
	tw3.tween_callback(root.queue_free)
	await get_tree().create_timer(0.1).timeout


# 秘奥義の背景で回る放射線
class MysticRays extends Control:
	var col := Color(1, 0.4, 0.3)
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var c = Vector2(640, 360)
		for i in range(28):
			var a = t * 0.6 + TAU * i / 28.0
			var a2 = a + 0.07
			var r = 1000.0
			var cc = col if i % 2 == 0 else col.lightened(0.5)
			cc.a = 0.28
			UI.poly(self, PackedVector2Array([c, c + Vector2(cos(a), sin(a)) * r, c + Vector2(cos(a2), sin(a2)) * r]), cc)
		draw_circle(c, 90 + sin(t * 6.0) * 10.0, Color(col.r, col.g, col.b, 0.25))


# ------------------------------------------------------------ リザルト
# 戦闘のリザルト。右に戦果、まん中に仲間ごとのEXPの伸び、下に「仲間の活躍」（助けてくれた仲間の一言）
func show_results(r: Dictionary) -> void:
	results = Control.new()
	UI.full(results)
	results.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(results)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.45)
	UI.full(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	results.add_child(dim)
	var pnl := PanelContainer.new()
	pnl.add_theme_stylebox_override("panel", UI.frame("panel.png", 20, Vector4(26, 20, 26, 20)))
	pnl.position = Vector2(640, 122 if r.get("party", []).size() < 4 else 112)
	pnl.custom_minimum_size = Vector2(600, 0)
	results.add_child(pnl)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pnl.add_child(v)
	v.add_child(UI.title_band("VICTORY", 34))
	# 戦果
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	v.add_child(hb)
	var stats: Array = [["title", "EXP", "%d" % r["exp"]], ["gald", "ガルド", "%d" % r["gald"]], ["sword", "最大コンボ", "%d" % r["combo"]]]
	for st in stats:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 6)
		cell.add_child(UI.icon(st[0], 30))
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", -4)
		cv.add_child(UI.label(st[1], 14, UI.C_DIM))
		var num := UI.label("0", 24, UI.C_GOLD_HI, true)
		num.set_meta("to", int(st[2]))
		cv.add_child(num)
		cell.add_child(cv)
		hb.add_child(cell)
		_count_up(num, int(st[2]))
	var tcell := VBoxContainer.new()
	tcell.add_theme_constant_override("separation", -4)
	tcell.add_child(UI.label("時間", 14, UI.C_DIM))
	tcell.add_child(UI.label("%.1f秒" % r["time"], 24, UI.C_GOLD_HI, true))
	hb.add_child(tcell)
	v.add_child(UI.divider(548))
	# 仲間ごとのEXP
	var before: Dictionary = r.get("before", {})
	var ups_by: Dictionary = {}
	for u in r["ups"]:
		ups_by[u["id"]] = u["level"]
	for cid in r.get("party", []):
		var m: Dictionary = Game.member(cid)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		v.add_child(row)
		row.add_child(_face(cid, 40 if r.get("party", []).size() < 4 else 34))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var top := HBoxContainer.new()
		col.add_child(top)
		var nl := UI.label(DB.cname(cid), 18, UI.C_TEXT, true)
		nl.custom_minimum_size.x = 110
		top.add_child(nl)
		var lv := UI.label("Lv%d" % int(before.get(cid, [m["level"], 0])[0]), 18, UI.C_GOLD_HI, true)
		lv.custom_minimum_size.x = 70
		top.add_child(lv)
		var up := UI.label("LEVEL UP!  SP+%d" % (int(m["level"]) - int(before.get(cid, [m["level"], 0])[0])), 16, UI.C_GOLD, true)
		up.modulate.a = 0.0
		top.add_child(up)
		var bar := ExpBar.new()
		bar.custom_minimum_size = Vector2(400, 10)
		bar.col = DB.ccolor(cid).lightened(0.2)
		col.add_child(bar)
		var b0: Array = before.get(cid, [int(m["level"]), int(m["exp"])])
		bar.start(int(b0[0]), int(b0[1]), int(m["level"]), int(m["exp"]), lv, up)
	# 仲間の活躍
	var star := _star_of(r)
	if star != "":
		v.add_child(UI.divider(548))
		var sh := HBoxContainer.new()
		sh.add_theme_constant_override("separation", 12)
		v.add_child(sh)
		sh.add_child(_face(star, 64))
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 2)
		sh.add_child(sv)
		var hn: int = int(r.get("helps", {}).get(star, 0))
		var head := "今回助けてくれた仲間　援護 ×%d" % hn if hn > 0 else "今回の活躍　与えたダメージ %d" % int(r.get("dealt", {}).get(star, 0))
		sv.add_child(UI.label(head, 15, UI.C_DIM))
		var lines: Array = DB.Assists.LINES.get("thanks" if hn > 0 else "mvp", {}).get(star, [])
		var q := UI.label("%s「%s」" % [DB.cname(star), lines[randi() % lines.size()] if not lines.is_empty() else "……"], 20, DB.ccolor(star).lightened(0.45), true)
		sv.add_child(q)
	# 入手（右端に「進む」の案内を同じ行で）
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 6)
	v.add_child(dh)
	if r["drops"].size() > 0:
		dh.add_child(UI.label("入手", 15, UI.C_DIM))
		var counts: Dictionary = {}
		for d in r["drops"]:
			counts[d] = int(counts.get(d, 0)) + 1
		for d in counts.keys():
			dh.add_child(UI.icon(UI.item_icon_name(d), 26))
			dh.add_child(UI.label("%s%s" % [DB.item(d)["name"], "" if counts[d] == 1 else " ×%d" % counts[d]], 17, UI.C_GREEN))
	var hint = UI.label("", 15, UI.C_DIM)
	UI.live_text(hint, func() -> String: return "タップで進む" if Game.touch_mode else Game.btn("accept") + " で進む")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(hint)
	results.modulate.a = 0.0
	pnl.position.x = 700
	var tw := create_tween().set_parallel()
	tw.tween_property(results, "modulate:a", 1.0, 0.25)
	tw.tween_property(pnl, "position:x", 640.0, 0.3).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	set_process_unhandled_input(true)


# 助けてくれた回数が一番多い仲間。誰にも助けられていなければ、一番ダメージを与えた仲間（操作キャラ以外）
func _star_of(r: Dictionary) -> String:
	var best := ""
	var bn := 0
	var helps: Dictionary = r.get("helps", {})
	for cid in helps.keys():
		if int(helps[cid]) > bn and cid in r.get("party", []):
			best = cid
			bn = int(helps[cid])
	if best != "":
		return best
	var dealt: Dictionary = r.get("dealt", {})
	var bd := 0
	var me: String = battle.player.cid if battle.player else ""
	for cid in dealt.keys():
		if cid != me and cid in r.get("party", []) and int(dealt[cid]) > bd:
			best = cid
			bd = int(dealt[cid])
	return best


func _face(cid: String, px: float) -> Control:
	var clip := Control.new()
	clip.clip_contents = true
	clip.custom_minimum_size = Vector2(px, px)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fc := Portrait.new()
	fc.face = true
	fc.setup(cid, "smile")
	fc.size = Vector2(px, px)
	fc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(fc)
	return clip


func _count_up(l: Label, to: int) -> void:
	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_method(func(x: float) -> void: l.text = str(int(x)), 0.0, float(to), 0.6).set_ease(Tween.EASE_OUT)


# EXPの伸び。レベルが上がるときは一度満タンにして光らせ、次のレベルの分を伸ばす
class ExpBar extends Control:
	var col := Color.WHITE
	var k := 0.0
	var flash := 0.0
	var steps: Array = []   # [[from_k, to_k, level_after], ...]
	var lv_label: Label
	var up_label: Label
	var t := 0.0

	func start(l0: int, e0: int, l1: int, e1: int, lvl: Label, upl: Label) -> void:
		lv_label = lvl
		up_label = upl
		k = float(e0) / Game.exp_to_next(l0)
		var cur := l0
		var from := k
		while cur < l1:
			steps.append([from, 1.0, cur + 1])
			cur += 1
			from = 0.0
		steps.append([from, float(e1) / Game.exp_to_next(l1), -1])
		t = -0.35

	func _process(delta: float) -> void:
		flash = maxf(0.0, flash - delta * 2.5)
		if steps.is_empty():
			queue_redraw()
			return
		t += delta
		var st: Array = steps[0]
		var dur := 0.45
		if t >= 0.0:
			k = lerpf(st[0], st[1], clampf(t / dur, 0.0, 1.0))
		if t >= dur:
			steps.pop_front()
			t = 0.0
			if int(st[2]) > 0:
				flash = 1.0
				lv_label.text = "Lv%d" % int(st[2])
				up_label.modulate.a = 1.0
				Sfx.play("levelup", 1.0, -6)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0, 0, 0, 0.6))
		draw_rect(Rect2(r.position, Vector2(size.x * clampf(k, 0.0, 1.0), size.y)), col)
		if flash > 0.0:
			draw_rect(r, Color(1, 1, 0.8, 0.6 * flash))
		draw_rect(r, Color(0.85, 0.7, 0.4, 0.6), false, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if results and is_instance_valid(results) and results.modulate.a >= 0.99:
		var tap: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("attack") or tap:
			get_viewport().set_input_as_handled()
			Sfx.play("confirm")
			results.modulate.a = 0.5
			battle.finish_victory()


# ------------------------------------------------------------ ポーズメニュー
func toggle_pause() -> void:
	if pause_menu and is_instance_valid(pause_menu):
		_close_pause()
		return
	battle.paused = true
	Sfx.play("confirm")
	pause_menu = Control.new()
	UI.full(pause_menu)
	add_child(pause_menu)
	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	UI.full(dim)
	pause_menu.add_child(dim)
	_pause_main()


func _close_pause() -> void:
	if pause_menu and is_instance_valid(pause_menu):
		pause_menu.queue_free()
	pause_menu = null
	battle.paused = false
	Sfx.play("cancel")


func _pause_panel(title: String) -> VBoxContainer:
	for c in pause_menu.get_children():
		if c is PanelContainer:
			c.queue_free()
	var p = UI.panel()
	p.position = Vector2(440, 150)
	p.custom_minimum_size = Vector2(400, 0)
	pause_menu.add_child(p)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(UI.heading(title, 26))
	return v


func _pause_main() -> void:
	var v = _pause_panel("メニュー")
	v.add_child(UI.button("アイテム", _pause_items))
	v.add_child(UI.button("設定", _pause_settings))
	v.add_child(UI.button("操作説明", _pause_controls))
	var esc = UI.button("逃げる", func() -> void:
		_close_pause()
		battle.escape())
	esc.disabled = battle.kind == "boss" or battle.params.get("no_escape", false)
	v.add_child(esc)
	v.add_child(UI.button("デバッグ：敵のHPを残り10に", func() -> void:
		_close_pause()
		battle.debug_enemies_to_10(), 17))
	v.add_child(UI.button("戦闘に戻る", _close_pause))
	UI.focus_first(v)


func _pause_items() -> void:
	var v = _pause_panel("アイテム")
	var any = false
	for id in DB.Items.DATA.keys():
		var n = Game.use_item_count(id)
		if n <= 0:
			continue
		any = true
		var it: Dictionary = DB.item(id)
		var iid: String = id
		v.add_child(UI.button("%s ×%d　%s" % [it["name"], n, it["desc"]], func() -> void: _pause_item_target(iid), 17))
	if not any:
		v.add_child(UI.label("アイテムを持っていない", 18, UI.C_DIM))
	v.add_child(UI.button("戻る", _pause_main))
	UI.focus_first(v)


func _pause_item_target(iid: String) -> void:
	var v = _pause_panel(DB.item(iid)["name"] + " を誰に使う？")
	for f in battle.party:
		var ff: Fighter = f
		var b = UI.button("%s  HP %d/%d" % [ff.display_name, int(ff.hp), int(ff.max_hp)], func() -> void:
			if battle.use_item(iid, ff):
				_close_pause()
			else:
				Sfx.play("cancel"))
		v.add_child(b)
	v.add_child(UI.button("戻る", _pause_items))
	UI.focus_first(v)


func _pause_settings() -> void:
	var v = _pause_panel("")
	var sv: VBoxContainer = Settings.build_panel(v, _pause_main)
	Settings.focus(sv)


func _pause_controls() -> void:
	var v = _pause_panel("操作説明")
	var txt = Game.controls_text(true)
	v.add_child(UI.rich(txt, 16))
	v.add_child(UI.button("戻る", _pause_main))
	UI.focus_first(v)


# カットインの帯。キャラの目元を横長に大きく切り出し、流れる集中線と金の縁で飾る
class CutinBand extends Control:
	var cid := ""
	var col := Color(1, 0.4, 0.3)
	var from_left := true
	var line := ""
	var t := 0.0
	var tex: Texture2D

	func _ready() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var p := Portrait.new()
		p.cid = cid
		p.expr = "serious" if cid != "nine" else "smile"
		tex = p._image()
		p.free()

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var ink := UI.C_INK
		var cc := DB.ccolor(cid)
		# 地：キャラの色から藍へのグラデーション
		var dark := Color(cc.r * 0.35, cc.g * 0.35, cc.b * 0.4, 0.97)
		var pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
		var cols := PackedColorArray([dark, Color(ink.r, ink.g, ink.b, 0.97), Color(ink.r, ink.g, ink.b, 0.97), dark]) if from_left else PackedColorArray([Color(ink.r, ink.g, ink.b, 0.97), dark, dark, Color(ink.r, ink.g, ink.b, 0.97)])
		draw_polygon(pts, cols)
		# 目元の切り出し
		var area := Rect2(Vector2(60 if from_left else w * 0.48, 0), Vector2(w * 0.52 - 60, h))
		if tex:
			var fa: Vector2 = Portrait.FACE_ANCHORS.get(cid, Vector2(0.5, 0.22))
			var tw: float = tex.get_width()
			var th: float = tex.get_height()
			var zoom: float = 1.0 + minf(t, 1.2) * 0.06
			var sw: float = tw * (0.62 if cid == "pots" else 0.44) / zoom
			var sh: float = sw * area.size.y / area.size.x
			var c := Vector2(tw * fa.x, th * fa.y + (0.0 if cid == "pots" else tw * 0.01))
			var src := Rect2(c - Vector2(sw, sh) / 2.0, Vector2(sw, sh))
			src.position.x = clamp(src.position.x, 0.0, tw - sw)
			src.position.y = clamp(src.position.y, 0.0, th - sh)
			var dst := area
			if not from_left:
				dst = Rect2(area.position, Vector2(-area.size.x, area.size.y))
			draw_texture_rect_region(tex, dst, src)
			# 切り出しの内側の端を地の色へ溶かす
			var e0 := area.position.x + area.size.x if from_left else area.position.x
			var e1 := e0 - 160.0 if from_left else e0 + 160.0
			var clear := Color(ink.r, ink.g, ink.b, 0.0)
			var solid := Color(ink.r, ink.g, ink.b, 0.97)
			draw_polygon(PackedVector2Array([Vector2(e1, 0), Vector2(e0, 0), Vector2(e0, h), Vector2(e1, h)]),
				PackedColorArray([clear, solid, solid, clear]))
			var o0 := area.position.x if from_left else area.position.x + area.size.x
			var o1 := o0 + 90.0 if from_left else o0 - 90.0
			var dk := Color(dark.r, dark.g, dark.b, 0.0)
			draw_polygon(PackedVector2Array([Vector2(o0, 0), Vector2(o1, 0), Vector2(o1, h), Vector2(o0, h)]),
				PackedColorArray([dark, dk, dk, dark]))
		# 流れる集中線
		for i in range(30):
			var y := fmod(i * 37.7 + 11.0, h)
			var ln := 120.0 + fmod(i * 53.0, 220.0)
			var x := fmod(t * (1500.0 + (i % 5) * 300.0) + i * 211.0, w + 600.0) - 300.0
			if not from_left:
				x = w - x
			var a := 0.12 + (i % 4) * 0.05
			draw_line(Vector2(x, y), Vector2(x + (ln if from_left else -ln), y), Color(1, 1, 1, a), 2.0 if i % 3 else 3.0)
		# 金の縁（二重線）
		for yy in [0.0, h - 6.0]:
			draw_rect(Rect2(0, yy, w, 4), UI.C_GOLD)
			draw_rect(Rect2(0, yy + (5.0 if yy == 0.0 else -3.0), w, 1), Color(UI.C_GOLD_HI.r, UI.C_GOLD_HI.g, UI.C_GOLD_HI.b, 0.7))
		draw_rect(Rect2(0, h * 0.5 - 1, w, 2), Color(col.r, col.g, col.b, 0.0))
		# 台詞（明朝）と名前
		var font := UI.font_head()
		var fs := 32 if h > 180.0 else 28
		var tx := w * 0.54 if from_left else 110.0
		var maxw := w * 0.42 - 90.0
		var nm := DB.cname(cid)
		var reveal: int = int(clamp((t - 0.12) * 40.0, 0.0, float(line.length())))
		var shown := line.substr(0, reveal)
		draw_string_outline(font, Vector2(tx, h * 0.5 - 22), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 5, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(tx, h * 0.5 - 22), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UI.C_GOLD)
		draw_rect(Rect2(tx, h * 0.5 - 14, min(maxw, 260.0), 2), Color(UI.C_GOLD.r, UI.C_GOLD.g, UI.C_GOLD.b, 0.8))
		draw_multiline_string_outline(font, Vector2(tx, h * 0.5 + 22), shown, HORIZONTAL_ALIGNMENT_LEFT, maxw, fs, 2, 7, Color(0, 0, 0, 0.9))
		draw_multiline_string(font, Vector2(tx, h * 0.5 + 22), shown, HORIZONTAL_ALIGNMENT_LEFT, maxw, fs, 2, Color.WHITE)


# 技名の札。大きく叩きつけてから、左右に金の線が伸び、光が走る
class CutinTitle extends Control:
	var text := ""
	var col := Color(1, 0.4, 0.3)
	var t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var font := UI.font_head()
		var c := size / 2.0
		var fs := 88
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if tw > 1180.0:
			fs = int(fs * 1180.0 / tw)
			tw = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		# 叩きつけ（大きい→等倍）
		var k: float = clamp(t / 0.22, 0.0, 1.0)
		var sc := lerpf(2.6, 1.0, 1.0 - pow(1.0 - k, 3.0))
		var a := clampf(t / 0.1, 0.0, 1.0)
		# 背の帯
		var bw: float = (tw + 220.0) * clampf((t - 0.15) / 0.25, 0.0, 1.0)
		if bw > 1.0:
			draw_polygon(PackedVector2Array([c + Vector2(-bw / 2.0 - 40, -66), c + Vector2(bw / 2.0, -66), c + Vector2(bw / 2.0 + 40, 66), c + Vector2(-bw / 2.0, 66)]),
				PackedColorArray([Color(0, 0, 0, 0.0), Color(UI.C_INK.r, UI.C_INK.g, UI.C_INK.b, 0.85), Color(0, 0, 0, 0.0), Color(UI.C_INK.r, UI.C_INK.g, UI.C_INK.b, 0.85)]))
			for yy in [-70.0, 64.0]:
				draw_rect(Rect2(c.x - bw / 2.0, c.y + yy, bw, 4), UI.C_GOLD)
				draw_rect(Rect2(c.x - bw / 2.0, c.y + yy + (6.0 if yy < 0 else -3.0), bw, 1), UI.C_GOLD_HI)
			# 菱形の留め
			for sx in [-1.0, 1.0]:
				var dp := c + Vector2(sx * bw / 2.0, -68 if sx < 0 else 66)
				draw_colored_polygon(PackedVector2Array([dp + Vector2(0, -9), dp + Vector2(9, 0), dp + Vector2(0, 9), dp + Vector2(-9, 0)]), UI.C_GOLD_HI)
		draw_set_transform(c, 0.0, Vector2(sc, sc))
		var base := Vector2(-tw / 2.0, fs * 0.36)
		draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, Color(col.r * 0.3, col.g * 0.2, col.b * 0.2, a))
		draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(UI.C_GOLD.r, UI.C_GOLD.g, UI.C_GOLD.b, a))
		draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.98, 0.9, a))
		# 文字の上を光が走る
		var sweep := (t - 0.3) / 0.45
		if sweep > 0.0 and sweep < 1.0:
			var sx2 := -tw / 2.0 - 60.0 + (tw + 120.0) * sweep
			draw_colored_polygon(PackedVector2Array([Vector2(sx2, -fs * 0.6), Vector2(sx2 + 40, -fs * 0.6), Vector2(sx2 + 10, fs * 0.5), Vector2(sx2 - 30, fs * 0.5)]), Color(1, 1, 1, 0.45))
		draw_set_transform(Vector2.ZERO)


class ScreenSlash extends Control:
	var col := Color.WHITE
	var ang := -0.3
	var t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		t += delta
		if t > 0.5:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(640, 330)
		var d := Vector2(cos(ang), sin(ang))
		var nrm := Vector2(-d.y, d.x)
		var grow: float = clamp(t / 0.12, 0.0, 1.0)
		var fade: float = clamp(1.0 - (t - 0.12) / 0.38, 0.0, 1.0)
		var half := 900.0 * grow
		var a := c - d * 900.0
		var b := a + d * half * 2.0
		var inset: float = minf(60.0, half * 0.5)
		if half < 4.0:
			return
		for layer in [[34.0, Color(col.r, col.g, col.b, 0.55 * fade)], [16.0, Color(1, 1, 1, 0.9 * fade)], [5.0, Color(1, 1, 1, fade)]]:
			var w: float = layer[0] * (0.6 + 0.4 * fade)
			draw_colored_polygon(PackedVector2Array([a, a + d * inset + nrm * w, b - d * inset + nrm * w, b, b - d * inset - nrm * w, a + d * inset - nrm * w]), layer[1])
