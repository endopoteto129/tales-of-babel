# 短命なエフェクト（ヒットスパーク・回復・ブレイクなど）
class_name Fx
extends Node2D

const FighterArt := preload("res://scripts/battle/fighter_art.gd")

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
# 残像（kind == "ghost"）用：絵のシートとコマ
var g_tex: Texture2D = null
var g_cols := 8
var g_rows := 12
var g_frame := Vector2i.ZERO
var g_flip := false
var g_rot := 0.0
var g_scale := Vector2.ONE
var quiet := false   # 仲間（AI）の技：短く、飾りを省く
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
		"ghost":
			life = 0.22
		"sweep", "rise":
			life = 0.3
		"thrust":
			life = 0.24
		"iai":
			life = 0.42
		"burst":
			life = 0.4
		"shock":
			life = 0.5
		"muzzle":
			life = 0.18
		"el_fire", "el_ice", "el_thunder", "el_wind", "el_earth", "el_light", "el_water":
			life = 0.55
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
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if PixelArt.fx("hit_star") != null:
			_draw_hit_pix()
		else:
			_draw_hit(k)
		return
	if kind == "just":
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if not PixelArt.draw_fx(self, "just", k, Vector2.ZERO, Color.WHITE):
			_draw_just(k)
		return
	if kind == "ghost":
		_draw_ghost(k)
		return
	if kind in ARTE_KINDS:
		_draw_arte(k)
		return
	var pix: Texture2D = PixelArt.tex("fx/%s.png" % kind)
	if pix:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var n: int = PixelArt.strip_frames(pix)
		# 案A：拡大は常に4倍、色は不透明のまま。消え方はコマで描く
		PixelArt.draw_strip(self, pix, min(n - 1, int(k * n)), PixelArt._snap(Vector2.ZERO), Color(color.r, color.g, color.b, 1.0), PixelArt.SCALE)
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


func ghost_of(f: Node2D) -> void:
	var fr: Dictionary = FighterArt.sheet_pose(f)
	if fr.is_empty():
		queue_free()
		return
	g_tex = fr["tex"]
	g_cols = fr["cols"]
	g_rows = fr["rows"]
	g_frame = fr["frame"]
	g_flip = fr["flip"]
	g_rot = fr["rot"]
	g_scale = fr["scale"]
	z_index = -1


func _draw_ghost(k: float) -> void:
	if g_tex == null:
		return
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var cw: float = g_tex.get_width() / float(g_cols)
	var chh: float = g_tex.get_height() / float(g_rows)
	var src := Rect2(cw * g_frame.x, chh * g_frame.y, cw, chh)
	var sz := Vector2(cw, chh) * PixelArt.SCALE
	draw_set_transform(Vector2.ZERO, g_rot, Vector2(g_scale.x * (-1.0 if g_flip else 1.0), g_scale.y) * scale_k)
	# 昔のゲームの残像：半透明にせず、1コマおきに点滅させる（一色の影絵）
	if int(t * 30.0) % 2 == 1:
		draw_set_transform(Vector2.ZERO)
		return
	draw_texture_rect_region(PixelArt.silhouette(g_tex), Rect2(Vector2(-sz.x / 2.0, -sz.y), sz), src, Color(color.r, color.g, color.b, 1.0))
	draw_set_transform(Vector2.ZERO)


# 術技の型ごとの斬撃・衝撃。PCで描いた絵（fx/arte_*.png・fx/el_*.png）があればそれを使う
const ARTE_KINDS := ["sweep", "rise", "thrust", "iai", "burst", "shock", "muzzle", "el_fire", "el_ice", "el_thunder", "el_wind", "el_earth", "el_light", "el_water"]
const ARTE_PIX := {"sweep": "arte_slash", "rise": "arte_rise", "thrust": "arte_thrust", "iai": "arte_iai", "burst": "arte_impact", "shock": "arte_shock"}


func _draw_arte(k: float) -> void:
	var pname: String = ARTE_PIX.get(kind, kind)
	var pix: Texture2D = PixelArt.tex("fx/%s.png" % pname)
	if pix:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var n: int = PixelArt.strip_frames(pix)
		var tint: Color = Color.WHITE if kind.begins_with("el_") else Color(color.r, color.g, color.b, 1.0)
		var sc: float = PixelArt.SCALE
		if kind == "rise" or kind == "iai" or kind == "sweep" or kind == "thrust":
			PixelArt.draw_strip(self, pix, mini(n - 1, int(k * n)), Vector2.ZERO, tint, sc, dir < 0)
		else:
			PixelArt.draw_strip(self, pix, mini(n - 1, int(k * n)), Vector2.ZERO, tint, sc)
		return
	var s: float = scale_k
	var e: float = 1.0 - pow(1.0 - k, 3.0)
	var a: float = 1.0 - k
	var col := Color(color.r, color.g, color.b, a)
	var white := Color(1, 1, 1, a)
	match kind:
		"sweep":
			_crescent(Vector2.ZERO, 96.0 * s, -1.9, -1.9 + 3.6 * minf(1.0, k * 3.0), 34.0 * s * a, col, white)
			_crescent(Vector2(dir * 10.0, 0), 70.0 * s, -1.4, -1.4 + 2.8 * minf(1.0, k * 3.5), 14.0 * s * a, Color(1, 1, 1, a * 0.7), Color(1, 1, 1, 0))
			_sparks(10, 60.0 * s + e * 90.0 * s, a, col)
		"rise":
			# 下から上へ振り上げる三日月
			_crescent(Vector2.ZERO, 90.0 * s, 1.6, 1.6 - 3.4 * minf(1.0, k * 3.0), 32.0 * s * a, col, white)
			for i in range(6):
				var px: float = (float(rnd[i].x) - 0.5) * 70.0 * s
				var py: float = 40.0 * s - e * (120.0 + float(rnd[i].y) * 80.0) * s
				draw_line(Vector2(px, py), Vector2(px, py + 36.0 * s), col, 3.0 * s)
		"thrust":
			var len: float = (60.0 + 160.0 * e) * s
			for i in range(5):
				var yy: float = (float(rnd[i].x) - 0.5) * 50.0 * s
				var l: float = len * (0.5 + float(rnd[i].y) * 0.5)
				draw_line(Vector2(-dir * 40.0 * s, yy), Vector2(dir * l, yy), col, (7.0 if i == 0 else 3.0) * s * a + 1.0)
			_star(Vector2(dir * len * 0.7, 0), 50.0 * s * a, 9.0 * s * a, 4, 0.0, white)
		"iai":
			# 抜けた跡に残る一本の線と、少し遅れて走る×字の斬撃
			var w: float = 420.0 * s
			var lk: float = minf(1.0, k * 4.0)
			draw_line(Vector2(-dir * w * 0.5, 0), Vector2(-dir * w * 0.5 + dir * w * lk, 0), col, 10.0 * s * a + 1.0)
			draw_line(Vector2(-dir * w * 0.5, 0), Vector2(-dir * w * 0.5 + dir * w * lk, 0), white, 3.0 * s * a + 1.0)
			if k > 0.35:
				var xk: float = clampf((k - 0.35) / 0.3, 0.0, 1.0)
				var r: float = 70.0 * s * xk
				var c2 := Vector2(dir * w * 0.3, 0)
				draw_line(c2 + Vector2(-r, -r), c2 + Vector2(r, r), col, 8.0 * s * a + 1.0)
				draw_line(c2 + Vector2(-r, r), c2 + Vector2(r, -r), col, 8.0 * s * a + 1.0)
				draw_line(c2 + Vector2(-r, -r), c2 + Vector2(r, r), white, 3.0 * s * a)
				draw_line(c2 + Vector2(-r, r), c2 + Vector2(r, -r), white, 3.0 * s * a)
		"burst":
			draw_circle(Vector2.ZERO, (30.0 + 90.0 * e) * s, Color(color.r, color.g, color.b, a * 0.35))
			_star(Vector2.ZERO, (60.0 + 80.0 * e) * s * a, 14.0 * s, 8, k * 0.6, col)
			_star(Vector2.ZERO, (36.0 + 50.0 * e) * s * a, 8.0 * s, 8, k * 0.6, white)
			_sparks(14, (40.0 + 150.0 * e) * s, a, col)
		"shock":
			# 地面を走る衝撃波（横に広い楕円の輪）と土けむり
			var rx: float = (40.0 + 240.0 * e) * s
			var ry: float = rx * 0.22
			var pts := PackedVector2Array()
			for i in range(33):
				var an: float = TAU * i / 32.0
				pts.append(Vector2(cos(an) * rx, sin(an) * ry))
			draw_polyline(pts, col, 9.0 * a * s + 1.0)
			draw_polyline(pts, white, 3.0 * a * s)
			for i in range(10):
				var side: float = -1.0 if i % 2 == 0 else 1.0
				var px2: float = side * rx * (0.6 + float(rnd[i].x) * 0.4)
				draw_circle(Vector2(px2, -float(rnd[i].y) * 40.0 * s * e), (10.0 + float(rnd[i].y) * 10.0) * s * a, Color(0.85, 0.8, 0.7, a * 0.5))
		"muzzle":
			_star(Vector2.ZERO, 46.0 * s * a, 10.0 * s, 6, 0.0, col)
			_star(Vector2.ZERO, 28.0 * s * a, 6.0 * s, 6, 0.0, white)
		"el_fire":
			for i in range(14):
				var p := Vector2((float(rnd[i].x) - 0.5) * 90.0, 20.0 - e * (60.0 + float(rnd[i].y) * 100.0)) * s
				draw_circle(p, (5.0 + float(rnd[i].y) * 6.0) * s * a, Color(1.0, 0.45 + float(rnd[i].x) * 0.4, 0.1, a))
		"el_ice":
			for i in range(8):
				var an2: float = TAU * i / 8.0 + float(rnd[i].x) * 0.3
				var v := Vector2(cos(an2), sin(an2))
				var r1: float = (20.0 + e * 80.0) * s
				var tip := v * (r1 + 26.0 * s)
				var side2 := Vector2(-v.y, v.x) * 7.0 * s
				draw_colored_polygon(PackedVector2Array([v * r1 + side2, tip, v * r1 - side2]), Color(0.75, 0.95, 1.0, a))
		"el_thunder":
			for j in range(3):
				var pts2 := PackedVector2Array()
				var x0: float = (float(rnd[j].x) - 0.5) * 120.0 * s
				for i in range(7):
					pts2.append(Vector2(x0 + (float(rnd[(i + j * 3) % 16].y) - 0.5) * 40.0 * s, -160.0 * s + i * 30.0 * s))
				if fmod(t * 30.0, 2.0) < 1.4:
					draw_polyline(pts2, Color(1.0, 1.0, 0.5, a), 5.0 * s)
					draw_polyline(pts2, Color(1, 1, 1, a), 2.0 * s)
		"el_wind":
			for i in range(4):
				var r3: float = (30.0 + i * 18.0 + e * 50.0) * s
				draw_arc(Vector2.ZERO, r3, k * 8.0 + i, k * 8.0 + i + 2.2, 16, Color(0.7, 1.0, 0.8, a), 4.0 * s)
		"el_earth":
			for i in range(9):
				var p3 := Vector2((float(rnd[i].x) - 0.5) * 140.0, 30.0 - e * (40.0 + float(rnd[i].y) * 110.0) + k * k * 160.0) * s
				draw_rect(Rect2(p3 - Vector2(7, 7) * s, Vector2(14, 14) * s), Color(0.65, 0.5, 0.3, a))
		"el_light":
			for i in range(10):
				var an3: float = TAU * i / 10.0
				var v4 := Vector2(cos(an3), sin(an3))
				draw_line(v4 * 20.0 * s, v4 * (40.0 + e * 110.0) * s, Color(1.0, 1.0, 0.85, a), 4.0 * s)
			draw_circle(Vector2.ZERO, 30.0 * s * a, Color(1, 1, 0.9, a))
		"el_water":
			for i in range(12):
				var an4: float = -PI * float(rnd[i].x)
				var p4 := Vector2(cos(an4), sin(an4)) * (30.0 + e * 100.0) * s + Vector2(0, k * k * 120.0 * s)
				draw_circle(p4, 6.0 * s * a, Color(0.45, 0.75, 1.0, a))


# 両端が細く、まん中が太い三日月。a0→a1 の角度（右向き基準。dir で左右反転）
func _crescent(c: Vector2, r: float, a0: float, a1: float, thick: float, col: Color, core: Color) -> void:
	if thick < 1.0:
		return
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var segs := 18
	for i in range(segs + 1):
		var an: float = lerpf(a0, a1, float(i) / segs)
		var w: float = maxf(0.08, sin(PI * float(i) / segs))
		var v := Vector2(cos(an) * dir, sin(an))
		outer.append(c + v * (r + thick * w * 0.5))
		inner.insert(0, c + v * (r - thick * w * 0.5))
	var poly := outer + inner
	if poly.size() >= 3:
		draw_colored_polygon(poly, col)
	if core.a > 0.0:
		var ln := PackedVector2Array()
		for i in range(segs + 1):
			var an2: float = lerpf(a0, a1, float(i) / segs)
			ln.append(c + Vector2(cos(an2) * dir, sin(an2)) * (r + thick * 0.15))
		draw_polyline(ln, core, maxf(2.0, thick * 0.22))


func _sparks(n: int, r: float, a: float, col: Color) -> void:
	for i in range(mini(n, 16)):
		var an: float = TAU * float(rnd[i].x) + i
		var v := Vector2(cos(an), sin(an))
		draw_line(v * r * 0.8, v * r, col, 3.0)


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


# ドット版の当たり：星（光・衝撃）→斬撃→輪→集中線→術の粒。どれもコマ送りで、拡大は4倍のまま
func _draw_hit_pix() -> void:
	var col := Color(color.r, color.g, color.b, 1.0)
	var big := heavy or crit
	PixelArt.draw_fx(self, "hit_star_heavy" if big and PixelArt.fx("hit_star_heavy") else "hit_star", clampf(t / 0.24, 0.0, 0.999), Vector2.ZERO, col)
	if style == "melee":
		PixelArt.draw_fx(self, "hit_slash", clampf(t / 0.2, 0.0, 0.999), Vector2.ZERO, col, dir < 0)
	if quiet:
		return
	if big or style == "magic":
		PixelArt.draw_fx(self, "hit_ring", clampf(t / 0.3, 0.0, 0.999), Vector2.ZERO, col)
	if big and t < 0.16:
		PixelArt.draw_fx(self, "hit_lines", t / 0.16, Vector2.ZERO, Color.WHITE)
	if style == "magic":
		PixelArt.draw_fx(self, "hit_magic", t / life, Vector2(0, -16), col)
	# 破片は4pxの粒にそろえ、不透明のまま落とす
	for i in range(parts.size()):
		var p: Array = parts[i]
		if t > life * 0.8 and i % 2 == 1:
			continue
		var sz := 4.0 * (2.0 if p[2] > 3.0 else 1.0)
		var pc := Color.WHITE if i % 3 == 0 else col
		draw_rect(Rect2(PixelArt._snap(p[0]), Vector2(sz, sz)), pc)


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
