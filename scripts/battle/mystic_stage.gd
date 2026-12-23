# 秘奥義の演出（12-14）：ひとり分。カットイン → ドット絵が舞う → 技名。
# 3人つながるときは、技名が出ている間に次の人のカットインが重なる（battle.fire_mystic が順に呼ぶ）。
# 絵：assets/pixel/mystic/<id>.png（横16コマ・正方形のコマ・右向き）があれば、舞う部分はそのコマを順に使う。
#     assets/pixel/mystic/<id>_bg.png（640×360）があれば背景に敷く。どちらも無ければ戦闘のシートと図形で描く。
extends Control

const Hud = preload("res://scripts/battle/battle_hud.gd")
const Art = preload("res://scripts/battle/fighter_art.gd")

const CUT_END := 0.8      # カットインが抜ける時刻
const DANCE_END := 2.75   # 舞い終わり（ここで次の人のカットインが始まる）
const DUR := 4.3          # ひとり分の長さ（最後の0.4秒で消える）。技名を1.5秒しっかり見せる
const NEXT_AT := 3.9      # 次の人のカットインが始まる時刻（技名を読んでから）
const T := Vector2(860, 450)   # 技を受ける相手の位置（画面上）

var battle: Node
var user: Fighter          # 秘奥義を放つ人
var target: Fighter        # 受ける人（描くだけ）
var md: Dictionary
var col := Color(1, 0.4, 0.3)
var style := "blade"
var on_strike: Callable    # 一撃ごとに呼ぶ（ダメージは battle 側）
var last := true           # 最後の人なら、終わりに暗転を解く

var t := 0.0
var sheet: Texture2D       # 戦闘のシート
var hero := true
var custom: Texture2D      # 秘奥義専用の16コマ
var bg_tex: Texture2D
var tsheet: Texture2D
var moves: Array = []      # [開始時刻, 終了時刻, 始点, 終点, 型]
var trail: Array = []      # 残像 [位置, コマ, 反転, 寿命]
var sparks: Array = []     # [位置, 半径, 寿命, 種類, 向き]
var hits := 0
var fired := {}
var band: Control
var plate: Control
var pos := Vector2(200, 450)
var flip := false
var frame := Vector2i(0, 0)
var lift := 0.0


func setup(b: Node, u: Fighter, tgt: Fighter, m: Dictionary, strike: Callable, is_last: bool) -> void:
	battle = b
	user = u
	target = tgt
	md = m
	on_strike = strike
	last = is_last
	col = md.get("color", DB.ccolor(u.cid) if u.team == 0 else Color(0.9, 0.3, 0.4))
	style = md.get("style", "blade")
	hero = u.team == 0
	sheet = Art._sheet_of(u)
	var sid: String = u.cid if hero else String(u.data.get("sprite", u.cid))
	custom = PixelArt.tex("mystic/%s.png" % sid)
	bg_tex = PixelArt.tex("mystic/%s_bg.png" % sid)
	if tgt and is_instance_valid(tgt):
		tsheet = Art._sheet_of(tgt)
	_plan()


func _ready() -> void:
	UI.full(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 120
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# カットイン（目元の帯）
	band = Hud.CutinBand.new()
	band.cid = user.cid if hero else ("john" if user.cid == "john_rival" else Hud.officer_of(user.cid))
	band.col = col
	band.from_left = hero
	band.line = md.get("line", "")
	band.size = Vector2(1400, 200)
	band.pivot_offset = Vector2(700, 100)
	band.position = Vector2(-1500 if hero else 1400, 260)
	band.rotation = -0.035
	add_child(band)
	var tw := create_tween()
	tw.tween_property(band, "position:x", -60.0, 0.18).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_interval(CUT_END - 0.4)
	tw.tween_property(band, "position:x", 1400.0 if hero else -1500.0, 0.2).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	Sfx.play("slash", 0.7)
	Sfx.play("cutin", 1.0, -2)
	Bgm.duck(-8.0, 0.5, 0.6)


# 型ごとの舞い：相手 T のまわりを跳びまわって打ち込む
func _plan() -> void:
	var L := Vector2(-140, 0)
	var R := Vector2(160, 0)
	var U := Vector2(0, -190)
	var t0 := CUT_END
	var seq: Array = []
	match style:
		"magic":
			# 宙に浮いて詠唱し、相手に光を何度も落とす
			seq = [[0.35, Vector2(260, 560), Vector2(300, 400), "float"], [0.3, Vector2(300, 400), Vector2(300, 380), "cast"],
				[0.25, Vector2(300, 380), Vector2(310, 370), "cast"], [0.25, Vector2(310, 370), Vector2(300, 380), "cast"],
				[0.25, Vector2(300, 380), Vector2(290, 370), "cast"], [0.35, Vector2(290, 370), Vector2(330, 340), "cast_big"]]
		"gun":
			# 三方向から撃ち抜き、最後は正面から大きな一発
			seq = [[0.22, Vector2(120, 560), T + Vector2(-420, 0), "dash"], [0.2, T + Vector2(-420, 0), T + Vector2(-420, 0), "shoot"],
				[0.22, T + Vector2(-420, 0), T + Vector2(-260, -240), "leap"], [0.2, T + Vector2(-260, -240), T + Vector2(-260, -240), "shoot"],
				[0.22, T + Vector2(-260, -240), T + Vector2(320, -60), "leap"], [0.2, T + Vector2(320, -60), T + Vector2(320, -60), "shoot_back"],
				[0.25, T + Vector2(320, -60), T + Vector2(-480, 0), "dash"], [0.3, T + Vector2(-480, 0), T + Vector2(-480, 0), "shoot_big"]]
		"fist":
			# 連打 → 突き上げ → 叩きつけ
			seq = [[0.18, Vector2(120, 560), T + L * 0.8, "dash"], [0.14, T + L * 0.8, T + L * 0.7, "punch"], [0.14, T + L * 0.7, T + L * 0.8, "punch"],
				[0.14, T + L * 0.8, T + L * 0.7, "punch"], [0.14, T + L * 0.7, T + L * 0.75, "punch"], [0.22, T + L * 0.75, T + U + L * 0.4, "rise"],
				[0.18, T + U + L * 0.4, T + U * 1.2 + R * 0.3, "flip"], [0.26, T + U * 1.2 + R * 0.3, T + L * 0.5, "slam"]]
		_:
			# 剣：左右に切り抜け、斬り上げ、空中から落ちる
			seq = [[0.16, Vector2(120, 560), T + R, "slash"], [0.16, T + R, T + L, "slash"], [0.16, T + L, T + R + U * 0.3, "slash"],
				[0.18, T + R + U * 0.3, T + L + U * 0.6, "slash"], [0.2, T + L + U * 0.6, T + U * 1.1, "rise"],
				[0.16, T + U * 1.1, T + R + U * 0.8, "slash"], [0.24, T + R + U * 0.8, T + L * 0.6, "dive"]]
	var tt := t0
	for s in seq:
		moves.append([tt, tt + float(s[0]), s[1], s[2], s[3]])
		tt += float(s[0])
	# 舞いの長さを DANCE_END に合わせる
	var k: float = (DANCE_END - t0) / maxf(0.01, tt - t0)
	for m in moves:
		m[0] = t0 + (m[0] - t0) * k
		m[1] = t0 + (m[1] - t0) * k


func _process(delta: float) -> void:
	t += delta
	_tick_moves()
	for tr in trail:
		tr[3] -= delta
	trail = trail.filter(func(x) -> bool: return x[3] > 0.0)
	for sp in sparks:
		sp[2] -= delta
	sparks = sparks.filter(func(x) -> bool: return x[2] > 0.0)
	if t >= DANCE_END and not fired.has("finish"):
		fired["finish"] = true
		_finish()
	if last and t > DUR - 0.4:
		modulate.a = clampf((DUR - t) / 0.4, 0.0, 1.0)   # 技名の札もいっしょに消す
	if t >= DUR:
		queue_free()
	queue_redraw()


func _tick_moves() -> void:
	for i in range(moves.size()):
		var m: Array = moves[i]
		if t < m[0] or t > m[1] + 0.02:
			continue
		var k: float = clampf((t - m[0]) / maxf(0.01, m[1] - m[0]), 0.0, 1.0)
		var e: float = 1.0 - pow(1.0 - k, 3.0)
		var p0: Vector2 = m[2]
		var p1: Vector2 = m[3]
		var kind: String = m[4]
		pos = p0.lerp(p1, e)
		lift = sin(k * PI) * (60.0 if kind in ["rise", "flip", "leap"] else 0.0)
		if kind == "shoot_back":
			flip = true
		elif absf(p1.x - p0.x) > 4.0:
			flip = p1.x < p0.x
		else:
			flip = pos.x > T.x
		frame = _frame_for(kind, k)
		if kind in ["slash", "dive", "dash", "rise", "flip", "leap", "slam"] and int(t * 60.0) % 2 == 0:
			trail.append([pos + Vector2(0, -lift), frame, flip, 0.22])
		if k >= 0.6 and not fired.has(i):
			fired[i] = true
			_strike(kind, p0, p1)


func _frame_for(kind: String, k: float) -> Vector2i:
	if custom:
		var n: int = 16
		var tk: float = clampf((t - CUT_END) / (DANCE_END - CUT_END), 0.0, 1.0)
		if style == "magic":
			# 術者は宙で詠唱し続ける：踏み込み・打撃のコマを飛ばす
			var seq: Array = [0, 8, 9, 10, 9, 10, 9, 10, 11, 12]
			return Vector2i(seq[mini(seq.size() - 1, int(tk * seq.size()))], 0)
		return Vector2i(mini(n - 4, int(tk * (n - 3))), 0)
	if not hero:
		return Vector2i(int(k * 4.0) % 4, 3) if kind not in ["float", "cast"] else Vector2i(int(t * 8.0) % 2, 2)
	match kind:
		"float", "cast", "cast_big":
			return Vector2i(int(t * 8.0) % 4, 8)
		"rise", "flip", "leap":
			return Vector2i(0 if k < 0.5 else 1, 2)
		"punch":
			return Vector2i(int(k * 4.0) % 4, 4 + int(t * 7.0) % 3)
		"dash":
			return Vector2i(int(t * 14.0) % 6, 1)
		"shoot", "shoot_back", "shoot_big":
			return Vector2i(mini(5, int(k * 6.0)), 7)
	return Vector2i(mini(5, int(k * 6.0)), 7)


# 当たった瞬間：光の筋・火花・数字。ダメージは on_strike
func _strike(kind: String, p0: Vector2, p1: Vector2) -> void:
	hits += 1
	var dirv: Vector2 = (p1 - p0).normalized() if p1.distance_to(p0) > 4.0 else Vector2(1, 0)
	match kind:
		"cast", "cast_big", "float":
			sparks.append([T + Vector2(randf_range(-40, 40), 0), 70.0 if kind != "cast_big" else 140.0, 0.45, "pillar", dirv])
			Sfx.play("magic", 1.1 + randf() * 0.3, -4)
		"shoot", "shoot_back", "shoot_big":
			sparks.append([pos + Vector2(0, -lift - 90), T + Vector2(0, -90), 0.3 if kind != "shoot_big" else 0.5, "beam", dirv])
			sparks.append([T + Vector2(0, -90), 60.0 if kind != "shoot_big" else 130.0, 0.35, "burst", dirv])
			Sfx.play("shot", 0.9, -2)
		_:
			sparks.append([T + Vector2(0, -90), 120.0, 0.3, "slash", dirv.rotated(randf_range(-0.4, 0.4))])
			sparks.append([T + Vector2(0, -90), 50.0, 0.3, "burst", dirv])
			Sfx.play("slash", 1.0 + randf() * 0.3, -2)
	_mark_life()
	Sfx.play("hit", 1.1, -6)
	battle.shake(0.4)
	Settings.rumble(0.3, 0.5, 0.08)
	if on_strike.is_valid():
		on_strike.call(hits)


# 火花の最初の長さを覚えておく（ドット版のコマ送りに使う）
func _mark_life() -> void:
	for sp in sparks:
		if sp.size() == 5:
			sp.append(maxf(0.01, sp[2]))


# ドット版の火花。帯（fx/ms_*.png）がひとつでもあればこちらで描く
func _draw_sparks_pix(a2: float) -> bool:
	if PixelArt.fx("ms_burst") == null:
		return false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mod := Color(col.r, col.g, col.b, a2)
	for sp in sparks:
		var kp: float = clampf(1.0 - sp[2] / (sp[5] if sp.size() > 5 else 0.3), 0.0, 0.999)
		match sp[3]:
			"slash":
				PixelArt.draw_fx(self, "ms_slash", kp, sp[0], mod, (sp[4] as Vector2).x < 0.0)
			"burst":
				PixelArt.draw_fx(self, "ms_burst", kp, sp[0], mod)
			"ring":
				PixelArt.draw_fx(self, "ms_ring", kp, sp[0], mod)
			"pillar":
				var tp: Texture2D = PixelArt.fx("ms_pillar")
				if tp:
					PixelArt.tile_y(self, tp, PixelArt.fx_frame(tp, kp), (sp[0] as Vector2).x, 0.0, (sp[0] as Vector2).y, mod)
			"beam":
				var tb: Texture2D = PixelArt.fx("ms_beam")
				if tb:
					PixelArt.tile_x(self, tb, PixelArt.fx_frame(tb, kp), (sp[0] as Vector2).x, (sp[1] as Vector2).x, (sp[0] as Vector2).y, mod)
	return true


func _finish() -> void:
	plate = Hud.CutinTitle.new()
	plate.text = md.get("name", "")
	plate.col = col
	plate.size = Vector2(1280, 200)
	plate.position = Vector2(0, 150)
	add_child(plate)
	sparks.append([T + Vector2(0, -90), 260.0, 0.6, "burst", Vector2.RIGHT])
	sparks.append([T + Vector2(0, -90), 420.0, 0.5, "ring", Vector2.RIGHT])
	_mark_life()
	pos = T + Vector2(-330, 0)
	flip = false
	lift = 0.0
	Sfx.play("explode", 0.7)
	Sfx.play("crit", 0.8)
	battle.flash(Color(1, 1, 1, 0.8))
	battle.shake(1.2)
	Settings.rumble(0.8, 1.0, 0.45)
	Bgm.duck(-14.0, 0.6, 0.8)
	if on_strike.is_valid():
		on_strike.call(-1)


func _draw() -> void:
	var fade_in: float = clampf(t / 0.2, 0.0, 1.0)
	var fade_out: float = clampf((DUR - t) / 0.4, 0.0, 1.0) if last else 1.0
	var a: float = fade_in * fade_out
	# 背景：キャラの色の暗いグラデーションと流れる線
	var dk := Color(col.r * 0.18, col.g * 0.16, col.b * 0.24, 0.96 * a)
	var ink := Color(0.02, 0.02, 0.05, 0.96 * a)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]),
		PackedColorArray([ink, dk, ink, dk]))
	if bg_tex:
		draw_texture_rect(bg_tex, Rect2(0, 0, 1280, 720), false, Color(1, 1, 1, 0.85 * a))
	var spd: Texture2D = PixelArt.fx("ms_speed")
	if spd:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var sn: int = PixelArt.strip_frames(spd)
		for i in range(14):
			var sy: float = fmod(i * 97.0 + 40.0, 720.0)
			var sx: float = fmod(fmod(i * 233.0 - t * (900.0 + i * 37.0), 1600.0) + 1600.0, 1600.0) - 160.0
			PixelArt.tile_x(self, spd, (i + int(t * 12.0)) % sn, sx, sx + 128.0 + (i % 3) * 64.0, sy, Color(col.r, col.g, col.b, a))
	for i in range(0 if spd else 26):
		var y: float = fmod(i * 97.0, 720.0)
		var x: float = fmod(i * 233.0 - t * (900.0 + i * 37.0), 1600.0) + 1400.0
		x = fmod(x, 1600.0) - 160.0
		draw_line(Vector2(x, y), Vector2(x + 160.0 + (i % 3) * 60.0, y), Color(col.r, col.g, col.b, 0.22 * a), 2.0)
	# 床の光
	draw_rect(Rect2(0, T.y + 6, 1280, 3), Color(col.r, col.g, col.b, 0.35 * a))
	if t < CUT_END - 0.1:
		return
	var a2: float = clampf((t - CUT_END + 0.1) / 0.15, 0.0, 1.0) * fade_out
	# 受ける相手（のけぞり）
	if tsheet and is_instance_valid(target):
		var trow: int = 9 if target.team == 0 else 4
		var tcols := 8
		var trows: int = maxi(1, int(round(tsheet.get_height() / (tsheet.get_width() / 8.0))))
		var shake: Vector2 = Vector2(randf_range(-4, 4), 0) if not sparks.is_empty() else Vector2.ZERO
		var tsc: float = clampf(260.0 / maxf(1.0, (tsheet.get_height() / trows) * PixelArt.SCALE), 0.5, 1.4)
		PixelArt.draw_cell(self, tsheet, tcols, trows, int(t * 10.0) % 2, mini(trow, trows - 1), T + shake, target.team == 0, Color(1, 1, 1, a2 * 0.9), PixelArt.SCALE * tsc)
	# 魔法：足元と相手の上に魔法陣
	var mcircle: Texture2D = PixelArt.fx("ms_circle")
	if style == "magic" and t < DANCE_END + 0.3 and mcircle:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var mf: int = int(t * 10.0) % PixelArt.strip_frames(mcircle)
		PixelArt.draw_strip(self, mcircle, mf, PixelArt._snap(pos + Vector2(0, 10)), Color(col.r, col.g, col.b, a2))
		PixelArt.draw_strip(self, mcircle, mf, PixelArt._snap(T + Vector2(0, -300)), Color(col.r, col.g, col.b, a2))
	elif style == "magic" and t < DANCE_END + 0.3:
		var cc := pos + Vector2(0, 10)
		for r in [70.0, 100.0]:
			draw_arc(cc, r, t * 2.0, t * 2.0 + TAU, 48, Color(col.r, col.g, col.b, 0.7 * a2), 3.0)
		draw_arc(T + Vector2(0, -300), 120.0, -t * 2.5, -t * 2.5 + TAU, 48, Color(col.r, col.g, col.b, 0.6 * a2), 3.0)
	# 残像
	for tr in trail:
		var ta: float = tr[3] / 0.22
		_draw_sprite(tr[0], tr[1], tr[2], Color(col.r * 1.6, col.g * 1.6, col.b * 1.6, 0.4 * ta * a2))
	# 本体
	_draw_sprite(pos + Vector2(0, -lift), frame if t < DANCE_END else _pose_frame(), flip, Color(1, 1, 1, a2))
	# 火花・光の筋
	for sp in ([] if _draw_sparks_pix(a2) else sparks):
		var k: float = sp[2]
		match sp[3]:
			"slash":
				var d: Vector2 = sp[4]
				var c: Vector2 = sp[0]
				var len: float = sp[1] * 2.6
				draw_line(c - d * len, c + d * len, Color(1, 1, 1, minf(1.0, k * 4.0) * a2), 10.0 * k * 3.0)
				draw_line(c - d * len, c + d * len, Color(col.r, col.g, col.b, minf(1.0, k * 3.0) * a2), 22.0 * k * 3.0)
			"burst":
				var r: float = sp[1] * (1.4 - k)
				draw_circle(sp[0], r, Color(1, 1, 1, minf(0.9, k * 2.5) * a2))
				draw_arc(sp[0], r * 1.3, 0, TAU, 32, Color(col.r, col.g, col.b, minf(1.0, k * 2.5) * a2), 6.0)
			"ring":
				draw_arc(sp[0], sp[1] * (1.2 - k), 0, TAU, 64, Color(col.r, col.g, col.b, k * 1.6 * a2), 10.0)
			"pillar":
				var w: float = sp[1]
				var c2: Vector2 = sp[0]
				draw_rect(Rect2(c2.x - w / 2.0, 0, w, c2.y), Color(col.r, col.g, col.b, minf(0.85, k * 2.2) * a2))
				draw_rect(Rect2(c2.x - w / 5.0, 0, w / 2.5, c2.y), Color(1, 1, 1, minf(1.0, k * 2.5) * a2))
				draw_circle(c2 + Vector2(0, -20), w, Color(1, 1, 1, minf(0.6, k * 1.5) * a2))
			"beam":
				var p1: Vector2 = sp[1]
				draw_line(sp[0], p1, Color(col.r, col.g, col.b, minf(1.0, k * 4.0) * a2), 26.0)
				draw_line(sp[0], p1, Color(1, 1, 1, minf(1.0, k * 4.0) * a2), 9.0)
	# 打ち込んだ数
	if hits > 0 and t < DUR - 0.2:
		var s := "%d HITS" % hits
		draw_string_outline(UI.font_head(), Vector2(60, 140), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 52, 8, Color(0, 0, 0, 0.8 * a))
		draw_string(UI.font_head(), Vector2(60, 140), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Color(1.0, 0.9, 0.55, a))


func _pose_frame() -> Vector2i:
	if custom:
		return Vector2i(13 + mini(2, int((t - DANCE_END) * 6.0)), 0)
	if not hero:
		return Vector2i(3, 3)
	return Vector2i(int(t * 6.0) % 4, 11)


# 戦闘のシートなら1.6倍、専用の絵ならそのまま（専用の絵は大きく描いてある前提）
func _draw_sprite(at: Vector2, fr: Vector2i, fl: bool, mod: Color) -> void:
	var tex: Texture2D = custom if custom else sheet
	if tex == null:
		draw_circle(at + Vector2(0, -80), 40, mod)
		return
	var cols: int = 16 if custom else 8
	var rows: int = 1 if custom else maxi(1, int(round(tex.get_height() / (tex.get_width() / 8.0))))
	var cell_h: float = tex.get_height() / float(rows)
	var k: float = 300.0 / maxf(1.0, cell_h)
	if not custom:
		k = PixelArt.SCALE * 1.6 * (1.0 if hero else clampf(220.0 / maxf(1.0, user.body.y), 0.6, 1.6))
	PixelArt.draw_cell(self, tex, cols, rows, fr.x, mini(fr.y, rows - 1), at, fl, mod, k)
