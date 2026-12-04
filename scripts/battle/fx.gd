# 短命なエフェクト（ヒットスパーク・回復・ブレイクなど）
class_name Fx
extends Node2D

var kind := "spark"
var color := Color.WHITE
var t := 0.0
var life := 0.3
var rnd: Array = []
var scale_k := 1.0
# 打撃の演出（kind == "hit"）用
var dir := 1
var style := "melee"   # melee / magic / shot
var heavy := false
var crit := false
var ang0 := 0.0
var parts: Array = []  # 飛び散る破片 [位置, 速度, 大きさ]
var realtime := false  # ヒットストップ中も止めずに動かす（ジャストの光）


func setup(k: String, pos: Vector2, c: Color, s: float = 1.0) -> void:
	kind = k
	position = pos
	color = c
	scale_k = s
	match k:
		"spark":
			life = 0.22
		"crit":
			life = 0.35
		"heal":
			life = 0.9
		"break":
			life = 0.6
		"ring":
			life = 0.5
		"guard":
			life = 0.25
		"dust":
			life = 0.4
		"buff":
			life = 0.9
		"hit":
			life = 0.42
		"just":
			life = 0.45
			realtime = true
			z_index = 30
	for i in range(16):
		rnd.append(Vector2(randf(), randf()))


# 当たりの演出。斬撃の弧・衝撃の星・衝撃波の輪・破片を重ねて、手応えを出す
func setup_hit(pos: Vector2, c: Color, d: int, st: String, hv: bool, cr: bool) -> void:
	setup("hit", pos, c, 1.0)
	dir = d
	style = st
	heavy = hv
	crit = cr
	scale_k = 1.35 if hv else 1.0
	if cr:
		scale_k *= 1.15
		life = 0.5
	ang0 = randf_range(-0.6, 0.6)
	var n := 14 if hv else 8
	for i in range(n):
		var a := randf_range(-1.1, 1.1) + (0.0 if d > 0 else PI)
		var sp := randf_range(260.0, 620.0) * scale_k
		parts.append([Vector2.ZERO, Vector2(cos(a), sin(a) - 0.5) * sp, 3.0 * float(randi_range(1, 2 if hv else 1))])


func tick(dt: float) -> void:
	t += dt
	for p in parts:
		p[1].y += 1500.0 * dt
		p[0] += p[1] * dt
	if t >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k = t / life
	var a = 1.0 - k
	var c = Color(color.r, color.g, color.b, a)
	# ドット絵のエフェクト（正方形のコマを横に並べた画像。白〜灰色で描き、ここで属性の色を乗せる）
	if kind == "hit":
		_draw_hit(k)
		return
	if kind == "just":
		_draw_just(k)
		return
	var pix: Texture2D = PixelArt.tex("fx/%s.png" % kind)
	if pix:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var n: int = PixelArt.strip_frames(pix)
		# 当たった相手（特にボス）が隠れないよう、少し透かして描く
		PixelArt.draw_strip(self, pix, min(n - 1, int(k * n)), Vector2.ZERO, Color(color.r, color.g, color.b, 0.78 - 0.3 * k), PixelArt.SCALE * scale_k)
		return
	match kind:
		"spark", "crit":
			var n = 8 if kind == "spark" else 12
			var r = (20.0 + k * 40.0) * scale_k
			for i in range(n):
				var ang = TAU * i / n + rnd[i].x
				var l: float = r * (0.6 + rnd[i].y * 0.6)
				draw_line(Vector2(cos(ang), sin(ang)) * l * 0.3, Vector2(cos(ang), sin(ang)) * l, c, 3.0 * scale_k)
			draw_circle(Vector2.ZERO, 14 * (1.0 - k) * scale_k, Color(1, 1, 1, a))
			if kind == "crit":
				draw_arc(Vector2.ZERO, r * 1.2, 0, TAU, 24, c, 4.0)
		"heal":
			for i in range(10):
				var p = Vector2((rnd[i].x - 0.5) * 60, -k * 90 * (0.5 + rnd[i].y))
				draw_circle(p, 4 + rnd[i].y * 3, c)
			draw_arc(Vector2(0, 10), 30 + k * 20, 0, TAU, 24, Color(c.r, c.g, c.b, a * 0.6), 3.0)
		"buff":
			for i in range(8):
				var p2 = Vector2((rnd[i].x - 0.5) * 50, 20 - k * 100 * (0.5 + rnd[i].y))
				draw_line(p2, p2 + Vector2(0, -12), c, 3.0)
		"break":
			var r2 = 30 + k * 120
			draw_arc(Vector2.ZERO, r2, 0, TAU, 32, c, 8.0 * a)
			for i in range(10):
				var ang2 = TAU * i / 10.0
				draw_rect(Rect2(Vector2(cos(ang2), sin(ang2)) * r2 * 0.8 - Vector2(4, 4), Vector2(8, 8)), c)
		"ring":
			draw_arc(Vector2.ZERO, (20 + k * 80) * scale_k, 0, TAU, 32, c, 5.0 * a)
		"guard":
			draw_arc(Vector2.ZERO, 30 + k * 20, -1.0, 1.0, 12, c, 6.0)
		"dust":
			for i in range(6):
				draw_circle(Vector2((rnd[i].x - 0.5) * 60 * (0.5 + k), -k * 20 * rnd[i].y), 6 * a, Color(0.8, 0.75, 0.7, a * 0.5))


# ジャストガード／回避の光：白い閃光、放射する光の筋、広がるひし形の枠
func _draw_just(k: float) -> void:
	var a: float = 1.0 - k
	var e: float = 1.0 - pow(1.0 - k, 3.0)
	# 閃光（最初の一瞬だけ強く）
	var fl: float = clampf(1.0 - k * 3.5, 0.0, 1.0)
	if fl > 0.0:
		draw_circle(Vector2.ZERO, 70.0 * scale_k * (0.6 + e), Color(1, 1, 1, 0.55 * fl))
		draw_circle(Vector2.ZERO, 34.0 * scale_k, Color(1, 1, 1, 0.9 * fl))
	# 光の筋
	for i in range(12):
		var ang: float = TAU * i / 12.0 + rnd[i].x * 0.2
		var l0: float = (30.0 + e * 60.0) * scale_k
		var l1: float = l0 + (60.0 + rnd[i].y * 80.0) * scale_k * (1.0 - k * 0.6)
		var w: float = (5.0 if i % 3 == 0 else 2.5) * a * scale_k
		var d := Vector2(cos(ang), sin(ang))
		draw_line(d * l0, d * l1, Color(color.r, color.g, color.b, a), w)
	# ひし形の枠（二重）
	for j in range(2):
		var r: float = (40.0 + e * (110.0 + j * 50.0)) * scale_k
		var pts := PackedVector2Array([Vector2(0, -r), Vector2(r * 0.8, 0), Vector2(0, r), Vector2(-r * 0.8, 0), Vector2(0, -r)])
		draw_polyline(pts, Color(1, 1, 1, a * (0.9 - j * 0.35)), (6.0 - j * 2.0) * a + 1.0)


func _q(v: Vector2) -> Vector2:
	# ドットの粒（3px）にそろえる
	return (v / 3.0).round() * 3.0


func _star(c: Vector2, r_long: float, r_short: float, spikes: int, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(spikes * 2):
		var a := rot + PI * i / spikes
		var r := r_long if i % 2 == 0 else r_short
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, col)


func _draw_hit(k: float) -> void:
	var s := scale_k
	var col := color
	var white := Color(1, 1, 1)
	var dk: float = clamp(t / 0.07, 0.0, 1.0)          # 立ち上がり
	var fade: float = clamp(1.0 - (t - 0.08) / (life - 0.08), 0.0, 1.0)
	# 1) 一瞬の白い閃光（最初の数コマだけ大きく）
	if t < 0.06:
		var r0 := (46.0 if heavy else 30.0) * s * (1.0 - t / 0.06 * 0.4)
		_star(Vector2.ZERO, r0 * 1.5, r0 * 0.35, 4, PI / 4.0, Color(1, 1, 1, 0.95))
		draw_circle(Vector2.ZERO, r0 * 0.7, Color(1, 1, 1, 0.9))
	# 2) 斬撃の弧（近接）
	if style == "melee":
		var sweep: float = clamp(t / 0.09, 0.15, 1.0)
		var r1 := 62.0 * s
		var a_from := ang0 - 1.3
		var a_to := a_from + 2.6 * sweep
		var thick := 16.0 * s * fade
		if thick > 1.0:
			var outer := PackedVector2Array()
			var inner := PackedVector2Array()
			var segs := 14
			for i in range(segs + 1):
				var a := lerpf(a_from, a_to, float(i) / segs)
				var w := maxf(0.1, sin(PI * float(i) / segs))   # 両端は細く、まん中が太い三日月
				var v := Vector2(cos(a), sin(a))
				v.x *= dir   # 振った向きへふくらむ三日月（以前は逆向きだった）
				outer.append(v * (r1 + thick * w * 0.5))
				inner.insert(0, v * (r1 - thick * w * 0.5))
			var poly := outer + inner
			if poly.size() >= 3:
				draw_colored_polygon(poly, Color(col.r, col.g, col.b, 0.85 * fade))
				# 白い芯
				var core := PackedVector2Array()
				for i in range(segs + 1):
					var a2 := lerpf(a_from, a_to, float(i) / segs)
					var v2 := Vector2(cos(a2), sin(a2))
					v2.x *= dir
					core.append(_q(v2 * r1))
				draw_polyline(core, Color(1, 1, 1, fade), max(2.0, 5.0 * s * fade))
	# 3) 衝撃の星（とがった十字）。強い当たりほど大きく、長く残る
	var pop: float = (1.0 - pow(1.0 - dk, 3.0)) * (1.0 - clamp((t - 0.1) / 0.14, 0.0, 1.0))
	if pop > 0.01:
		var r2 := (40.0 if heavy else 26.0) * s * pop
		var rot := ang0 + (0.4 if crit else 0.0)
		_star(Vector2.ZERO, r2 * 1.8, r2 * 0.32, 4 if not crit else 6, rot, Color(col.r, col.g, col.b, 0.95))
		_star(Vector2.ZERO, r2 * 1.2, r2 * 0.2, 4 if not crit else 6, rot, Color(1, 1, 1, 0.95))
	# 4) 衝撃波の輪（強い当たり・術・会心）
	if heavy or crit or style == "magic":
		var rk: float = clamp(t / 0.3, 0.0, 1.0)
		var rr := (24.0 + 110.0 * (1.0 - pow(1.0 - rk, 2.0))) * s
		var ring_a := (1.0 - rk) * 0.9
		if ring_a > 0.02:
			draw_arc(Vector2.ZERO, rr, 0, TAU, 28, Color(col.r, col.g, col.b, ring_a), max(2.0, 10.0 * (1.0 - rk)))
			draw_arc(Vector2.ZERO, rr * 0.8, 0, TAU, 28, Color(1, 1, 1, ring_a * 0.6), max(1.0, 4.0 * (1.0 - rk)))
	# 5) 集中線（強い当たり・会心）
	if (heavy or crit) and t < 0.14:
		var lk := t / 0.14
		for i in range(10):
			var a3: float = TAU * i / 10.0 + float(rnd[i].x) * 0.5
			var r_in := (50.0 + 60.0 * lk) * s
			var r_out: float = r_in + (60.0 + float(rnd[i].y) * 70.0) * s * (1.0 - lk)
			var v3 := Vector2(cos(a3), sin(a3))
			draw_line(_q(v3 * r_in), _q(v3 * r_out), Color(1, 1, 1, 0.85 * (1.0 - lk)), 3.0)
	# 6) 術は光の粒が舞い上がる
	if style == "magic":
		for i in range(10):
			var px: float = (float(rnd[i].x) - 0.5) * 120.0 * s
			var py: float = -k * 120.0 * (0.4 + float(rnd[i].y)) + 20.0
			var sz := 6.0 if i % 3 == 0 else 3.0
			draw_rect(Rect2(_q(Vector2(px, py)) - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), Color(col.r, col.g, col.b, 1.0 - k) if i % 2 == 0 else Color(1, 1, 1, 1.0 - k))
	# 7) 破片（重力で落ちる四角い粒）
	for i in range(parts.size()):
		var p: Array = parts[i]
		var sz2: float = p[2]
		var pc := white if i % 3 == 0 else col
		draw_rect(Rect2(_q(p[0]) - Vector2(sz2, sz2) / 2.0, Vector2(sz2, sz2)), Color(pc.r, pc.g, pc.b, 1.0 - k))
