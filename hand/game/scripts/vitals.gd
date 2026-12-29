class_name Vitals extends Control
# 左下：レンのHPとOVL。OVLは4人の仲間の色でたまり、満ちると金色になる
# look 0=手をつなぐ輪(顔を4人の色の輪が囲む) 1=金の糸(4本の糸が、よりあわさって1本になる) 2=刃(細い刃のHPと、4つの星)
const CREAM := Color(1.0, 0.95, 0.83)
const GOLD := Color(0.98, 0.80, 0.38)
const RED := Color(0.86, 0.17, 0.24)
const NIGHT := Color(0.05, 0.07, 0.19)
const WHO := ["raiga", "lilica", "bram", "sierra"]
static var look := 0
var face: Texture2D
var hp := 1.0
var lag := 1.0
var hp_n := 0
var ovl := 0.0
var ovl_ok := true
var on := false          # OVL中（ovl は残り時間の割合）
var mystic := 0.0
var cursed := false
var _lag_wait := 0.0
var _t := 0.0
var _full_t := 9.0

func put(r: Ren, curse: bool) -> void:
	var h := clampf(r.hp / Ren.MAX_HP, 0.0, 1.0)
	if h < hp - 0.001: _lag_wait = 0.45
	hp = h; hp_n = ceili(r.hp); cursed = curse; mystic = r.mystic; ovl_ok = r.ovl_ok
	if r.ovl >= 1.0 and ovl < 1.0 and not on: _full_t = 0.0
	on = r.ovl_t > 0.0
	ovl = r.ovl_t / Ren.OVL_T if on else r.ovl

func _process(delta: float) -> void:
	_t += delta; _full_t += delta; _lag_wait -= delta
	if _lag_wait <= 0.0: lag = move_toward(lag, hp, delta * 0.7)
	lag = maxf(lag, hp)
	queue_redraw()

func hp_col() -> Color:
	if cursed: return Color(0.30, 0.46, 0.16).lerp(Color(0.80, 1.0, 0.35), 0.5 + 0.5 * sin(_t * 7.7))
	return CREAM.lerp(Color(1.0, 0.42, 0.38), 0.55 + 0.45 * sin(_t * 6.0)) if hp < 0.3 else CREAM

func col(i: int) -> Color: return Styles.MATE[WHO[i]].col.lightened(0.18)
func full() -> bool: return on or ovl >= 1.0

func _poly(p: Array, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array(p), c)
	var l := PackedVector2Array(p); l.append(p[0]); draw_polyline(l, c, 1.0, true)

# 右端が斜めの棒。k までを塗る
func _bar(at: Vector2, w: float, h: float, k: float, c: Color) -> void:
	if k <= 0.002: return
	var s := h * 0.7
	_poly([at, at + Vector2(w * k, 0), at + Vector2(maxf(0.0, w * k - s), h), at + Vector2(0, h)], c)

func _fade(at: Vector2, w: float, h: float, a: float) -> void:   # 右へ消えていく夜色の地
	var c := Color(NIGHT, a); var c0 := Color(NIGHT, 0.0)
	draw_polygon(PackedVector2Array([at, at + Vector2(w * 0.62, 0), at + Vector2(w, 0), at + Vector2(w, h), at + Vector2(w * 0.62, h), at + Vector2(0, h)]), PackedColorArray([c, c, c0, c0, c, c]))

func _text(s: String, at: Vector2, f: Font, sz: int, c: Color, right := false) -> void:
	if right: at.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, maxi(4, sz / 5), Color(NIGHT, 0.9))
	draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

func _star(at: Vector2, r: float, c: Color) -> void:   # 四つの角がとがった星
	var p := []
	for i in 8: p.append(at + Vector2.from_angle(i * PI / 4.0 - PI / 2.0) * (r if i % 2 == 0 else r * 0.36))
	_poly(p, c)

func _draw() -> void:
	match look:
		0: _ring_look()
		1: _thread_look()
		_: _blade_look()

# ---------- 手をつなぐ輪
func _ring_look() -> void:
	var c := Vector2(88, -84); var r := 50.0
	_fade(Vector2(88, -112), 420, 62, 0.72)
	draw_circle(c, r + 9.0, Color(NIGHT, 0.92), true, -1.0, true)
	draw_circle(c, r - 7.0, Color(0.16, 0.16, 0.36), true, -1.0, true)
	if face:   # 顔は輪の中に丸く抜く。髪の先だけ上へはみ出す
		var p := PackedVector2Array(); var uv := PackedVector2Array(); var s := 0.285; var o := Vector2(228, 205)
		for i in 48:
			var v := Vector2.from_angle(TAU * i / 48.0) * (r - 7.0); p.append(c + v); uv.append((o + v / s) / Vector2(face.get_size()))
		draw_colored_polygon(p, Color.WHITE, uv, face)
	if ovl_ok:
		var gl := 0.5 + 0.5 * sin(_t * 5.0)
		if full():
			for i in 3: draw_arc(c, r, 0, TAU, 64, Color(GOLD, (0.10 + 0.10 * gl)), 12.0 + 6.0 * i, true)
		for i in 4:   # 4人で一周
			var a0 := -PI / 2.0 + i * PI / 2.0 + 0.11; var a1 := a0 + PI / 2.0 - 0.22
			draw_arc(c, r, a0, a1, 20, Color(1, 1, 1, 0.16), 7.0, true)
			var k := clampf(ovl * 4.0 - i, 0.0, 1.0)
			if k > 0.01: draw_arc(c, r, a0, lerpf(a0, a1, k), 20, GOLD.lerp(Color.WHITE, 0.25 * gl) if full() else col(i), 7.0, true)
		for i in 4:   # つなぎ目の手
			var at := c + Vector2.from_angle(-PI / 2.0 + i * PI / 2.0) * r; var lit := full() or ovl * 4.0 >= i + 1 or i == 0 and ovl > 0.0
			_star(at, 9.0 if full() else 6.5, CREAM if lit else Color(0.45, 0.46, 0.60))
		if ovl >= 1.0 and not on:   # 満ちた時、光が輪を回る
			var a := _t * 4.2; draw_arc(c, r, a, a + 0.7, 16, Color(1, 1, 1, 0.9), 7.0, true)
		if _full_t < 0.5: draw_arc(c, r + 60.0 * _full_t, 0, TAU, 64, Color(GOLD, 1.0 - _full_t * 2.0), 4.0, true)
	else: draw_arc(c, r, 0, TAU, 64, Color(GOLD, 0.85), 2.5, true)
	_text("レン", Vector2(154, -88), UiKit.title_font(), 24, Color.WHITE)
	_text(str(hp_n), Vector2(404, -86), UiKit.num_font(), 27, hp_col(), true)
	var at := Vector2(148, -78)
	_bar(at, 262, 12, 1.0, Color(1, 1, 1, 0.15)); _bar(at, 262, 12, lag, RED); _bar(at, 262, 12, hp, hp_col())
	if on: _bar(Vector2(148, -61), 200, 5, 1.0, Color(1, 1, 1, 0.13)); _bar(Vector2(148, -61), 200, 5, mystic, RED.lightened(0.15)); _text("秘奥義", Vector2(356, -53), UiKit.title_font(), 13, Color(1, 0.62, 0.62))

# ---------- 金の糸
func _thread_look() -> void:
	_fade(Vector2(28, -118), 470, 84, 0.78)
	draw_line(Vector2(28, -118), Vector2(330, -118), Color(GOLD, 0.9), 1.5, true)
	_text("レン", Vector2(40, -90), UiKit.title_font(), 24, Color.WHITE)
	_text(str(hp_n), Vector2(400, -88), UiKit.num_font(), 29, hp_col(), true)
	var at := Vector2(40, -82)
	_bar(at, 370, 12, 1.0, Color(1, 1, 1, 0.15)); _bar(at, 370, 12, lag, RED); _bar(at, 370, 12, hp, hp_col())
	if not ovl_ok: return
	var x0 := 40.0; var w := 340.0; var y := -54.0
	draw_line(Vector2(x0, y), Vector2(x0 + w, y), Color(1, 1, 1, 0.20), 1.5, true)
	var n := 90; var m := int(n * ovl)
	if m > 1:
		for i in 4:
			var p := PackedVector2Array(); var cs := PackedColorArray()
			for j in m + 1:
				var u := float(j) / n
				p.append(Vector2(x0 + w * u, y + sin(u * 34.0 - _t * 2.0 + i * PI / 2.0) * (2.6 if full() else 6.0))); cs.append(GOLD.lightened(0.12 * i) if full() else col(i))
			draw_polyline_colors(p, cs, 2.6, true)
	_star(Vector2(x0 + w * ovl, y), 11.0 if full() else 7.0, CREAM)
	if full(): _star(Vector2(x0 + w + 2, y), 15.0 + 3.0 * sin(_t * 6.0), GOLD)
	if on: _bar(Vector2(40, -42), 300, 4, 1.0, Color(1, 1, 1, 0.13)); _bar(Vector2(40, -42), 300, 4, mystic, RED.lightened(0.15)); _text("秘奥義", Vector2(346, -35), UiKit.title_font(), 13, Color(1, 0.62, 0.62))

# ---------- 刃と四つの星
func _blade_look() -> void:
	var y := -66.0; var x0 := 58.0; var w := 330.0
	var bl := func(k: float, g: float, c: Color) -> void:
		if k <= 0.002: return
		var x1 := x0 + w * k; var h := 9.0 + g
		var e := 1.0 - k * 0.75
		_poly([Vector2(x0 - g, y - h), Vector2(x1, y - h * e), Vector2(minf(x1 + 14.0 * e + g, x0 + w + 16.0 + g), y), Vector2(x1, y + h * e), Vector2(x0 - g, y + h)], c)
	bl.call(1.0, 3.5, Color(NIGHT, 0.85)); bl.call(lag, 0.0, RED); bl.call(hp, 0.0, hp_col())
	_star(Vector2(x0 - 16, y), 21.0, Color(NIGHT, 0.95)); _star(Vector2(x0 - 16, y), 16.0, GOLD)
	_text("レン", Vector2(x0 + 6, y - 18), UiKit.title_font(), 24, Color.WHITE)
	_text(str(hp_n), Vector2(x0 + w - 6, y - 14), UiKit.num_font(), 29, hp_col(), true)
	if ovl_ok:
		for i in 4:
			var at := Vector2(x0 + 14 + i * 34, y + 30); var k := clampf(ovl * 4.0 - i, 0.0, 1.0)
			_star(at, 16.0, Color(NIGHT, 0.9)); _star(at, 12.5, Color(1, 1, 1, 0.16))
			if k > 0.02: _star(at, 12.5 * lerpf(0.35, 1.0, k) * (1.0 + (0.14 * sin(_t * 6.0 - i) if full() else 0.0)), GOLD if full() else col(i))
		if on: _bar(Vector2(x0 + 146, y + 27), 170, 5, 1.0, Color(NIGHT, 0.7)); _bar(Vector2(x0 + 146, y + 27), 170, 5, mystic, RED.lightened(0.15)); _text("秘奥義", Vector2(x0 + 322, y + 35), UiKit.title_font(), 13, Color(1, 0.62, 0.62))
