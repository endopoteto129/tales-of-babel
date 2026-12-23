# 範囲攻撃（術・敵の大技）。発動までの間は予告範囲を表示する。
class_name AoE
extends Node2D

var battle: Node
var owner_f: Fighter
var spec: Dictionary
var asp: Dictionary
var power := 1.0
var cx := 0.0
var w := 100.0
var hgt := 100.0
var delay := 0.3
var hits := 1
var interval := 0.1
var shape := "burst"
var color := Color.WHITE
var t := 0.0
var pulses := 0
var team := 0
var done := false
var rnd: Array = []
var heal_mode := false
var z := 0.0            # 2.5D の奥行き
var full_depth := false # 画面全体を覆う技は奥行きに関係なく当たる
var dz := -1.0          # 奥行き方向の半分の幅（2.5D 用の技。-1 なら従来どおり）
var inner := 0.0        # ring（ドーナツ型）の内側の安全な穴の大きさ（外径に対する割合）


func setup(b: Node, f: Fighter, s: Dictionary, x: float, pw: float) -> void:
	battle = b
	owner_f = f
	spec = s
	asp = s["aoe"]
	power = pw
	team = f.team
	w = asp.get("w", 100)
	hgt = asp.get("h", 100)
	delay = asp.get("delay", 0.3)
	hits = asp.get("hits", 1)
	interval = asp.get("interval", 0.1)
	shape = asp.get("shape", "burst")
	color = s.get("color", Color(1, 0.5, 0.4) if team == 1 else Color(1, 0.9, 0.6))
	if team == 1 and not s.has("color"):
		color = Color(0.85, 0.35, 1.0) if s.get("magic_attack", false) else Color(1.0, 0.45, 0.25)
	cx = x
	if asp.get("at_self", false):
		cx = (battle.LEFT + battle.RIGHT) / 2.0
		w = battle.RIGHT - battle.LEFT + 100
	dz = asp.get("dz", -1.0)
	inner = asp.get("inner", 0.0)
	full_depth = shape != "ring" and ((dz < 0.0 and (asp.get("at_self", false) or w >= 900)) or dz >= battle.Z_MAX)
	if full_depth:
		z = 0.0
	elif battle.depth:
		# 12-23 広いフィールド：奥行きは横と同じ尺度。円は本当の円に、旧データの浅い奥行きは広げる
		if shape == "circle":
			dz = w * 0.5
		elif dz >= 0.0 and shape != "ring":
			dz *= battle.ZS
		elif dz < 0.0 and team == 1 and shape not in ["quake", "wave", "ring"]:
			# 奥行き指定のない敵の範囲技も、床に円で範囲を示してその通りに当てる
			ellipse_foot = true
			dz = clampf(w * 0.45, 70.0, 260.0)
	position = Vector2(cx, battle.GROUND_Y - (z * battle.Z_TO_Y if battle.depth else 0.0))
	for i in range(16):
		rnd.append(Vector2(randf(), randf()))
	if hits > 1 or shape in ["burst", "pillar", "meteor"]:
		pass


func tick(dt: float) -> void:
	if done:
		return
	t += dt
	while pulses < hits and t >= delay + pulses * interval:
		_pulse()
		pulses += 1
	if t >= delay + hits * interval + 0.45:
		done = true
		queue_free()
		return
	queue_redraw()


# 2.5D：床の位置 (x, z) にいる幅 bw の相手が、この範囲に入っているか（AIの回避判断用）
func covers(x: float, zz: float, bw: float) -> bool:
	if _ellipse():
		var ex: float = (x - cx) / (w / 2.0 + bw / 2.0)
		var ez: float = (zz - z) / max(1.0, dz + 10.0)
		var r2: float = ex * ex + ez * ez
		if shape == "ring":
			return r2 <= 1.0 and r2 >= _inner_r2(bw)
		return r2 <= 1.0
	var in_x: bool = abs(x - cx) < w / 2.0 + bw / 2.0
	var in_z: bool = full_depth or abs(zz - z) < dz + 10.0
	return in_x and in_z


var ellipse_foot := false


func _ellipse() -> bool:
	return shape == "circle" or shape == "ring" or ellipse_foot


func ring_hits(f: Fighter) -> bool:
	return covers(f.x, f.z, f.body.x)


# 内側の穴：体が穴に収まっていれば安全（外径の割合を、体の幅のぶん少し狭める）
func _inner_r2(bw: float) -> float:
	var ri: float = inner * (w / 2.0) / (w / 2.0 + bw / 2.0)
	return ri * ri


func _pulse() -> void:
	if pulses == 0:
		match shape:
			"burst", "meteor":
				Sfx.play("explode", 1.0, -2)
				battle.shake(0.35 if team == 0 else 0.5)
			"quake":
				Sfx.play("hit_heavy", 0.6)
				battle.shake(0.9)
			"wave":
				Sfx.play("explode", 0.6)
				battle.shake(0.8)
				battle.flash(Color(1, 1, 1, 0.5))
			_:
				Sfx.play("magic", 1.0, -4)
	elif shape in ["pillar", "storm", "spikes"]:
		Sfx.play("hit", 1.3, -10)
	var r = Rect2(cx - w / 2.0, position.y - hgt, w, hgt)
	for f in battle.opponents_of_team(team):
		if not f.alive():
			continue
		if shape == "quake" and f.h > 12.0 and not spec.get("no_just", false):
			continue
		if (full_depth or dz >= 0.0) and battle.depth:
			r.position.y = f.ground_y() - hgt
		var hit_depth: bool = full_depth or (battle.depth_ok(z, f.z, dz + 10.0) if dz >= 0.0 else battle.depth_ok(z, f.z, maxf(battle.DEPTH_HIT * 1.5, w * 0.35)))
		if _ellipse() and battle.depth:
			hit_depth = covers(f.x, f.z, f.body.x) and f.h < hgt
			if shape == "ring" and hit_depth:
				r = Rect2(f.body_rect().position, f.body_rect().size)  # 輪は床の判定だけで当てる
		if r.intersects(f.body_rect()) and hit_depth and battle.can_evade(f, spec):
			battle.on_evade(f, owner_f)
			continue
		if r.intersects(f.body_rect()) and hit_depth:
			var d = int(sign(f.x - cx))
			if d == 0:
				d = 1
			battle.apply_hit(owner_f, f, spec, power, true, d)


# 床の上の範囲（奥行き z0〜z1）を、この技の位置からの相対座標で返す
func _floor_y(zz: float) -> float:
	return -(zz - z) * battle.Z_TO_Y


func _floor_quad(x0: float, x1: float, z0: float, z1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, _floor_y(z0)), Vector2(x1, _floor_y(z0)), Vector2(x1, _floor_y(z1)), Vector2(x0, _floor_y(z1))])


# 2.5D：床に攻撃範囲を描く（予告中は赤く点滅し、当たる瞬間に向けて中が満ちていく）
func _draw_floor_marker(p: float, active: float) -> void:
	if PixelArt.fx("tl_floor") != null:
		_draw_floor_marker_pix(p, active)
		return
	var col := Color(1.0, 0.2, 0.15) if team == 1 else Color(color.r, color.g, color.b)
	# 予告は濃く、当たる直前ほど速く点滅
	var pp: float = clampf(p, 0.0, 1.0)
	var a: float = (0.46 + 0.2 * sin(t * (18.0 + 30.0 * pp))) if active <= 0.0 else active * 0.6
	var z0: float = 0.0 if full_depth else max(0.0, z - dz)
	var z1: float = battle.Z_MAX if full_depth else min(battle.Z_MAX, z + dz)
	if shape == "ring":
		_draw_ring_marker(p, active, col, a)
		return
	if _ellipse():
		var ry: float = dz * battle.Z_TO_Y
		var pts := PackedVector2Array()
		for i in range(33):
			var ang := TAU * i / 32.0
			pts.append(Vector2(cos(ang) * w / 2.0, sin(ang) * ry))
		UI.poly(self, pts, Color(col.r, col.g, col.b, a * 0.6))
		var inner := PackedVector2Array()
		for q in pts:
			inner.append(q * p)
		UI.poly(self, inner, Color(col.r, col.g, col.b, a))
		draw_polyline(pts, Color(col.r, col.g, col.b, 0.9), 3.0)
		return
	var x0: float = -w / 2.0
	var x1: float = w / 2.0
	UI.poly(self, _floor_quad(x0, x1, z0, z1), Color(col.r, col.g, col.b, a * 0.55))
	if active <= 0.0:
		# 満ちていく向き：横一列は左右から、縦一列は奥から
		if shape == "column":
			UI.poly(self, _floor_quad(x0, x1, z1 - (z1 - z0) * p, z1), Color(col.r, col.g, col.b, a))
		else:
			UI.poly(self, _floor_quad(-w / 2.0 * p, w / 2.0 * p, z0, z1), Color(col.r, col.g, col.b, a))
	var outline := _floor_quad(x0, x1, z0, z1)
	outline.append(outline[0])
	draw_polyline(outline, Color(col.r, col.g, col.b, 1.0), 5.0)
	if active <= 0.0 and pp > 0.7:
		draw_polyline(outline, Color(1, 1, 1, (pp - 0.7) / 0.3 * 0.9), 2.0)


# ドーナツ型の予告：外側の帯が赤く、内側の穴は安全（外から内へ満ちていく）
func _draw_ring_marker(p: float, active: float, col: Color, a: float) -> void:
	var rx: float = w / 2.0
	var ry: float = dz * battle.Z_TO_Y
	var outer := PackedVector2Array()
	var hole := PackedVector2Array()
	var fill := PackedVector2Array()
	var fr: float = 1.0 - (1.0 - inner) * (p if active <= 0.0 else 1.0)
	for i in range(41):
		var ang := TAU * i / 40.0
		var u := Vector2(cos(ang), sin(ang))
		outer.append(Vector2(u.x * rx, u.y * ry))
		hole.append(Vector2(u.x * rx * inner, u.y * ry * inner))
		fill.append(Vector2(u.x * rx * fr, u.y * ry * fr))
	for i in range(40):
		UI.poly(self, PackedVector2Array([outer[i], outer[i + 1], hole[i + 1], hole[i]]), Color(col.r, col.g, col.b, a * 0.5))
		UI.poly(self, PackedVector2Array([outer[i], outer[i + 1], fill[i + 1], fill[i]]), Color(col.r, col.g, col.b, a))
	draw_polyline(outer, Color(col.r, col.g, col.b, 0.9), 3.0)
	draw_polyline(hole, Color(0.6, 1.0, 0.7, 0.9), 3.0)


# 敵の範囲攻撃の予告（横スクロール）：床に赤い帯と斜線、範囲の縁、上に「！」。満ちたら当たる
func _draw_hazard(p: float, blink: float) -> void:
	if PixelArt.fx("tl_floor") != null:
		_draw_hazard_pix(p)
		return
	var red := Color(1.0, 0.18, 0.12)
	var x0: float = -w / 2.0
	var hh: float = 14.0 if shape == "quake" else hgt
	# 範囲の柱（薄く）
	if shape != "quake" and shape != "wave" and shape != "meteor":
		draw_rect(Rect2(x0, -hh, w, hh), Color(red.r, red.g, red.b, 0.10 + 0.08 * blink))
		draw_rect(Rect2(x0, -hh, w, hh), Color(red.r, red.g, red.b, 0.55 + 0.35 * blink), false, 3.0)
	# 床の帯：斜線＋満ちていくゲージ
	var band := Rect2(x0, -10, w, 18)
	draw_rect(band, Color(0.1, 0.0, 0.0, 0.55))
	var step := 18.0
	var xx: float = x0 - 18.0 + fmod(t * 60.0, step)
	while xx < x0 + w:
		var a0 := Vector2(maxf(x0, xx), 8)
		var a1 := Vector2(minf(x0 + w, xx + 14.0), -10)
		draw_line(a0, a1, Color(red.r, red.g, red.b, 0.75), 5.0)
		xx += step
	draw_rect(Rect2(x0, -10, w * p, 18), Color(1.0, 0.35, 0.2, 0.35 + 0.3 * blink))
	draw_rect(band, Color(1, 1, 1, 0.35 + 0.5 * (p if p > 0.7 else 0.0)), false, 2.0)
	# 「！」
	var top: float = -hh - 30.0 if shape != "quake" else -60.0
	var sc: float = 1.0 + 0.25 * blink * p
	draw_set_transform(Vector2(0, top), 0.0, Vector2(sc, sc))
	draw_circle(Vector2.ZERO, 20.0, Color(0.1, 0.0, 0.0, 0.8))
	draw_circle(Vector2.ZERO, 17.0, Color(red.r, red.g, red.b, 0.9))
	draw_string(UI.FONT_BOLD, Vector2(-6, 10), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 1, 1))
	draw_set_transform(Vector2.ZERO)


# ---- ドット版の予告（tl_floor＝斜線の床、tl_fill＝満ちる部分、tl_safe＝安全、tl_mark＝「！」）----
func _tl_frame(tex: Texture2D, p: float) -> int:
	return int(t * (8.0 + 10.0 * p)) % PixelArt.strip_frames(tex)


func _draw_floor_marker_pix(p: float, active: float) -> void:
	# 12-23：予告は半透明の赤い面＋はっきりした縁。中が満ちていき、満ちたら当たる（技が出たら消す）
	if active > 0.0:
		return
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tsafe: Texture2D = PixelArt.fx("tl_safe")
	var pp: float = clampf(p, 0.0, 1.0)
	var z0: float = 0.0 if full_depth else max(0.0, z - dz)
	var z1: float = battle.Z_MAX if full_depth else min(battle.Z_MAX, z + dz)
	var red := Color(1.0, 0.22, 0.16)
	var base := Color(red.r, red.g, red.b, 0.16)
	var fillc := Color(red.r, red.g, red.b, 0.26)
	# 当たる直前だけ縁が明るく点滅して「今！」を伝える
	var edge_a: float = 0.7 if pp < 0.8 else 0.75 + 0.25 * sin(t * 40.0)
	var edge := Color(1.0, 0.35 + 0.4 * maxf(0.0, (pp - 0.8) / 0.2), 0.25, edge_a)
	if _ellipse():
		var rx: float = w / 2.0
		var ry: float = dz * battle.Z_TO_Y
		var hole: float = inner if shape == "ring" else 0.0
		var outer := PackedVector2Array()
		var holep := PackedVector2Array()
		var fill := PackedVector2Array()
		var fr: float = (1.0 - (1.0 - inner) * pp) if shape == "ring" else pp
		for i in range(49):
			var ang := TAU * i / 48.0
			var u := Vector2(cos(ang) * rx, sin(ang) * ry)
			outer.append(u)
			holep.append(u * hole)
			fill.append(u * fr)
		if hole > 0.0:
			for i in range(48):
				UI.poly(self, PackedVector2Array([outer[i], outer[i + 1], holep[i + 1], holep[i]]), base)
				UI.poly(self, PackedVector2Array([outer[i], outer[i + 1], fill[i + 1], fill[i]]), fillc)
			draw_polyline(holep, Color(0.55, 1.0, 0.65, 0.8), 3.0)
		else:
			UI.poly(self, outer, base)
			if pp > 0.02:
				UI.poly(self, fill, fillc)
		draw_polyline(outer, edge, 4.0)
		return
	var top: float = _floor_y(z1)
	var r := Rect2(-w / 2.0, top, w, _floor_y(z0) - top)
	draw_rect(r, base)
	var fl: Rect2
	if shape == "column":
		fl = Rect2(r.position, Vector2(r.size.x, r.size.y * pp))
	else:
		fl = Rect2(-w / 2.0 * pp, top, w * pp, r.size.y)
	draw_rect(fl, fillc)
	draw_rect(r, edge, false, 4.0)
	if tsafe == null:
		pass


func _draw_mark_pix(at: Vector2, p: float) -> void:
	var tm: Texture2D = PixelArt.fx("tl_mark")
	if tm:
		PixelArt.draw_strip(self, tm, int(t * (4.0 + 8.0 * p)) % PixelArt.strip_frames(tm), PixelArt._snap(at), Color.WHITE)


func _draw_hazard_pix(p: float) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var red := Color(1.0, 0.18, 0.12)
	var x0: float = -w / 2.0
	var hh: float = 14.0 if shape == "quake" else hgt
	if shape != "quake" and shape != "wave" and shape != "meteor":
		draw_rect(Rect2(PixelArt._snap(Vector2(x0, -hh)), PixelArt._snap(Vector2(w, hh))), Color(red.r, red.g, red.b, 0.5), false, 3.0)
	draw_rect(Rect2(x0, -12, w, 20), Color(red.r, red.g, red.b, 0.16))
	draw_rect(Rect2(x0, -12, w * clampf(p, 0.0, 1.0), 20), Color(red.r, red.g, red.b, 0.28))
	draw_rect(Rect2(x0, -12, w, 20), Color(1.0, 0.4, 0.3, 0.75), false, 3.0)
	_draw_mark_pix(Vector2(0, -hh - 36.0 if shape != "quake" else -60.0), p)


# 発動中のドット：64ドット四方のコマを地面から横に並べる（引き伸ばさない）
func _draw_active_pix(pix: Texture2D, k: float, mod: Color) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var fi: int = PixelArt.fx_frame(pix, clampf(k, 0.0, 0.999))
	var fs: float = pix.get_height() * PixelArt.SCALE
	match shape:
		"lane":
			var cnt: int = maxi(1, int(ceil(w / fs)))
			for i in range(cnt):
				PixelArt.draw_strip(self, pix, fi, PixelArt._snap(Vector2(-cnt * fs / 2.0 + fs * (i + 0.5), _floor_y(z) - fs / 2.0)), mod)
		"column":
			PixelArt.tile_y(self, pix, fi, 0.0, _floor_y(battle.Z_MAX) - hgt, _floor_y(0.0), mod)
		"circle":
			PixelArt.draw_strip(self, pix, fi, PixelArt._snap(Vector2(0, -fs * 0.35)), mod)
		"ring":
			PixelArt.draw_strip(self, pix, fi, PixelArt._snap(Vector2(0, -fs * 0.35)), mod)
			var lane: Texture2D = PixelArt.fx("aoe_lane")
			if lane:
				var lf: int = PixelArt.fx_frame(lane, clampf(k, 0.0, 0.999))
				var ls: float = lane.get_height() * PixelArt.SCALE
				var rx: float = w / 2.0
				var ry: float = dz * battle.Z_TO_Y
				var n: int = clampi(int(TAU * rx / ls), 6, 24)
				for i in range(n):
					var an: float = TAU * i / n
					PixelArt.draw_strip(self, lane, lf, PixelArt._snap(Vector2(cos(an) * rx, sin(an) * ry - ls / 2.0)), mod)
		_:
			var cnt2: int = maxi(1, int(ceil(w / fs)))
			for i in range(cnt2):
				PixelArt.draw_strip(self, pix, fi, PixelArt._snap(Vector2(-cnt2 * fs / 2.0 + fs * (i + 0.5), -fs / 2.0)), mod)


func _draw() -> void:
	if shape == "safe":
		# 当たらない目印：安全な列を緑の枠で示す
		var tsafe: Texture2D = PixelArt.fx("tl_safe")
		if t < delay and tsafe:
			texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var top: float = _floor_y(min(battle.Z_MAX, z + dz))
			var rs := Rect2(-w / 2.0, top, w, _floor_y(max(0.0, z - dz)) - top)
			draw_rect(rs, Color(0.4, 1.0, 0.55, 0.14))
			draw_rect(rs, Color(0.55, 1.0, 0.65, 0.7), false, 3.0)
			return
		if t < delay:
			var q := _floor_quad(-w / 2.0, w / 2.0, max(0.0, z - dz), min(battle.Z_MAX, z + dz))
			q.append(q[0])
			draw_polyline(q, Color(0.5, 1.0, 0.6, 0.55 + 0.3 * sin(t * 10.0)), 3.0)
		return
	var k = 0.0
	var floor_mark: bool = battle.depth and team == 1 and (dz >= 0.0 or full_depth)
	if floor_mark and t < delay:
		_draw_floor_marker(t / max(0.01, delay), 0.0)
		if shape in ["lane", "column", "circle", "ring"] or ellipse_foot:
			return
	if t < delay:
		# 予告
		var p = t / max(0.01, delay)
		var blink: float = 0.5 + 0.5 * sin(t * (16.0 + 34.0 * p))
		var wc = Color(1, 0.15, 0.1, 0.32 + 0.22 * blink) if team == 1 else Color(color.r, color.g, color.b, 0.15)
		if team == 1:
			_draw_hazard(p, blink)
		elif shape == "quake":
			draw_rect(Rect2(-w / 2, -14, w, 14), wc)
		elif shape != "wave" and shape != "meteor":
			draw_rect(Rect2(-w / 2, -hgt, w, hgt), Color(wc.r, wc.g, wc.b, wc.a * 0.6))
			draw_rect(Rect2(-w / 2, -8, w * p, 8), Color(wc.r, wc.g, wc.b, 0.6))
		return
	k = (t - delay) / max(0.01, hits * interval + 0.45)
	var a: float = clamp(1.0 - k, 0.0, 1.0)
	var c = Color(color.r, color.g, color.b, a)
	if floor_mark and (shape in ["lane", "column", "circle", "ring"] or ellipse_foot):
		_draw_floor_marker(1.0, a)
	# ドット絵（正方形のコマを横に並べた画像）があれば、範囲いっぱいに引き伸ばして描く
	var artwork: String = asp.get("art", "")
	var custom_texture: Texture2D = PixelArt.tex("fx/%s.png" % artwork) if not artwork.is_empty() else null
	var pix: Texture2D = custom_texture if custom_texture else PixelArt.tex("fx/aoe_%s.png" % shape)
	if pix and PixelArt.fx("tl_floor") != null:
		_draw_active_pix(pix, k, Color.WHITE if custom_texture else Color(c.r, c.g, c.b, 1.0))
		return
	if pix and not shape in ["lane", "column", "circle", "ring"]:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var n: int = PixelArt.strip_frames(pix)
		var cs: float = pix.get_height()
		var fi: int = min(n - 1, int(clamp(k, 0.0, 0.999) * n))
		draw_texture_rect_region(pix, Rect2(-w / 2, -max(hgt, 40.0), w, max(hgt, 40.0)), Rect2(cs * fi, 0, cs, cs),
			Color(1.0, 1.0, 1.0, a) if custom_texture else c)
		return
	match shape:
		"lane":
			# 床を走る衝撃（奥行きをずらせばかわせる）
			for i in range(16):
				var xx5: float = -w / 2 + w * rnd[i].x
				var zz5: float = z + (rnd[i].y - 0.5) * dz * 1.6
				var base := Vector2(xx5, _floor_y(zz5))
				draw_line(base, base + Vector2(4, -40 - rnd[i].x * 60 * a), Color(c.r, c.g, c.b, a), 5.0)
		"column":
			# 奥から手前へ突き抜ける光の柱（左右にかわす）
			draw_rect(Rect2(-w / 2, _floor_y(battle.Z_MAX) - hgt, w, hgt + battle.Z_MAX * battle.Z_TO_Y), Color(c.r, c.g, c.b, a * 0.35))
			draw_line(Vector2(0, _floor_y(battle.Z_MAX) - hgt), Vector2(0, _floor_y(0.0)), Color(1, 1, 1, a), 6.0)
		"ring":
			# 外へ広がる衝撃の輪（内側の穴は無事）
			var ry2: float = dz * battle.Z_TO_Y
			for j in range(3):
				var sc: float = inner + (1.0 - inner) * clamp(k * 1.6 - j * 0.15, 0.0, 1.0)
				var pts2 := PackedVector2Array()
				for i in range(33):
					var ang3 := TAU * i / 32.0
					pts2.append(Vector2(cos(ang3) * w / 2.0 * sc, sin(ang3) * ry2 * sc - 20.0))
				draw_polyline(pts2, Color(c.r, c.g, c.b, a * (1.0 - j * 0.25)), 10.0 - j * 3.0)
			for i in range(12):
				var ang4: float = TAU * rnd[i].x
				var rr4: float = lerp(inner, 1.0, rnd[i].y)
				var base2 := Vector2(cos(ang4) * w / 2.0 * rr4, sin(ang4) * ry2 * rr4)
				draw_line(base2, base2 + Vector2(3, -50 - rnd[i].y * 60 * a), Color(c.r, c.g, c.b, a), 5.0)
		"circle":
			var r3: float = w / 2.0 * (0.6 + k * 0.5)
			draw_circle(Vector2(0, -hgt * 0.35), r3 * 0.7, Color(c.r, c.g, c.b, a * 0.5))
			draw_circle(Vector2(0, -hgt * 0.35), r3 * 0.4, Color(1, 1, 0.9, a * 0.7))
		"pillar":
			for i in range(5):
				var xx: float = -w / 2 + w * rnd[i].x
				var ww: float = 14 + rnd[i].y * 22
				draw_rect(Rect2(xx - ww / 2, -hgt, ww, hgt), Color(c.r, c.g, c.b, a * 0.5))
				draw_line(Vector2(xx, -hgt), Vector2(xx, 0), Color(1, 1, 1, a), 3.0)
			draw_circle(Vector2(0, -6), w * 0.4, Color(c.r, c.g, c.b, a * 0.25))
		"burst":
			var r: float = min(w, hgt) * (0.4 + k * 0.8)
			draw_circle(Vector2(0, -hgt * 0.4), r, Color(c.r, c.g, c.b, a * 0.55))
			draw_circle(Vector2(0, -hgt * 0.4), r * 0.6, Color(1, 1, 0.9, a * 0.7))
			for i in range(10):
				var ang = TAU * i / 10.0 + rnd[i].x
				draw_line(Vector2(0, -hgt * 0.4), Vector2(0, -hgt * 0.4) + Vector2(cos(ang), sin(ang)) * r * 1.4, Color(c.r, c.g, c.b, a), 3.0)
		"spikes":
			for i in range(7):
				var xx2: float = -w / 2 + w * (i + 0.5) / 7.0
				var hh: float = hgt * (0.5 + rnd[i].x * 0.5) * min(1.0, k * 6.0)
				UI.poly(self, PackedVector2Array([Vector2(xx2 - 12, 0), Vector2(xx2 + 12, 0), Vector2(xx2 + rnd[i].y * 6, -hh)]), c)
				draw_line(Vector2(xx2, 0), Vector2(xx2 + rnd[i].y * 6, -hh), Color(1, 1, 1, a * 0.8), 2.0)
		"storm":
			for i in range(8):
				var ang2 = t * 12.0 + TAU * i / 8.0
				var cc = Vector2(0, -hgt * 0.5)
				var rr: float = w * 0.4 * (0.5 + rnd[i].x * 0.5)
				draw_line(cc + Vector2(cos(ang2), sin(ang2) * 0.8) * rr, cc + Vector2(cos(ang2 + 0.8), sin(ang2 + 0.8) * 0.8) * rr, c, 4.0)
		"quake":
			draw_rect(Rect2(-w / 2, -10, w, 10), Color(c.r, c.g, c.b, a * 0.7))
			for i in range(16):
				var xx3: float = -w / 2 + w * rnd[i].x
				draw_line(Vector2(xx3, 0), Vector2(xx3 + 6, -30 - rnd[i].y * 50 * a), Color(c.r, c.g, c.b, a), 4.0)
		"wave":
			var rr2: float = 80 + k * 1400.0
			draw_arc(Vector2(0, -hgt * 0.5), rr2, 0, TAU, 64, c, 18.0 * a + 2)
			draw_arc(Vector2(0, -hgt * 0.5), rr2 * 0.8, 0, TAU, 64, Color(1, 1, 1, a * 0.6), 6.0)
		"meteor":
			for i in range(10):
				var fall: float = clamp(k * 3.0 - rnd[i].y, 0.0, 1.0)
				var xx4: float = -w / 2 + w * rnd[i].x
				var p2 = Vector2(xx4 - 200 + fall * 200, -700 + fall * 700)
				draw_circle(p2, 18, c)
				draw_line(p2, p2 + Vector2(-60, -120), Color(c.r, c.g, c.b, a * 0.4), 10.0)
		_:
			draw_circle(Vector2(0, -hgt / 2), w / 2, c)
