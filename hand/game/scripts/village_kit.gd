# 村の家、木、小物を作る道具。全部を頂点色つきの1つの形にまとめるので、描く回数が増えない
extends RefCounted

var st := SurfaceTool.new()
var xf := Transform3D()          # 今作っている物の置き場所
var rng := RandomNumberGenerator.new()
var _n := 0
var wall_col := Color(0.86, 0.78, 0.64)   # 家の壁の色
var lit = null                             # 光る面だけを別にまとめる道具(夜や霧の町用)。なければ同じ形に入れる

func glow_box(c: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	if lit == null: box(c, s, col, rot); return
	lit.xf = xf; lit.box(c, s, col, rot)

func done_glow(parent: Node3D) -> void:
	_flat(parent, st.commit()).disable_fog = false

func _init() -> void:
	rng.seed = 11
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func at(pos: Vector3, ry := 0.0, s := 1.0) -> void:
	xf = Transform3D(Basis(Vector3.UP, ry).scaled(Vector3.ONE * s), pos)

func jit(c: Color, k := 0.06) -> Color:
	var f := 1.0 + rng.randf_range(-k, k)
	return Color(c.r * f, c.g * f, c.b * f)

# ---------- 面
func _tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, col: Color) -> void:
	if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:   # 表は時計回り
		var t := b; b = c; c = t; var u := nb; nb = nc; nc = u
	for v in [[a, na], [b, nb], [c, nc]]:
		st.set_color(col); st.set_normal(v[1]); st.add_vertex(v[0])

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	_tri(a, b, c, n, n, n, col); _tri(a, c, d, n, n, n, col)

func box(c: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	var t := xf * Transform3D(Basis.from_euler(rot), c)
	var h := s * 0.5
	for ax in 3:
		for sg in [-1.0, 1.0]:
			var n := Vector3.ZERO; n[ax] = sg
			var u := Vector3.ZERO; u[(ax + 1) % 3] = h[(ax + 1) % 3]
			var v := Vector3.ZERO; v[(ax + 2) % 3] = h[(ax + 2) % 3]
			var o: Vector3 = n * h[ax]
			quad(t * (o - u - v), t * (o + u - v), t * (o + u + v), t * (o - u + v), (t.basis * n).normalized(), col)

func beam(a: Vector3, b: Vector3, th: float, col: Color) -> void:   # a から b への角材
	var d := b - a; var z := d.normalized()
	var x := z.cross(Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).normalized()
	var keep := xf
	xf = xf * Transform3D(Basis(x, z.cross(x), z), (a + b) * 0.5)
	box(Vector3.ZERO, Vector3(th, th, d.length()), col)
	xf = keep

func cyl(c: Vector3, rt: float, rb: float, h: float, col: Color, seg := 10, rot := Vector3.ZERO) -> void:
	var t := xf * Transform3D(Basis.from_euler(rot), c)
	for i in seg:
		var a0 := TAU * i / seg; var a1 := TAU * (i + 1) / seg
		var d0 := Vector3(cos(a0), 0, sin(a0)); var d1 := Vector3(cos(a1), 0, sin(a1))
		var up := Vector3(0, h * 0.5, 0)
		var n0 := (t.basis * d0).normalized(); var n1 := (t.basis * d1).normalized()
		_tri(t * (d0 * rb - up), t * (d1 * rb - up), t * (d1 * rt + up), n0, n1, n1, col)
		_tri(t * (d0 * rb - up), t * (d1 * rt + up), t * (d0 * rt + up), n0, n1, n0, col)
		var nu := (t.basis * Vector3.UP).normalized()
		if rt > 0.01: _tri(t * up, t * (d0 * rt + up), t * (d1 * rt + up), nu, nu, nu, col)

func blob(c: Vector3, r: Vector3, lo: Color, hi: Color, seg := 9, bump := 0.12) -> void:   # でこぼこの玉(葉のかたまり、干し草、石)
	var rows := maxi(4, seg / 2 + 1); var g := []
	for j in rows + 1:
		var row := []
		var th := PI * j / rows
		for i in seg:
			var ph := TAU * i / seg + j * 0.35
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var k := 1.0 + (rng.randf_range(-bump, bump) if j > 0 and j < rows else 0.0)
			row.append([xf * (c + d * r * k), (xf.basis * (d / r)).normalized(), d.y])
		g.append(row)
	for j in rows:
		for i in seg:
			var a: Array = g[j][i]; var b: Array = g[j][(i + 1) % seg]; var e: Array = g[j + 1][i]; var f: Array = g[j + 1][(i + 1) % seg]
			for t in [[a, b, f], [a, f, e]]:
				var y: float = (t[0][2] + t[1][2] + t[2][2]) / 3.0
				var col := lo.lerp(hi, 0.0 if y < -0.15 else (0.55 if y < 0.42 else 1.0))
				_tri(t[0][0], t[1][0], t[2][0], t[0][1], t[1][1], t[2][1], col)

# ---------- 仕上げ
func done(parent: Node3D, outline := true) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; m.roughness = 0.5
	if outline:
		var o := StandardMaterial3D.new()
		o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; o.albedo_color = Color(0.13, 0.09, 0.16)
		o.cull_mode = BaseMaterial3D.CULL_FRONT; o.grow = true; o.grow_amount = 0.014
		m.next_pass = o
	var i := MeshInstance3D.new(); i.mesh = st.commit(); i.material_override = m
	parent.add_child(i)
	return i

# ---------- 家(正面は +z)
const WOOD := Color(0.36, 0.23, 0.17)
const STONE := Color(0.56, 0.51, 0.49)

func window(c: Vector3, face: Vector3, flowers := true, w := 0.78, h := 0.86) -> void:
	var keep := xf
	xf = xf * Transform3D(Basis(Vector3.UP, atan2(face.x, face.z)), c)
	glow_box(Vector3(0, 0, 0.0), Vector3(w, h, 0.05), Color(0.98, 0.82, 0.48))        # 明かりのともる窓
	glow_box(Vector3(-w * 0.22, h * 0.2, 0.02), Vector3(w * 0.3, h * 0.42, 0.03), Color(1.0, 0.93, 0.72))
	for s in [-1, 1]:
		box(Vector3(s * w * 0.5, 0, 0.04), Vector3(0.09, h + 0.09, 0.12), WOOD)
		box(Vector3(0, s * h * 0.5, 0.04), Vector3(w + 0.2, 0.09, 0.14), WOOD)
		box(Vector3(s * (w * 0.5 + 0.24), 0, 0.05), Vector3(0.36, h, 0.05), Color(0.24, 0.36, 0.44), Vector3(0, -s * 0.18, 0))
		for k in [-0.28, 0.28]: box(Vector3(s * (w * 0.5 + 0.24), h * k, 0.09), Vector3(0.34, 0.06, 0.04), Color(0.17, 0.26, 0.34), Vector3(0, -s * 0.18, 0))
	box(Vector3(0, 0, 0.04), Vector3(0.05, h, 0.06), WOOD); box(Vector3(0, 0, 0.04), Vector3(w, 0.05, 0.06), WOOD)
	if flowers:
		box(Vector3(0, -h * 0.5 - 0.16, 0.18), Vector3(w + 0.14, 0.2, 0.24), Color(0.50, 0.32, 0.22))
		for i in 6:
			var x := (i - 2.5) * w / 5.4
			blob(Vector3(x, -h * 0.5 - 0.03, 0.2), Vector3(0.1, 0.08, 0.1), Color(0.22, 0.36, 0.18), Color(0.36, 0.52, 0.24), 5)
			blob(Vector3(x + rng.randf_range(-0.03, 0.03), -h * 0.5 + 0.07 + rng.randf_range(0, 0.05), 0.24), Vector3.ONE * 0.062, Color(0.74, 0.16, 0.24), [Color(0.90, 0.28, 0.32), Color(1.0, 0.92, 0.82), Color(0.98, 0.74, 0.30)][i % 3], 5, 0.0)
	xf = keep

func house(pos: Vector3, ry: float, w: float, d: float, h: float, roof: Color, far := false) -> Vector3:
	at(pos, ry)
	var wall := wall_col; var hw := w * 0.5; var hd := d * 0.5; var rise := h * 0.78
	box(Vector3(0, h * 0.5, 0), Vector3(w, h, d), wall)
	# 妻の三角(左右の面)
	for s in [-1.0, 1.0]:
		var n := (xf.basis * Vector3(s, 0, 0)).normalized()
		_tri(xf * Vector3(s * hw, h, -hd), xf * Vector3(s * hw, h, hd), xf * Vector3(s * hw, h + rise, 0), n, n, n, wall)
	# 石積みの土台
	box(Vector3(0, 0.22, 0), Vector3(w + 0.16, 0.44, d + 0.16), STONE)
	if not far:
		for i in 11: box(Vector3(-hw + (i + 0.5) * w / 11.0, 0.14 + (i % 2) * 0.17, hd + 0.09), Vector3(w / 12.5, 0.2, 0.07), jit(Color(0.62, 0.57, 0.54), 0.12))
		for s in [-1, 1]:
			for i in 9: box(Vector3(s * (hw + 0.09), 0.14 + (i % 2) * 0.17, -hd + (i + 0.5) * d / 9.0), Vector3(0.07, 0.2, d / 10.5), jit(Color(0.62, 0.57, 0.54), 0.12))
	# 木組み
	for x in [-hw, hw]:
		for z in [-hd, hd]: box(Vector3(x, h * 0.5, z), Vector3(0.24, h, 0.24), WOOD)
	for z in [-hd, hd]:
		box(Vector3(0, h - 0.08, z), Vector3(w + 0.2, 0.2, 0.2), WOOD)
		box(Vector3(0, 0.52, z), Vector3(w, 0.15, 0.16), WOOD)
	for s in [-1.0, 1.0]:
		box(Vector3(s * hw, h - 0.08, 0), Vector3(0.2, 0.2, d), WOOD)
		box(Vector3(s * hw, 0.52, 0), Vector3(0.16, 0.15, d), WOOD)
		beam(Vector3(s * (hw + 0.02), h, 0), Vector3(s * (hw + 0.02), h + rise - 0.1, 0), 0.15, WOOD)
		beam(Vector3(s * (hw + 0.02), h + 0.05, hd * 0.55), Vector3(s * (hw + 0.02), h + rise * 0.55, 0), 0.12, WOOD)
		beam(Vector3(s * (hw + 0.02), h + 0.05, -hd * 0.55), Vector3(s * (hw + 0.02), h + rise * 0.55, 0), 0.12, WOOD)
	beam(Vector3(-hw + 0.1, 0.6, hd + 0.02), Vector3(-hw * 0.42, h - 0.15, hd + 0.02), 0.12, WOOD)
	box(Vector3(-hw * 0.42, h * 0.55, hd), Vector3(0.14, h - 0.6, 0.14), WOOD)
	for s in [-1.0, 1.0]: box(Vector3(s * hw, h * 0.55, hd * 0.05), Vector3(0.14, h - 0.6, 0.14), WOOD)
	# 扉と石段
	var dx := -hw * 0.02
	box(Vector3(dx, 1.12, hd + 0.03), Vector3(0.98, 1.9, 0.08), Color(0.46, 0.27, 0.18))
	for i in 3: box(Vector3(dx - 0.3 + i * 0.3, 1.12, hd + 0.08), Vector3(0.24, 1.82, 0.04), jit(Color(0.54, 0.33, 0.21), 0.08))
	for y in [0.6, 1.65]: box(Vector3(dx, y, hd + 0.11), Vector3(0.9, 0.09, 0.04), Color(0.24, 0.22, 0.28))
	for s in [-1, 1]: box(Vector3(dx + s * 0.55, 1.12, hd + 0.06), Vector3(0.15, 2.0, 0.18), WOOD)
	box(Vector3(dx, 2.14, hd + 0.07), Vector3(1.4, 0.18, 0.22), WOOD)
	cyl(Vector3(dx + 0.32, 1.1, hd + 0.13), 0.045, 0.045, 0.06, Color(0.92, 0.70, 0.30), 8, Vector3(PI * 0.5, 0, 0))
	box(Vector3(dx, 0.09, hd + 0.62), Vector3(1.6, 0.18, 0.5), jit(STONE)); box(Vector3(dx, 0.18, hd + 0.3), Vector3(1.35, 0.36, 0.42), jit(Color(0.64, 0.59, 0.55)))
	# 窓
	window(Vector3(hw * 0.62, h * 0.56, hd + 0.02), Vector3(0, 0, 1), not far, minf(0.78, hw * 0.4))
	for s in [-1.0, 1.0]: window(Vector3(s * (hw + 0.02), h * 0.56, hd * 0.52), Vector3(s, 0, 0), false, 0.6)
	# 軒の張り出した瓦屋根
	var over := 0.5; var ang := atan2(rise, hd); var sl := sqrt(rise * rise + hd * hd) + over
	var rows := 4 if far else 7; var cols := 5 if far else 9
	for s in [-1.0, 1.0]:
		for r in rows:
			var f := (r + 0.5) / rows * sl          # 棟からの距離
			var c := Vector3(0, h + rise + 0.09 - f * sin(ang), s * f * cos(ang))
			for q in cols:
				var tw := (w + 0.9) / cols
				var x := -(w + 0.9) * 0.5 + (q + 0.5) * tw
				var col := jit(roof, 0.1) if r % 2 == 0 else jit(roof.lightened(0.05), 0.1)
				box(c + Vector3(x, rng.randf_range(0, 0.02), 0), Vector3(tw * 0.97, 0.09, sl / rows * 1.16), col, Vector3(s * (ang - 0.07), 0, 0))
		for e in [-1.0, 1.0]:   # 破風板
			beam(Vector3(e * (hw + 0.42), h + rise + 0.05, 0), Vector3(e * (hw + 0.42), h + rise - sl * sin(ang), s * sl * cos(ang)), 0.15, WOOD)
	beam(Vector3(-hw - 0.5, h + rise + 0.14, 0), Vector3(hw + 0.5, h + rise + 0.14, 0), 0.2, roof.darkened(0.25))
	# 煙突
	var ch := Vector3(-hw * 0.55, h + rise * 0.86, -hd * 0.42)
	box(ch, Vector3(0.62, rise * 1.1, 0.62), Color(0.58, 0.44, 0.40))
	if not far:
		for i in 8: box(ch + Vector3([-0.16, 0.14][i % 2], -0.1 + i * 0.13, 0.31), Vector3(0.24, 0.09, 0.04), jit(Color(0.68, 0.50, 0.44), 0.1))
	box(ch + Vector3(0, rise * 0.55, 0), Vector3(0.8, 0.16, 0.8), Color(0.46, 0.38, 0.38))
	# 軒下のランプ
	if not far:
		beam(Vector3(dx - 0.85, 2.25, hd), Vector3(dx - 0.85, 2.25, hd + 0.36), 0.05, Color(0.2, 0.18, 0.24))
		glow_box(Vector3(dx - 0.85, 2.05, hd + 0.34), Vector3(0.18, 0.24, 0.18), Color(1.0, 0.84, 0.46))
		box(Vector3(dx - 0.85, 2.2, hd + 0.34), Vector3(0.26, 0.06, 0.26), Color(0.2, 0.18, 0.24))
	return xf * (ch + Vector3(0, rise * 0.62, 0))

# ---------- 木と小物
func tree(pos: Vector3, s: float, tone := 0.0) -> void:
	at(pos, rng.randf() * TAU, s)
	var bark := Color(0.38, 0.27, 0.21)
	cyl(Vector3(0, 0.9, 0), 0.17, 0.3, 1.8, bark, 7)
	for i in 3: beam(Vector3(0, 1.3, 0), Vector3(cos(i * 2.1) * 0.8, 2.3, sin(i * 2.1) * 0.8), 0.13, bark)
	var lo := Color(0.17, 0.32, 0.22).lerp(Color(0.34, 0.30, 0.14), tone); var hi := Color(0.46, 0.60, 0.26).lerp(Color(0.80, 0.62, 0.24), tone)
	for i in 5:
		var a := i * TAU / 5.0
		blob(Vector3(cos(a) * 0.85, 2.35 + (i % 2) * 0.35, sin(a) * 0.85), Vector3(0.92, 0.74, 0.92), lo, hi)
	blob(Vector3(0, 3.35, 0), Vector3(1.15, 0.95, 1.15), lo, hi, 10)

func bush(pos: Vector3, s: float) -> void:
	at(pos, rng.randf() * TAU, s)
	for i in 3: blob(Vector3((i - 1) * 0.42, 0.28 + (i % 2) * 0.12, rng.randf_range(-0.1, 0.1)), Vector3(0.42, 0.36, 0.4), Color(0.18, 0.33, 0.20), Color(0.44, 0.58, 0.26), 7)

func barrel(pos: Vector3, s := 1.0) -> void:
	at(pos, rng.randf(), s)
	cyl(Vector3(0, 0.22, 0), 0.4, 0.32, 0.44, Color(0.54, 0.36, 0.23), 12); cyl(Vector3(0, 0.66, 0), 0.32, 0.4, 0.44, Color(0.54, 0.36, 0.23), 12)
	for y in [0.13, 0.44, 0.75]: cyl(Vector3(0, y, 0), 0.41 if y == 0.44 else 0.375, 0.41 if y == 0.44 else 0.375, 0.07, Color(0.30, 0.29, 0.35), 12)
	cyl(Vector3(0, 0.885, 0), 0.29, 0.29, 0.02, Color(0.66, 0.47, 0.30), 12)

func crate(pos: Vector3, ry: float, s := 0.6, fill := Color(0, 0, 0, 0)) -> void:
	at(pos, ry, s)
	var w := Color(0.66, 0.47, 0.30); var e := Color(0.46, 0.31, 0.21)
	box(Vector3(0, 0.45, 0), Vector3(1, 0.86, 1), w)
	for x in [-0.5, 0.5]:
		for z in [-0.5, 0.5]: box(Vector3(x, 0.45, z), Vector3(0.14, 0.94, 0.14), e)
	for y in [0.07, 0.86]:
		for q in [-0.52, 0.52]: box(Vector3(0, y, q), Vector3(1.08, 0.13, 0.07), e); box(Vector3(q, y, 0), Vector3(0.07, 0.13, 1.08), e)
	if fill.a > 0.0:
		for i in 9: blob(Vector3((i % 3 - 1) * 0.29, 0.95 + rng.randf() * 0.05, (i / 3 - 1) * 0.29), Vector3.ONE * 0.18, fill.darkened(0.25), fill, 6, 0.03)

func fence(a: Vector3, b: Vector3) -> void:
	xf = Transform3D()
	var n := maxi(1, int(round(a.distance_to(b) / 1.1))); var c := Color(0.50, 0.36, 0.26)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		box(p + Vector3(0, 0.46, 0), Vector3(0.15, 0.92 + rng.randf_range(-0.06, 0.08), 0.15), jit(c, 0.1), Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05)))
		if i < n:
			var q := a.lerp(b, float(i + 1) / n)
			for y in [0.36, 0.72]: beam(p + Vector3(0, y + rng.randf_range(-0.03, 0.03), 0), q + Vector3(0, y + rng.randf_range(-0.03, 0.03), 0), 0.085, jit(c.lightened(0.08), 0.1))

func well(pos: Vector3) -> void:
	at(pos)
	for r in 4:
		for i in 14:
			var a := TAU * (i + (r % 2) * 0.5) / 14.0
			box(Vector3(cos(a) * 0.88, 0.1 + r * 0.2, sin(a) * 0.88), Vector3(0.24, 0.185, 0.385), jit(Color(0.60, 0.55, 0.53), 0.13), Vector3(0, -a, 0))
	for i in 14:
		var a := TAU * i / 14.0
		box(Vector3(cos(a) * 0.9, 0.86, sin(a) * 0.9), Vector3(0.36, 0.11, 0.42), jit(Color(0.70, 0.64, 0.59), 0.07), Vector3(0, -a, 0))
	cyl(Vector3(0, 0.55, 0), 0.78, 0.78, 0.02, Color(0.22, 0.38, 0.56), 16)
	for s in [-1.0, 1.0]:
		box(Vector3(s * 0.92, 1.4, 0), Vector3(0.16, 2.3, 0.16), WOOD)
		beam(Vector3(s * 0.92, 2.0, 0), Vector3(s * 0.5, 2.5, 0), 0.09, WOOD)
		for r in 3:
			for q in 5: box(Vector3(-1.2 + q * 0.6, 2.86 - r * 0.2, s * (0.13 + r * 0.24)), Vector3(0.58, 0.07, 0.34), jit(Color(0.46, 0.14, 0.17), 0.1), Vector3(s * 0.66, 0, 0))
	beam(Vector3(-1.5, 2.96, 0), Vector3(1.5, 2.96, 0), 0.13, Color(0.42, 0.12, 0.17))
	cyl(Vector3(0, 1.85, 0), 0.11, 0.11, 1.8, Color(0.52, 0.36, 0.25), 8, Vector3(0, 0, PI * 0.5))
	cyl(Vector3(0, 1.85, 0), 0.16, 0.16, 0.4, Color(0.80, 0.68, 0.46), 8, Vector3(0, 0, PI * 0.5))
	cyl(Vector3(0.1, 1.45, 0), 0.02, 0.02, 0.7, Color(0.80, 0.68, 0.46), 5)
	cyl(Vector3(0.1, 1.05, 0), 0.19, 0.15, 0.3, Color(0.58, 0.40, 0.26), 10)

func forge(pos: Vector3, ry: float) -> void:   # オルドの鍛冶場(屋根だけの小屋と炉)
	at(pos, ry)
	for x in [-1.5, 1.5]:
		box(Vector3(x, 1.25, 1.1), Vector3(0.18, 2.5, 0.18), WOOD); box(Vector3(x, 1.45, -1.1), Vector3(0.18, 2.9, 0.18), WOOD)
		beam(Vector3(x, 2.45, 1.2), Vector3(x, 2.95, -1.2), 0.15, WOOD)
	box(Vector3(0, 2.45, 1.1), Vector3(3.3, 0.16, 0.16), WOOD)
	for r in 5:
		for q in 6: box(Vector3(-1.6 + q * 0.64, 3.12 - r * 0.115, -1.25 + r * 0.62), Vector3(0.62, 0.08, 0.72), jit(Color(0.30, 0.32, 0.46), 0.1), Vector3(0.14, 0, 0))
	box(Vector3(-0.35, 0.5, -0.65), Vector3(1.7, 1.0, 0.95), STONE)
	for i in 12: box(Vector3(-1.0 + (i % 4) * 0.43, 0.17 + (i / 4) * 0.31, -0.16), Vector3(0.38, 0.26, 0.06), jit(Color(0.62, 0.55, 0.52), 0.13))
	box(Vector3(-0.35, 1.0, -0.6), Vector3(1.2, 0.06, 0.62), Color(0.18, 0.10, 0.12))
	for i in 12: blob(Vector3(-0.8 + (i % 6) * 0.18, 1.05, -0.75 + (i / 6) * 0.26), Vector3.ONE * 0.11, Color(0.80, 0.20, 0.12), [Color(1.0, 0.52, 0.16), Color(1.0, 0.80, 0.34)][i % 2], 5)
	box(Vector3(-0.35, 1.75, -0.85), Vector3(1.3, 0.5, 0.6), Color(0.46, 0.40, 0.42)); box(Vector3(-0.35, 2.6, -0.95), Vector3(0.6, 1.9, 0.5), Color(0.52, 0.45, 0.46))
	for i in 4:   # 壁に掛けた道具
		var x := 0.75 + i * 0.2
		box(Vector3(x, 1.62, -1.0), Vector3(0.05, 0.6, 0.05), Color(0.54, 0.37, 0.25)); box(Vector3(x, 1.92, -1.0), Vector3(0.15, 0.14, 0.1), Color(0.42, 0.44, 0.54))
	box(Vector3(1.05, 2.0, -1.08), Vector3(0.95, 0.1, 0.08), WOOD)

func anvil(pos: Vector3, ry: float) -> void:
	at(pos, ry)
	cyl(Vector3(0, 0.25, 0), 0.3, 0.33, 0.5, Color(0.48, 0.33, 0.23), 10)
	var i := Color(0.34, 0.36, 0.46)
	box(Vector3(0, 0.56, 0), Vector3(0.42, 0.12, 0.26), i); box(Vector3(0, 0.66, 0), Vector3(0.24, 0.12, 0.17), i); box(Vector3(0, 0.79, 0), Vector3(0.58, 0.16, 0.25), i.lightened(0.1))
	cyl(Vector3(0.42, 0.8, 0), 0.02, 0.1, 0.3, i.lightened(0.1), 8, Vector3(0, 0, -PI * 0.5))
	beam(Vector3(-0.1, 0.9, 0.05), Vector3(-0.42, 0.96, 0.16), 0.045, Color(0.58, 0.40, 0.26)); box(Vector3(-0.06, 0.92, 0.04), Vector3(0.12, 0.11, 0.2), Color(0.5, 0.52, 0.62))

func cart(pos: Vector3, ry: float) -> void:   # 干し草の荷車
	at(pos, ry)
	var w := Color(0.60, 0.42, 0.28)
	box(Vector3(0, 0.72, 0), Vector3(1.3, 0.1, 2.1), w)
	for s in [-1.0, 1.0]:
		for y in [0.88, 1.08]: box(Vector3(s * 0.66, y, 0), Vector3(0.06, 0.15, 2.1), jit(w, 0.1))
		for z in [-1.0, 0.0, 1.0]: box(Vector3(s * 0.7, 0.95, z), Vector3(0.08, 0.6, 0.09), WOOD)
		beam(Vector3(s * 0.5, 0.7, 1.0), Vector3(s * 0.42, 0.42, 2.4), 0.09, WOOD)
		for i in 12:   # 車輪
			var a := TAU * i / 12.0
			box(Vector3(s * 0.84, 0.52 + sin(a) * 0.46, -0.2 + cos(a) * 0.46), Vector3(0.1, 0.1, 0.27), WOOD, Vector3(-a + PI * 0.5, 0, 0))
			if i % 2 == 0: beam(Vector3(s * 0.84, 0.52, -0.2), Vector3(s * 0.84, 0.52 + sin(a) * 0.44, -0.2 + cos(a) * 0.44), 0.06, w)
		cyl(Vector3(s * 0.86, 0.52, -0.2), 0.11, 0.11, 0.18, Color(0.32, 0.30, 0.36), 8, Vector3(0, 0, PI * 0.5))
	for i in 6: blob(Vector3([-0.28, 0.28][i % 2], 1.1 + (0.32 if i > 3 else 0.0), -0.7 + (i / 2) * 0.62 - (0.9 if i > 3 else 0.0)), Vector3(0.48, 0.38, 0.5), Color(0.68, 0.48, 0.20), Color(0.96, 0.80, 0.42), 8, 0.16)

func garden(pos: Vector3, ry: float) -> void:   # ミナの畑
	at(pos, ry)
	for r in 3:
		box(Vector3(0, 0.07, (r - 1) * 0.8), Vector3(3.0, 0.16, 0.5), jit(Color(0.42, 0.28, 0.21), 0.06))
		for i in 6:
			var p := Vector3(-1.25 + i * 0.5, 0.24, (r - 1) * 0.8)
			if r == 1:
				blob(p, Vector3(0.2, 0.17, 0.2), Color(0.30, 0.48, 0.24), Color(0.62, 0.78, 0.40), 7, 0.18)
			else:
				for k in 4: beam(p, p + Vector3(cos(k * 1.6 + i) * 0.17, 0.26, sin(k * 1.6 + i) * 0.17), 0.045, jit(Color(0.36, 0.56, 0.25), 0.1))
				if r == 0: blob(p + Vector3(0, 0.02, 0.1), Vector3.ONE * 0.1, Color(0.72, 0.18, 0.14), Color(0.94, 0.36, 0.22), 6, 0.0)

func sprouts(pos: Vector3, ry: float) -> void:   # ミナが世話をしている、小さな苗の列
	at(pos, ry); box(Vector3(0, 0.03, 0), Vector3(0.62, 0.08, 1.25), Color(0.44, 0.30, 0.22))
	for i in 8:
		var p := Vector3(-0.15 if i % 2 else 0.15, 0.07, -0.5 + (i / 2) * 0.33)
		for s in [-1.0, 1.0]: beam(p, p + Vector3(s * 0.06, 0.13, 0.02), 0.035, jit(Color(0.45, 0.68, 0.28), 0.1))

func laundry(a: Vector3, b: Vector3) -> void:   # 物干し
	xf = Transform3D()
	for p in [a, b]: box(p + Vector3(0, 1.1, 0), Vector3(0.1, 2.2, 0.1), WOOD)
	var ry := atan2(-(b - a).z, (b - a).x); var cols := [Color(0.98, 0.95, 0.88), Color(0.72, 0.22, 0.26), Color(0.98, 0.95, 0.88), Color(0.28, 0.38, 0.58)]
	beam(a + Vector3(0, 2.1, 0), b + Vector3(0, 2.1, 0), 0.03, Color(0.85, 0.78, 0.62))
	for i in cols.size():
		var p := a.lerp(b, (i + 0.7) / (cols.size() + 0.4)); var hh := 0.75 + (i % 2) * 0.25
		box(p + Vector3(0, 2.1 - hh * 0.5, 0), Vector3(0.52, hh, 0.03), cols[i], Vector3(0.06, ry, 0))

func flags(a: Vector3, b: Vector3) -> void:   # 家と家のあいだの三角旗
	xf = Transform3D()
	var n := int(a.distance_to(b) / 0.62); var cols := [Color(0.78, 0.20, 0.24), Color(0.97, 0.90, 0.74), Color(0.26, 0.34, 0.58), Color(0.94, 0.70, 0.28)]
	var prev := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.8, 0)
		beam(prev, p, 0.025, Color(0.80, 0.70, 0.52))
		var m := prev.lerp(p, 0.5); var u := (p - prev) * 0.36; var nn := u.cross(Vector3.UP).normalized() * 0.008
		for s in [-1.0, 1.0]: _tri(m - u + nn * s, m + u + nn * s, m + Vector3(0, -0.42, 0) + nn * s, nn * s, nn * s, nn * s, cols[i % 4])
		prev = p

func sign_post(pos: Vector3, ry: float) -> void:
	at(pos, ry)
	box(Vector3(0, 0.95, 0), Vector3(0.13, 1.9, 0.13), WOOD)
	box(Vector3(0.32, 1.62, 0.06), Vector3(0.95, 0.26, 0.06), Color(0.66, 0.47, 0.30), Vector3(0, 0, 0.05)); box(Vector3(-0.28, 1.26, 0.06), Vector3(0.85, 0.24, 0.06), Color(0.60, 0.42, 0.27), Vector3(0, 0, -0.05))

func rock(pos: Vector3, s: float) -> void:
	at(pos, rng.randf() * TAU, s)
	blob(Vector3(0, 0.2, 0), Vector3(0.6, 0.4, 0.5), Color(0.38, 0.35, 0.42), Color(0.66, 0.61, 0.57), 7, 0.16)

# ---------- 遠くの山(輪郭だけの重なり)と、草、花
const VILLAGE_FAR := [[62.0, 3.5, 3.0, Color(0.36, 0.50, 0.32), 2.2], [92.0, 9.0, 9.0, Color(0.38, 0.51, 0.52), 3.0], [140.0, 17.0, 26.0, Color(0.46, 0.55, 0.72), 5.0], [190.0, 26.0, 44.0, Color(0.62, 0.67, 0.84), 6.0]]

# layers: [半径, 高さ, 起伏, 色, 細かさ]。haze = 足元がとけこむ色、base = 下の端の高さ
static func hills(parent: Node3D, layers := VILLAGE_FAR, haze := Color(0.93, 0.84, 0.74), base := -1.0) -> Array:
	var mats := []
	var nz := FastNoiseLite.new(); nz.seed = 5; nz.frequency = 1.0
	for l in layers:
		var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var N := 160
		for i in N + 1:
			var a := TAU * i / N; var d := Vector3(cos(a), 0, sin(a))
			var q: float = l[4]
			var y: float = l[1] + l[2] * (absf(nz.get_noise_3d(d.x * q, l[0], d.z * q)) * 1.3 + nz.get_noise_3d(d.x * q * 4.0, l[0], d.z * q * 4.0) * 0.25)
			var c: Color = l[3]
			s.set_color(c.lerp(haze, 0.4)); s.add_vertex(d * l[0] + Vector3(0, base, 0))
			s.set_color(c); s.add_vertex(d * l[0] + Vector3(0, y, 0))
		mats.append(_flat(parent, s.commit()))
	return mats

static func _flat(parent: Node3D, mesh: Mesh) -> StandardMaterial3D:   # 影のない平らな塗り(遠景用)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.disable_fog = true
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(mi)
	return m

# 台地の下に広がる雲の海。もくもくした輪郭を何枚も重ねる。光る縁は太陽の側だけ明るい
static func cloud_sea(parent: Node3D, sun_dir: Vector3) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 21
	var sd := Vector2(sun_dir.x, sun_dir.z).normalized()
	for l in [[150.0, 0.0, 13.0], [104.0, -4.5, 11.0], [66.0, -8.5, 7.5]]:
		var rad: float = l[0]; var puffs := []
		var n := int(TAU * rad / (l[2] * 1.15))
		for i in n:   # 高い塊と低い切れ目を作る
			var ca := TAU * i / n; var big := pow(0.5 + 0.5 * sin(ca * 5.0 + rad) * cos(ca * 3.0 - rad * 0.3), 1.6)
			puffs.append([TAU * (i + r.randf_range(-0.35, 0.35)) / n, r.randf_range(0.6, 1.3) * l[2] / rad, r.randf_range(0.55, 1.0) * l[2] * (0.16 + big * 0.95)])
		var N := 520; var tops := PackedFloat32Array(); tops.resize(N + 1)
		for i in N + 1:
			var a := TAU * i / N; var mid := int(float(i) / N * n); var top := 0.0
			for w in range(mid - 3, mid + 4):   # 近くの雲だけ見る
				var p: Array = puffs[posmod(w, n)]
				var t: float = absf(wrapf(a - p[0], -PI, PI)) / p[1]
				if t < 1.0: top = maxf(top, p[2] * sqrt(1.0 - t * t))
			tops[i] = top
		for pass_i in 2:   # 奥に明るい縁、手前に影の面
			var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in N + 1:
				var a := TAU * i / N; var top := tops[i] if pass_i == 0 else minf(tops[i] * 0.93, tops[posmod(i + 5, N)] * 0.86)
				var d := Vector3(cos(a), 0, sin(a)); var k := clampf(Vector2(d.x, d.z).dot(sd) * 0.5 + 0.5, 0.0, 1.0); k *= k
				var lit := Color(0.55, 0.42, 0.60).lerp(Color(1.0, 0.80, 0.58), k); var dark := Color(0.29, 0.24, 0.44).lerp(Color(0.66, 0.42, 0.48), k)
				var c := lit if pass_i == 0 else dark
				var y: float = l[1] + top - (0.0 if pass_i == 0 else 0.12)
				var q := rad - pass_i * 0.5
				s.set_color(c.lerp(Color(0.24, 0.20, 0.40), 0.5)); s.add_vertex(d * q + Vector3(0, -40, 0))
				s.set_color(c); s.add_vertex(d * q + Vector3(0, y, 0))
			_flat(parent, s.commit())

# 古い神殿の跡: 溝のある柱、折れて転がった胴、アーチ、がれき、台地のふちの岩
func pillar(pos: Vector3, h: float, broken: bool) -> void:
	at(pos, rng.randf() * 0.4)
	var c := Color(0.60, 0.52, 0.49); var d := Color(0.44, 0.38, 0.41)
	box(Vector3(0, 0.22, 0), Vector3(2.1, 0.44, 2.1), jit(d)); box(Vector3(0, 0.56, 0), Vector3(1.75, 0.26, 1.75), jit(c))
	cyl(Vector3(0, 0.8, 0), 0.72, 0.84, 0.24, jit(d), 14)
	var y := 0.9
	while y < h:   # 石の胴を積む
		var seg := minf(rng.randf_range(0.9, 1.3), h - y + 0.05); var k := 0.66 - 0.012 * y
		cyl(Vector3(rng.randf_range(-0.03, 0.03), y + seg * 0.5, rng.randf_range(-0.03, 0.03)), k - 0.01, k, seg - 0.05, jit(c, 0.07), 12)
		cyl(Vector3(0, y + seg - 0.02, 0), k - 0.06, k - 0.06, 0.07, d.darkened(0.25), 12)
		for i in 12:
			if (i + int(y * 3)) % 5 == 0: continue
			var a := TAU * (i + 0.5) / 12.0
			box(Vector3(cos(a) * (k - 0.02), y + seg * 0.5, sin(a) * (k - 0.02)), Vector3(0.05, seg - 0.12, 0.1), jit(c.lightened(0.08), 0.05), Vector3(0, -a, 0))
		y += seg
	if broken:
		for i in 4: blob(Vector3(cos(i * 1.7) * 0.32, h + 0.02, sin(i * 1.7) * 0.32), Vector3(0.36, rng.randf_range(0.2, 0.55), 0.34), d, c, 6, 0.2)
	else:
		cyl(Vector3(0, h + 0.12, 0), 0.86, 0.62, 0.3, jit(c), 14)
		box(Vector3(0, h + 0.42, 0), Vector3(1.9, 0.34, 1.9), jit(c)); box(Vector3(0, h + 0.68, 0), Vector3(2.15, 0.2, 2.15), jit(d))

func drum(pos: Vector3, ry: float, ln: float) -> void:   # 転がった柱
	at(pos, ry); var c := Color(0.58, 0.50, 0.48); var x := -ln * 0.5
	while x < ln * 0.5:
		var seg := minf(1.0, ln * 0.5 - x + 0.05); var off := rng.randf_range(-0.07, 0.07)
		cyl(Vector3(x + seg * 0.5, 0.58, off), 0.6, 0.6, seg - 0.05, jit(c, 0.08), 12, Vector3(0, 0, PI * 0.5))
		for s in [-1.0, 1.0]: cyl(Vector3(x + seg * 0.5 + s * (seg * 0.5 - 0.025), 0.58, off), 0.56, 0.56, 0.02, jit(c.lightened(0.05)), 12, Vector3(0, 0, -s * PI * 0.5))
		x += seg

func arch(pos: Vector3, ry: float, w: float, h: float, whole: bool) -> void:
	at(pos, ry); var c := Color(0.55, 0.47, 0.47)
	for s in [-1.0, 1.0]:
		var hh := h if s < 0 or whole else h * 0.62
		for i in int(hh / 0.62): box(Vector3(s * w * 0.5 + rng.randf_range(-0.03, 0.03), 0.31 + i * 0.62, 0), Vector3(1.5 - (i % 2) * 0.12, 0.6, 1.4), jit(c, 0.09))
	var n := 11
	for i in n:
		if not whole and i > 5: break
		var a := PI - PI * (i + 0.5) / n
		box(Vector3(cos(a) * w * 0.5, h + sin(a) * w * 0.5, 0), Vector3(1.05, PI * w * 0.5 / n * 1.12, 1.3), jit(c.lightened(0.04), 0.09), Vector3(0, 0, a))

func ruins(parent: Node3D, fort := false) -> void:
	if fort:   # 1章の旧砦: 森から見えた塔と城壁を、中庭の奥にも置く
		tower(Vector3(-12.0, 0, -28.5), 3.4, 15.0); tower(Vector3(17.0, 0, -26.0), 2.4, 9.0)
		rampart(Vector3(-15.5, 0, -27.5), Vector3(-27.0, 0, -17.0), 5.4); rampart(Vector3(-8.4, 0, -29.0), Vector3(3.0, 0, -30.0), 4.4)
		done(parent).name = "Fort"; st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)   # 章の結びで隠せるように分ける
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0; var pos := Vector3(cos(a) * 19.0, 0, sin(a) * 19.0)
		var stand := i % 3 != 0; var h := rng.randf_range(4.6, 7.2) if stand else rng.randf_range(1.6, 2.8)
		pillar(pos, h, not stand or i % 2 == 1)
		if not stand or i % 2 == 1: drum(Vector3(cos(a + 0.13) * 21.0, 0, sin(a + 0.13) * 21.0), rng.randf() * TAU, rng.randf_range(1.8, 3.6))
		for k in 3: rock(Vector3(cos(a + rng.randf_range(-0.12, 0.12)) * rng.randf_range(17.6, 21.5), -0.05, sin(a + rng.randf_range(-0.12, 0.12)) * rng.randf_range(17.6, 21.5)), rng.randf_range(0.3, 0.75))
	for q in [[0.25, true], [1.9, false], [3.3, true], [4.6, false]]:
		arch(Vector3(cos(q[0]) * 27.5, 0, sin(q[0]) * 27.5), PI * 0.5 - q[0], 5.2, 5.0, q[1])
	for i in 46:   # 台地のふちの岩
		var a := TAU * i / 46.0
		at(Vector3(cos(a) * rng.randf_range(32.4, 34.2), -0.3, sin(a) * rng.randf_range(32.4, 34.2)), rng.randf() * TAU)
		blob(Vector3.ZERO, Vector3(rng.randf_range(1.6, 3.0), rng.randf_range(0.7, 1.9), rng.randf_range(1.6, 2.6)), Color(0.30, 0.25, 0.34), Color(0.60, 0.51, 0.45), 8, 0.2)
	done(parent)
	var free := func(_p: Vector3) -> bool: return false
	_grass(parent, [Color(0.25, 0.26, 0.14), Color(0.46, 0.44, 0.19), Color(0.68, 0.56, 0.25)], 1900, 15.0, 32.0, free)
	_flowers(parent, 170, 15.5, 31.0, free, [Color(1, 0.97, 0.92), Color(1, 0.97, 0.92), Color(1.0, 0.84, 0.55)])

func meadow(parent: Node3D, blocked: Callable) -> void:
	_grass(parent, [Color(0.34, 0.41, 0.19), Color(0.50, 0.56, 0.24), Color(0.70, 0.64, 0.32)], 2600, 7.0, 27.0, blocked)
	_flowers(parent, 300, 7.6, 22.0, blocked, [Color(1, 1, 1), Color(1.0, 0.86, 0.5), Color(1.0, 0.66, 0.66), Color(0.76, 0.78, 1.0)])

func _grass(parent: Node3D, cols: Array, n: int, r0: float, r1: float, blocked: Callable) -> void:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in 7:   # 1株 = 7枚の葉
		var a := b * 2.4; var o := Vector3(cos(a), 0, sin(a)) * 0.09 * (b % 3); var side := Vector3(-sin(a), 0, cos(a)) * 0.026
		var tip := o + Vector3(cos(a) * 0.13, 0.26 + (b % 3) * 0.07, sin(a) * 0.13)
		for v in [[o - side, 0.0], [o + side, 0.0], [tip, 1.0]]:
			s.set_normal(Vector3.UP); s.set_color(Color(0.5, 0, 0)); s.set_uv(Vector2(0, v[1])); s.add_vertex(v[0])
	var gm := ShaderMaterial.new(); gm.shader = preload("res://shaders/grass.gdshader"); gm.set_shader_parameter("wind", 0.07)
	gm.set_shader_parameter("root_col", cols[0]); gm.set_shader_parameter("tip_col", cols[1]); gm.set_shader_parameter("tip_col2", cols[2])
	_scatter(parent, s.commit(), gm, n, r0, r1, blocked, [])

func _flowers(parent: Node3D, n: int, r0: float, r1: float, blocked: Callable, cols: Array) -> void:
	var k := (get_script() as GDScript).new()
	k.beam(Vector3.ZERO, Vector3(0, 0.22, 0), 0.014, Color(0.36, 0.52, 0.24))
	for i in 5: k.blob(Vector3(cos(i * TAU / 5) * 0.05, 0.225, sin(i * TAU / 5) * 0.05), Vector3(0.042, 0.018, 0.042), Color.WHITE, Color.WHITE, 5, 0.0)
	k.blob(Vector3(0, 0.24, 0), Vector3(0.032, 0.025, 0.032), Color(0.95, 0.72, 0.25), Color(1.0, 0.82, 0.34), 5, 0.0)
	var fm := StandardMaterial3D.new(); fm.vertex_color_use_as_albedo = true; fm.vertex_color_is_srgb = true; fm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	_scatter(parent, k.st.commit(), fm, n, r0, r1, blocked, cols)

func _scatter(parent: Node3D, mesh: Mesh, mat: Material, n: int, r0: float, r1: float, blocked: Callable, cols: Array) -> void:
	var ts := []; var c := Vector3.ZERO
	for i in n * 3:
		if ts.size() >= n: break
		if i % 9 == 0:   # 群れの中心
			var a := rng.randf() * TAU; var r := sqrt(rng.randf_range(r0 * r0, r1 * r1)); c = Vector3(cos(a) * r, 0, sin(a) * r)
		var p := c + Vector3(rng.randfn(0, 0.7), 0, rng.randfn(0, 0.7))
		if Vector2(p.x, p.z).length() < r0 or blocked.call(p): continue
		ts.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.75, 1.35)), p))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = cols.size() > 0; mm.mesh = mesh; mm.instance_count = ts.size()
	for i in ts.size():
		mm.set_instance_transform(i, ts[i])
		if cols.size() > 0: mm.set_instance_color(i, cols[(i / 6) % cols.size()])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(mi)

# ---------- 森: 背の高い木、倒木、石碑、シダ
func wood(pos: Vector3, s: float, tone := 0.0, low := false) -> void:   # 幹が見える高い木。low = 奥の簡単な木
	at(pos, rng.randf() * TAU, s)
	var bark := Color(0.34, 0.25, 0.22); var h := rng.randf_range(4.4, 5.6)
	cyl(Vector3(0, h * 0.5, 0), 0.2, 0.36, h, jit(bark, 0.1), 6 if low else 9)
	var lo := Color(0.12, 0.25, 0.20).lerp(Color(0.36, 0.28, 0.13), tone); var hi := Color(0.40, 0.55, 0.24).lerp(Color(0.86, 0.62, 0.24), tone)
	if low:
		blob(Vector3(0, h + 0.4, 0), Vector3(1.9, 1.5, 1.9), lo, hi.lerp(lo, 0.35), 7); return
	for i in 4:   # 根
		var a := i * TAU / 4.0 + 0.4
		beam(Vector3(cos(a) * 0.18, 0.5, sin(a) * 0.18), Vector3(cos(a) * 0.75, -0.05, sin(a) * 0.75), 0.17, bark.darkened(0.1))
	for i in 3: beam(Vector3(0, h * 0.72, 0), Vector3(cos(i * 2.1) * 1.3, h + 0.1, sin(i * 2.1) * 1.3), 0.13, bark)
	for i in 5:
		var a := i * TAU / 5.0
		blob(Vector3(cos(a) * 1.3, h + 0.1 + (i % 2) * 0.55, sin(a) * 1.3), Vector3(1.25, 0.85, 1.25), lo, hi, 8)
	blob(Vector3(0, h + 1.3, 0), Vector3(1.6, 1.15, 1.6), lo, hi, 9)

func fern(pos: Vector3, s: float) -> void:
	at(pos, rng.randf() * TAU, s)
	for i in 7:
		var a := i * TAU / 7.0; var d := Vector3(cos(a), 0, sin(a)); var w := Vector3(-d.z, 0, d.x) * 0.1
		var m := d * 0.38 + Vector3(0, 0.42, 0); var e := d * 0.85 + Vector3(0, 0.2, 0); var c := jit(Color(0.33, 0.48, 0.22), 0.12)
		for q in [1.0, -1.0]:
			var v := [xf * Vector3(0, 0.02, 0), xf * (w * q + m), xf * e, xf * m]; var cc := c if q > 0 else c.darkened(0.16)
			for t in ([[0, 1, 3], [3, 1, 2]] if q < 0 else [[0, 3, 1], [3, 2, 1]]):   # 表と裏
				_tri(v[t[0]], v[t[1]], v[t[2]], Vector3.UP, Vector3.UP, Vector3.UP, cc); _tri(v[t[0]], v[t[2]], v[t[1]], Vector3.UP, Vector3.UP, Vector3.UP, cc)

func log_tree(pos: Vector3, ry: float, ln: float) -> void:   # 苔むした倒木
	at(pos, ry)
	cyl(Vector3(0, 0.32, 0), 0.3, 0.38, ln, Color(0.38, 0.28, 0.23), 10, Vector3(0, 0, PI * 0.5))
	for s in [-1.0, 1.0]: cyl(Vector3(s * (ln * 0.5 + 0.01), 0.32, 0), 0.25, 0.25, 0.02, Color(0.72, 0.56, 0.38), 10, Vector3(0, 0, PI * 0.5))
	for i in int(ln * 1.6): blob(Vector3(-ln * 0.45 + i * 0.6, 0.6, rng.randf_range(-0.1, 0.1)), Vector3(0.42, 0.13, 0.3), Color(0.22, 0.36, 0.18), Color(0.50, 0.60, 0.26), 6)

func dead_wood(pos: Vector3, s: float) -> void:   # 影に触れて枯れた木。葉がなく、枝が折れ曲がる
	at(pos, rng.randf() * TAU, s); var c := Color(0.17, 0.13, 0.19); var h := rng.randf_range(3.6, 5.2)
	cyl(Vector3(0, h * 0.5, 0), 0.10, 0.36, h, c, 7)
	for i in 5:
		var a := i * 2.4 + rng.randf(); var y := h * (0.45 + i * 0.12); var d := Vector3(cos(a), 0, sin(a)); var e := Vector3(0, y + 0.5, 0) + d * rng.randf_range(0.9, 1.5)
		beam(Vector3(0, y, 0), e, 0.11, c); beam(e, e + d.rotated(Vector3.UP, 0.8) * 0.7 + Vector3(0, 0.75, 0), 0.06, c.lightened(0.05))
	for i in 4:
		var a := i * TAU / 4.0; beam(Vector3(cos(a) * 0.18, 0.5, sin(a) * 0.18), Vector3(cos(a) * 0.8, -0.05, sin(a) * 0.8), 0.16, c)

func plank_bridge(pos: Vector3, ln: float, w: float) -> void:   # z 方向に渡る板の橋
	at(pos); var c := Color(0.50, 0.36, 0.24)
	for i in int(ln / 0.31): box(Vector3(rng.randf_range(-0.05, 0.05), 0.045, -ln * 0.5 + 0.15 + i * 0.31), Vector3(w + rng.randf_range(-0.08, 0.12), 0.05, 0.27), jit(c, 0.13), Vector3(0, rng.randf_range(-0.03, 0.03), 0))
	for s in [-1.0, 1.0]:
		for z in [-1.0, 0.0, 1.0]: box(Vector3(s * (w * 0.5 + 0.08), 0.4, z * ln * 0.46), Vector3(0.13, 0.9, 0.13), jit(c.darkened(0.25)), Vector3(0, 0.1 * z, 0.03 * s))
		beam(Vector3(s * (w * 0.5 + 0.08), 0.76, -ln * 0.5), Vector3(s * (w * 0.5 + 0.08), 0.72, ln * 0.5), 0.09, c.darkened(0.12))
	blob(Vector3(-w * 0.5 - 0.08, 0.84, ln * 0.46), Vector3(0.13, 0.06, 0.13), Color(0.22, 0.36, 0.18), Color(0.50, 0.60, 0.26), 6)

func training(pos: Vector3, ry: float) -> void:   # 打ち込みの丸太。下から上へ、古い傷から新しい傷
	at(pos, ry); var c := Color(0.58, 0.42, 0.29)
	cyl(Vector3(0, 1.05, 0), 0.22, 0.27, 2.1, c, 10); cyl(Vector3(0, 2.11, 0), 0.20, 0.20, 0.02, Color(0.74, 0.58, 0.40), 10)
	beam(Vector3(-0.75, 1.45, 0.05), Vector3(0.75, 1.52, 0.05), 0.13, c.darkened(0.1))
	for i in 11: box(Vector3(rng.randf_range(-0.07, 0.07), 0.45 + i * 0.14, 0.235 - 0.003 * i), Vector3(0.26, 0.032, 0.03), Color(0.34, 0.24, 0.18).lerp(Color(0.88, 0.72, 0.50), i / 10.0), Vector3(0, 0, 0.5 if i % 2 else -0.45))
	for i in 3: cyl(Vector3(0, 1.36 + i * 0.05, 0), 0.245, 0.245, 0.035, Color(0.74, 0.62, 0.42), 10)
	for i in 5: box(Vector3(rng.randf_range(-0.9, 0.9), 0.03, rng.randf_range(0.3, 1.0)), Vector3(0.22, 0.03, 0.05), Color(0.70, 0.54, 0.36), Vector3(0, rng.randf() * 3.0, 0))
	cyl(Vector3(1.3, 0.22, -0.3), 0.34, 0.38, 0.44, c.darkened(0.08), 10); cyl(Vector3(1.3, 0.45, -0.3), 0.32, 0.32, 0.02, Color(0.72, 0.56, 0.38), 10)
	for i in 3: beam(Vector3(-1.35 - i * 0.16, 0.0, -0.5), Vector3(-1.15 - i * 0.12, 1.15, -0.75), 0.05, Color(0.62, 0.46, 0.30))   # 折れた木剣

func log_arch(pos: Vector3, ry: float) -> void:   # 道をまたいで倒れた大木。下をくぐる
	at(pos, ry); var c := Color(0.33, 0.25, 0.22)
	cyl(Vector3(0, 3.35, 0), 0.52, 0.80, 15.0, c, 12, Vector3(0, 0, PI * 0.5 - 0.13))
	for s in [-1.0, 1.0]:
		var y: float = 3.35 - s * 0.13 * 4.3
		for i in 4: rock_at(Vector3(s * (4.3 + (i % 2) * 0.9), 0.5 + (i / 2) * 1.1, -0.5 + (i % 2) * 0.9), 1.15 - (i / 2) * 0.2)
		cyl(Vector3(s * 4.6, y * 0.5, 0.1), 0.34, 0.5, y, c.darkened(0.08), 8)
	for i in 13:
		var x := -6.4 + i * 1.05; var y := 3.35 - x * 0.13
		blob(Vector3(x, y + 0.62, rng.randf_range(-0.15, 0.15)), Vector3(0.75, 0.2, 0.55), Color(0.20, 0.34, 0.18), Color(0.48, 0.60, 0.26), 7)
		if i % 2 == 0: beam(Vector3(x, y - 0.4, 0.45), Vector3(x + rng.randf_range(-0.1, 0.1), y - rng.randf_range(0.9, 1.5), 0.5), 0.05, Color(0.28, 0.42, 0.20))   # 垂れた蔦

func rock_at(c: Vector3, s: float) -> void:
	blob(c, Vector3(0.8, 0.62, 0.75) * s, Color(0.34, 0.32, 0.36), Color(0.58, 0.55, 0.54), 7, 0.2)

func camp(pos: Vector3, ry: float) -> void:   # 一人分の野営の跡。書き損じの紙が散らばる
	at(pos, ry); var ash := Color(0.20, 0.18, 0.19)
	cyl(Vector3(0, 0.03, 0), 0.42, 0.46, 0.06, ash, 12)
	for i in 9: rock_at(Vector3(cos(i * TAU / 9.0) * 0.55, 0.06, sin(i * TAU / 9.0) * 0.55), 0.2)
	for i in 4: beam(Vector3(cos(i * 1.6) * 0.34, 0.05, sin(i * 1.6) * 0.34), Vector3(0, 0.24, 0), 0.07, Color(0.16, 0.12, 0.12))
	for i in 3: box(Vector3(cos(i * 2.1) * 0.12, 0.09, sin(i * 2.1) * 0.12), Vector3(0.09, 0.05, 0.08), Color(0.98, 0.42, 0.18), Vector3(0, i, 0))
	cyl(Vector3(0.2, 0.2, -1.5), 0.2, 0.2, 1.7, Color(0.42, 0.26, 0.55), 10, Vector3(0, 0, PI * 0.5))   # 巻いた毛布
	for x in [-0.4, 0.7]: cyl(Vector3(x, 0.2, -1.5), 0.215, 0.215, 0.06, Color(0.86, 0.68, 0.34), 10, Vector3(0, 0, PI * 0.5))
	for i in 10: box(Vector3(rng.randf_range(-1.7, 1.7), 0.03 + 0.004 * i, rng.randf_range(0.1, 1.7)), Vector3(0.24, 0.012, 0.32), jit(Color(0.92, 0.88, 0.76), 0.05), Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * 3.0, 0))
	for i in 3: blob(Vector3(-0.9 + i * 0.3, 0.09, 0.75 - i * 0.35), Vector3(0.1, 0.09, 0.1), Color(0.76, 0.72, 0.62), Color(0.96, 0.92, 0.82), 6, 0.3)

func monument(pos: Vector3, ry: float) -> void:   # 手の形を彫った古い石碑
	at(pos, ry); var c := Color(0.56, 0.53, 0.56)
	box(Vector3(0, 0.14, 0), Vector3(1.5, 0.28, 0.9), jit(c.darkened(0.2)))
	box(Vector3(0, 1.0, 0), Vector3(1.0, 1.5, 0.34), c); cyl(Vector3(0, 1.75, 0), 0.5, 0.5, 0.34, c, 14, Vector3(PI * 0.5, 0, 0))
	var g := Color(0.93, 0.76, 0.40)
	box(Vector3(0, 1.36, 0.18), Vector3(0.26, 0.28, 0.03), g)
	for i in 4: box(Vector3(-0.1 + i * 0.066, 1.6 + (0.03 if i in [1, 2] else 0.0), 0.18), Vector3(0.048, 0.24, 0.03), g)
	box(Vector3(0.18, 1.42, 0.18), Vector3(0.05, 0.2, 0.03), g, Vector3(0, 0, -0.6))
	for i in 3: box(Vector3(0, 0.98 - i * 0.15, 0.175), Vector3(0.62 - i * 0.12, 0.035, 0.02), c.darkened(0.4))
	blob(Vector3(-0.42, 0.4, 0.2), Vector3(0.36, 0.24, 0.2), Color(0.20, 0.34, 0.18), Color(0.46, 0.58, 0.26), 6)
	blob(Vector3(0.3, 2.2, 0), Vector3(0.36, 0.1, 0.22), Color(0.20, 0.34, 0.18), Color(0.46, 0.58, 0.26), 6)

func rampart(a: Vector3, b: Vector3, h: float, th := 1.8) -> void:   # 砦の城壁(凸凹のある石積み)
	var ln := a.distance_to(b); at(a.lerp(b, 0.5), atan2(-(b - a).z, (b - a).x)); var c := Color(0.47, 0.42, 0.46)
	box(Vector3(0, h * 0.5, 0), Vector3(ln, h, th), c.darkened(0.12)); box(Vector3(0, h - 0.2, 0), Vector3(ln + 0.1, 0.3, th + 0.4), c)
	for i in int(ln / 1.5): 
		if rng.randf() < 0.82: box(Vector3(-ln * 0.5 + 0.75 + i * 1.5, h + 0.4, 0), Vector3(0.85, 0.9, th), jit(c, 0.08))
	for i in int(ln * h * 0.32):   # 浮いた石
		for q in [1.0, -1.0]: box(Vector3(rng.randf_range(-0.48, 0.48) * ln, rng.randf_range(0.3, h - 0.6), q * th * 0.5), Vector3(rng.randf_range(0.6, 1.2), 0.42, 0.12), jit(c.lightened(0.06), 0.12))
	for i in int(ln / 2.4): blob(Vector3(rng.randf_range(-0.48, 0.48) * ln, h - rng.randf_range(0.2, 1.4), th * 0.5 + 0.08), Vector3(0.75, rng.randf_range(0.5, 1.1), 0.08), Color(0.17, 0.28, 0.18), Color(0.38, 0.46, 0.22), 6)

func tower(pos: Vector3, r: float, h: float) -> void:   # 砦の塔。片側が崩れている
	at(pos, rng.randf() * TAU); var c := Color(0.45, 0.40, 0.46)
	cyl(Vector3(0, h * 0.5, 0), r * 0.94, r * 1.08, h, c.darkened(0.1), 14); cyl(Vector3(0, h, 0), r * 1.16, r * 0.98, 0.7, c, 14)
	for i in 9:
		var a := TAU * i / 9.0
		if i < 6: box(Vector3(cos(a) * r, h + 0.85, sin(a) * r), Vector3(0.5, 1.0, r * 0.42), jit(c, 0.08), Vector3(0, -a, 0))
	for i in 34:
		var a := rng.randf() * TAU; var y := rng.randf_range(0.4, h - 0.6)
		box(Vector3(cos(a) * r * 1.02, y, sin(a) * r * 1.02), Vector3(0.14, 0.44, rng.randf_range(0.6, 1.1)), jit(c.lightened(0.06), 0.12), Vector3(0, -a, 0))
	for i in 4: 
		var a := i * TAU / 4.0 + 0.5
		box(Vector3(cos(a) * r * 1.0, h * 0.66, sin(a) * r * 1.0), Vector3(0.2, 1.2, 0.36), Color(0.12, 0.09, 0.16), Vector3(0, -a, 0))

# 木もれ日: 斜めに差す光の帯
static func shafts(parent: Node3D, list: Array, col := Color(1.0, 0.88, 0.55, 0.13)) -> void:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l in list:   # [地面の位置, 幅]
		var b: Vector3 = l[0]; var up := Vector3(3.4, 8.5, 2.6)
		for dir in [Vector3(1, 0, 0), Vector3(0.5, 0, -0.87), Vector3(0.5, 0, 0.87)]:
			var w: Vector3 = dir * float(l[1])
			for row in [[0.0, 0.45, 0.25, 1.0], [0.45, 1.0, 1.0, 0.0]]:   # 下と上の端は消える
				var y0 := b + up * float(row[0]); var y1 := b + up * float(row[1]); var k0: float = row[2]; var k1: float = row[3]
				for q in [-1.0, 1.0]:
					for t in [[y0, k0], [y0 + w * q, 0.0], [y1, k1], [y1, k1], [y0 + w * q, 0.0], [y1 + w * q * 0.8, 0.0]]:
						var c := col; c.a *= t[1]; s.set_color(c); s.add_vertex(t[0])
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.disable_fog = true
	m.no_depth_test = false; m.proximity_fade_enabled = false
	var mi := MeshInstance3D.new(); mi.mesh = s.commit(); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(mi)

# 舞い落ちる葉
static func leaves(parent: Node3D, area: Vector3, n := 40) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.amount = n; p.lifetime = 7.0; p.preprocess = 7.0
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)   # 先のとがった葉。真ん中で少し折れている
	for v in [[-0.075, 0.0, 0.0], [0.0, 0.036, 0.014], [0.0, 0.0, 0.0], [0.0, 0.036, 0.014], [0.075, 0.0, 0.0], [0.0, 0.0, 0.0], [-0.075, 0.0, 0.0], [0.0, 0.0, 0.0], [0.0, -0.036, 0.014], [0.0, -0.036, 0.014], [0.0, 0.0, 0.0], [0.075, 0.0, 0.0]]: s.add_vertex(Vector3(v[0], v[1], v[2]))
	p.mesh = s.commit()
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER; m.distance_fade_min_distance = 1.0; m.distance_fade_max_distance = 2.2; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	p.material_override = m
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = area
	p.direction = Vector3(-1, -0.6, 0.2); p.spread = 25.0; p.initial_velocity_min = 0.3; p.initial_velocity_max = 0.8; p.gravity = Vector3(0, -0.08, 0)
	p.particle_flag_rotate_y = true; p.angle_min = 0.0; p.angle_max = 360.0; p.angular_velocity_min = -120.0; p.angular_velocity_max = 120.0
	var g := Gradient.new(); g.set_color(0, Color(0.95, 0.78, 0.35)); g.set_color(1, Color(0.62, 0.70, 0.30)); p.color_initial_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(p)
	return p

const FOREST_FAR := [[52.0, 4.0, 4.0, Color(0.15, 0.24, 0.21), 7.0], [70.0, 7.0, 8.0, Color(0.21, 0.30, 0.29), 5.0], [120.0, 13.0, 20.0, Color(0.30, 0.30, 0.46), 4.0], [180.0, 26.0, 40.0, Color(0.42, 0.36, 0.54), 5.0]]
const F_GRASS := [Color(0.20, 0.30, 0.16), Color(0.36, 0.48, 0.20), Color(0.62, 0.60, 0.28)]

# 戦いの舞台: 森の中の開けた場所
func glade(parent: Node3D) -> void:
	for i in 26:
		var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / 26.0; var r := rng.randf_range(18.5, 21.0)
		wood(Vector3(cos(a) * r, 0, sin(a) * r), rng.randf_range(1.0, 1.35), 0.8 if i % 6 == 2 else 0.0)
		if i % 2 == 0: bush(Vector3(cos(a + 0.1) * (r - 1.4), 0, sin(a + 0.1) * (r - 1.4)), rng.randf_range(1.0, 1.5))
		else: fern(Vector3(cos(a + 0.12) * (r - 2.0), 0, sin(a + 0.12) * (r - 2.0)), 1.2)
	for i in 44:   # 奥の茂みで地平線を隠す
		var a := TAU * i / 44.0; bush(Vector3(cos(a) * 23.5, 0, sin(a) * 23.5), rng.randf_range(2.0, 3.0))
	for ring in [[25.5, 34], [31.0, 40]]:
		for i in int(ring[1]):
			var a: float = TAU * (i + rng.randf_range(-0.3, 0.3)) / float(ring[1]); wood(Vector3(cos(a) * ring[0], 0, sin(a) * ring[0]), rng.randf_range(1.2, 1.7), 0.7 if i % 9 == 0 else 0.0, true)
	for q in [[2.3, 4.0], [5.1, 3.2]]: log_tree(Vector3(cos(q[0]) * 16.6, 0, sin(q[0]) * 16.6), q[0] + 1.4, q[1])
	for i in 8: rock(Vector3(cos(i * 0.83) * 17.4, 0, sin(i * 0.83) * 17.4), rng.randf_range(0.6, 1.2))
	done(parent)
	var free := func(_p: Vector3) -> bool: return false
	var path := func(p: Vector3) -> bool: return absf(p.x - sin(p.z * 0.35) * 0.6) < 2.9
	_grass(parent, F_GRASS, 2400, 5.0, 24.0, free)
	_grass(parent, F_GRASS, 1300, 2.5, 15.0, path)   # 戦う広場の中の草
	_flowers(parent, 200, 7.0, 21.0, free, [Color(1, 1, 1), Color(0.80, 0.80, 1.0), Color(1.0, 0.86, 0.5)])
	hills(parent, FOREST_FAR, Color(0.42, 0.40, 0.42))
	shafts(parent, [[Vector3(-9, 0, -12), 1.5], [Vector3(-3, 0, -15), 1.0], [Vector3(8, 0, -13), 1.7], [Vector3(14, 0, -3), 1.2], [Vector3(-14, 0, 1), 1.4], [Vector3(-10, 0, 11), 1.5], [Vector3(6, 0, 14), 1.4]])
	leaves(parent, Vector3(14, 3, 14)).position.y = 4.5

# ---------- 港: 桟橋、船、街灯、灯台、食卓、掲示板
func pier(a: Vector3, ln: float, w: float) -> void:   # a から -z へのびる板の桟橋
	at(a)
	var c := Color(0.50, 0.40, 0.33)
	for i in int(ln / 0.42): box(Vector3(rng.randf_range(-0.04, 0.04), -0.06, -0.2 - i * 0.42), Vector3(w + rng.randf_range(-0.1, 0.1), 0.1, 0.37), jit(c, 0.14))
	for s in [-1.0, 1.0]:
		box(Vector3(s * w * 0.42, -0.2, -ln * 0.5), Vector3(0.16, 0.18, ln), c.darkened(0.3))
		for i in int(ln / 3.0) + 1:
			cyl(Vector3(s * (w * 0.5 + 0.02), -0.5, -0.4 - i * 3.0), 0.14, 0.16, 2.5, c.darkened(0.25), 8); cyl(Vector3(s * (w * 0.5 + 0.02), 0.78, -0.4 - i * 3.0), 0.16, 0.16, 0.06, c.lightened(0.15), 8)

func boat(pos: Vector3, ry: float, col: Color, sail := true) -> void:   # 小さな漁船
	at(pos, ry); var wd := Color(0.44, 0.30, 0.22); var N := 9
	var pt := func(i: int, s: float, y: float) -> Vector3:   # 舷側の形。前と後ろがすぼまる
		var t := float(i) / N * 2.0 - 1.0; var bw := 1.05 * pow(maxf(0.0, 1.0 - pow(absf(t), 2.6)), 0.6)
		return Vector3(s * bw * (0.62 + 0.38 * y), -0.35 + y * (0.95 + 0.38 * t * t), t * 2.6)
	for i in N:
		for s in [-1.0, 1.0]:
			for q in [[0.0, 0.55, wd.darkened(0.2)], [0.55, 0.85, col], [0.85, 1.0, Color(0.92, 0.88, 0.80)]]:
				var v := [xf * pt.call(i, s, q[0]), xf * pt.call(i + 1, s, q[0]), xf * pt.call(i + 1, s, q[1]), xf * pt.call(i, s, q[1])]
				var n: Vector3 = xf.basis * Vector3(s, 0.1, 0)
				quad(v[0], v[1], v[2], v[3], n.normalized(), q[2])
				var iw: Vector3 = n.normalized() * -0.06; quad(v[0] + iw, v[1] + iw, v[2] + iw, v[3] + iw, -n.normalized(), wd)
		quad(xf * pt.call(i, -1.0, 0.45), xf * pt.call(i, 1.0, 0.45), xf * pt.call(i + 1, 1.0, 0.45), xf * pt.call(i + 1, -1.0, 0.45), Vector3.UP, jit(Color(0.56, 0.42, 0.32), 0.08))
	for z in [-1.0, 0.9]: box(Vector3(0, 0.36, z), Vector3(1.75, 0.09, 0.34), Color(0.62, 0.46, 0.33))
	if sail:   # 帆はたたんである
		cyl(Vector3(0, 2.2, -0.35), 0.05, 0.09, 4.0, wd, 8); cyl(Vector3(0, 1.25, 0.75), 0.05, 0.05, 2.5, wd, 6, Vector3(PI * 0.5, 0, 0))
		for i in 6: blob(Vector3(0, 1.42 + (i % 2) * 0.05, -0.2 + i * 0.38), Vector3(0.15, 0.17, 0.42), Color(0.66, 0.62, 0.58), Color(0.94, 0.90, 0.82), 6)
		for z in [-2.4, 2.4]: beam(Vector3(0, 4.1, -0.35), Vector3(0, 0.85, z), 0.025, Color(0.30, 0.26, 0.28))

func lamp(pos: Vector3, ry := 0.0) -> Vector3:   # 街灯
	at(pos, ry); var ir := Color(0.17, 0.18, 0.26)
	cyl(Vector3(0, 0.15, 0), 0.13, 0.2, 0.3, ir, 8); cyl(Vector3(0, 1.6, 0), 0.05, 0.07, 2.9, ir, 8)
	beam(Vector3(0, 2.95, 0), Vector3(0.55, 3.15, 0), 0.06, ir); beam(Vector3(0, 2.6, 0), Vector3(0.4, 3.08, 0), 0.04, ir)
	glow_box(Vector3(0.55, 2.82, 0), Vector3(0.24, 0.34, 0.24), Color(1.0, 0.86, 0.52))
	for sx in [-0.13, 0.13]:
		for sz in [-0.13, 0.13]: box(Vector3(0.55 + sx, 2.82, sz), Vector3(0.035, 0.38, 0.035), ir)
	cyl(Vector3(0.55, 3.08, 0), 0.03, 0.24, 0.16, ir, 8); box(Vector3(0.55, 2.62, 0), Vector3(0.3, 0.05, 0.3), ir)
	return xf * Vector3(0.55, 2.8, 0)

func lighthouse(pos: Vector3, s: float) -> void:   # 灯りの消えた灯台
	at(pos, 0.4, s); var w := Color(0.80, 0.80, 0.82); var bl := Color(0.24, 0.32, 0.50)
	for i in 6: cyl(Vector3(0, 0.9 + i * 1.8, 0), 1.55 - (i + 1) * 0.12, 1.55 - i * 0.12, 1.8, w if i % 2 == 0 else bl, 18)
	cyl(Vector3(0, 10.95, 0), 1.35, 1.0, 0.35, w, 18); cyl(Vector3(0, 11.2, 0), 1.4, 1.4, 0.14, bl.darkened(0.3), 18)
	for i in 12: beam(Vector3(cos(i * TAU / 12) * 1.3, 11.2, sin(i * TAU / 12) * 1.3), Vector3(cos(i * TAU / 12) * 1.3, 11.9, sin(i * TAU / 12) * 1.3), 0.05, bl.darkened(0.4))
	cyl(Vector3(0, 11.9, 0), 1.34, 1.34, 0.05, bl.darkened(0.4), 18)
	cyl(Vector3(0, 12.0, 0), 0.72, 0.72, 1.5, Color(0.13, 0.15, 0.24), 10)
	for i in 8: beam(Vector3(cos(i * TAU / 8) * 0.76, 11.2, sin(i * TAU / 8) * 0.76), Vector3(cos(i * TAU / 8) * 0.76, 12.8, sin(i * TAU / 8) * 0.76), 0.07, bl)
	cyl(Vector3(0, 13.25, 0), 0.05, 1.05, 0.95, Color(0.46, 0.18, 0.20), 16); blob(Vector3(0, 13.85, 0), Vector3.ONE * 0.16, bl, w, 7, 0.0)
	for y in [2.6, 5.4, 8.2]: box(Vector3(0, y, 1.45 - y * 0.066), Vector3(0.36, 0.6, 0.16), Color(0.14, 0.15, 0.24))
	box(Vector3(0, 0.95, 1.52), Vector3(0.8, 1.7, 0.16), Color(0.36, 0.24, 0.20))

func board(pos: Vector3, ry: float) -> void:   # 尋ね人の張り紙でいっぱいの掲示板
	at(pos, ry)
	for s in [-1.0, 1.0]: box(Vector3(s * 1.05, 0.95, 0), Vector3(0.14, 1.9, 0.14), WOOD)
	box(Vector3(0, 1.25, 0), Vector3(2.0, 1.15, 0.08), Color(0.56, 0.42, 0.30)); box(Vector3(0, 1.98, 0.04), Vector3(2.5, 0.1, 0.5), Color(0.30, 0.34, 0.46), Vector3(0.25, 0, 0))
	for i in 15:
		var c := Vector3(-0.8 + (i % 5) * 0.4 + rng.randf_range(-0.05, 0.05), 0.92 + (i / 5) * 0.34 + rng.randf_range(-0.04, 0.04), 0.05 + (i % 3) * 0.006); var rz := rng.randf_range(-0.14, 0.14)
		box(c, Vector3(0.28, 0.33, 0.012), jit(Color(0.92, 0.87, 0.74), 0.08), Vector3(0, 0, rz))
		box(c + Vector3(0, 0.05, 0.008), Vector3(0.13, 0.13, 0.006), Color(0.42, 0.36, 0.40), Vector3(0, 0, rz)); box(c + Vector3(0, -0.09, 0.008), Vector3(0.2, 0.02, 0.006), Color(0.42, 0.36, 0.40), Vector3(0, 0, rz))

func table_set(pos: Vector3, ry: float) -> void:   # 食べかけの食卓。椅子が一つ倒れている
	at(pos, ry); var c := Color(0.55, 0.38, 0.26)
	box(Vector3(0, 0.74, 0), Vector3(1.7, 0.08, 0.95), c)
	for sx in [-0.72, 0.72]:
		for sz in [-0.36, 0.36]: box(Vector3(sx, 0.36, sz), Vector3(0.09, 0.72, 0.09), c.darkened(0.2))
	box(Vector3(0, 0.785, 0), Vector3(0.5, 0.015, 1.1), Color(0.78, 0.30, 0.28))
	for q in [[-0.5, 0.22], [0.5, 0.2], [0.45, -0.24]]:
		cyl(Vector3(q[0], 0.82, q[1]), 0.15, 0.09, 0.09, Color(0.92, 0.89, 0.82), 12); cyl(Vector3(q[0], 0.862, q[1]), 0.125, 0.125, 0.012, Color(0.86, 0.52, 0.22), 12)
		box(Vector3(q[0] + 0.22, 0.79, q[1]), Vector3(0.03, 0.02, 0.2), Color(0.7, 0.7, 0.76))
	blob(Vector3(-0.1, 0.86, -0.15), Vector3(0.2, 0.09, 0.11), Color(0.62, 0.38, 0.18), Color(0.88, 0.62, 0.32), 7)
	cyl(Vector3(-0.55, 0.84, -0.2), 0.06, 0.06, 0.12, Color(0.4, 0.5, 0.62), 10, Vector3(0, 0.4, PI * 0.5))   # 倒れたコップ
	var chair := func(t: Transform3D) -> void:
		var keep := xf; xf = xf * t
		box(Vector3(0, 0.44, 0), Vector3(0.44, 0.06, 0.44), c.lightened(0.08)); box(Vector3(0, 0.76, 0.2), Vector3(0.44, 0.5, 0.05), c.lightened(0.05))
		for sx in [-0.18, 0.18]:
			for sz in [-0.18, 0.18]: box(Vector3(sx, 0.22, sz), Vector3(0.05, 0.44, 0.05), c.darkened(0.15))
		xf = keep
	chair.call(Transform3D(Basis(), Vector3(0.45, 0, 0.8))); chair.call(Transform3D(Basis(Vector3.UP, PI), Vector3(0.4, 0, -0.8)))
	chair.call(Transform3D(Basis(Vector3.RIGHT, PI * 0.5) , Vector3(-0.55, 0.25, 0.75)))

func bollard(pos: Vector3) -> void:   # 船をつなぐ杭と、巻いた縄
	at(pos, rng.randf() * TAU)
	cyl(Vector3(0, 0.25, 0), 0.15, 0.19, 0.5, Color(0.22, 0.23, 0.32), 10); cyl(Vector3(0, 0.53, 0), 0.22, 0.2, 0.1, Color(0.27, 0.28, 0.38), 10)
	for i in 3: cyl(Vector3(0.5, 0.05 + i * 0.07, 0.1), 0.24 - i * 0.02, 0.26 - i * 0.02, 0.07, jit(Color(0.70, 0.58, 0.40), 0.1), 12)

func net(pos: Vector3, ry: float) -> void:   # 干した漁網と浮き
	at(pos, ry)
	for s in [-1.3, 1.3]: beam(Vector3(s, 0, 0), Vector3(s, 1.8, 0), 0.09, WOOD)
	beam(Vector3(-1.4, 1.75, 0), Vector3(1.4, 1.75, 0), 0.08, WOOD)
	var nc := Color(0.36, 0.52, 0.50); var pt := func(x: float, y: float) -> Vector3:   # たるんだ網の面
		return Vector3(x * (1.25 - 0.12 * y), 1.72 - y * (1.45 - 0.35 * x * x), 0.05 + y * 0.22)
	for i in 13:   # 斜めの目
		for j in 7:
			var x := -1.0 + i / 6.0; var y := j / 7.0
			if i < 12: beam(pt.call(x, y), pt.call(x + 1.0 / 6.0, y + 1.0 / 7.0), 0.022, nc)
			if i > 0: beam(pt.call(x, y), pt.call(x - 1.0 / 6.0, y + 1.0 / 7.0), 0.022, nc)
	for i in 12: beam(pt.call(-1.0 + i / 6.0, 1.0), pt.call(-1.0 + (i + 1) / 6.0, 1.0), 0.05, Color(0.72, 0.62, 0.44))
	for i in 4: blob(pt.call(-0.85 + i * 0.57, 1.0), Vector3(0.12, 0.09, 0.09), Color(0.6, 0.3, 0.2), Color(0.95, 0.58, 0.28), 7, 0.0)

# 流れる霧のかたまり
static func mist(parent: Node3D, area: Vector3, col: Color, n := 16) -> void:
	var p := CPUParticles3D.new(); p.amount = n; p.lifetime = 16.0; p.preprocess = 16.0
	var q := QuadMesh.new(); q.size = Vector2(9, 3.2); p.mesh = q
	var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(0.5, 0.0); g.width = 64; g.height = 64
	var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 1)); gr.set_color(1, Color(1, 1, 1, 0)); g.gradient = gr
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_texture = g; m.albedo_color = col; m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.disable_fog = true
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; m.distance_fade_min_distance = 2.5; m.distance_fade_max_distance = 9.0
	p.material_override = m
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = area
	p.direction = Vector3(1, 0, 0.1); p.spread = 10.0; p.gravity = Vector3.ZERO; p.initial_velocity_min = 0.25; p.initial_velocity_max = 0.6; p.scale_amount_min = 0.7; p.scale_amount_max = 1.5
	var f := Gradient.new(); f.set_color(0, Color(1, 1, 1, 0)); f.set_color(1, Color(1, 1, 1, 0)); f.add_point(0.3, Color(1, 1, 1, 1)); f.add_point(0.7, Color(1, 1, 1, 1)); p.color_ramp = f
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(p); p.position.y = area.y
