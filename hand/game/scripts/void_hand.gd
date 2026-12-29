# ノクス王の「拒む手」。裂け目から伸びてくる巨大な黒い籠手(指の節ごとに動く)
# 向き: 指は +Y、手のひらは +Z、親指は +X。大きさは手首から中指の先までが約 1
class_name VoidHand
extends Node3D

const Kit := preload("res://scripts/village_kit.gd")
const IRON := Color(0.27, 0.26, 0.35)
const IRON_HI := Color(0.46, 0.44, 0.58)
const DARK := Color(0.17, 0.14, 0.23)
const GOLD := Color(0.80, 0.64, 0.38)
const VOID := Color(0.70, 0.42, 1.0)

var mat := ShaderMaterial.new()
var ink := ShaderMaterial.new()
var fingers: Array = []      # [[節1, 節2, 節3], ...] 人差し指から小指、最後が親指
var arm: Node3D
var core: MeshInstance3D
var core_mat: StandardMaterial3D
var curl: Array = [0.2, 0.2, 0.2, 0.2, 0.2]   # 指ごとの曲がり(0=開く、1=握る)
var spread := 0.5
var tremble := 0.0
var _t := 0.0

func _init() -> void:
	mat.shader = preload("res://shaders/void_hand.gdshader")
	ink.shader = preload("res://shaders/void_hand_ink.gdshader")
	mat.next_pass = ink
	_palm()
	var spec := [[0.150, 0.455, 0.60, 0.054], [0.052, 0.480, 0.67, 0.057], [-0.050, 0.465, 0.61, 0.054], [-0.146, 0.425, 0.48, 0.047]]
	for s in spec: fingers.append(_finger(Vector3(s[0], s[1], 0.0), s[2], s[3], self))
	var th := Node3D.new(); add_child(th); th.position = Vector3(0.165, 0.13, 0.035); th.basis = Basis.from_euler(Vector3(0.25, -0.75, -0.72))
	fingers.append(_finger(Vector3.ZERO, 0.56, 0.064, th))
	arm = Node3D.new(); add_child(arm); _arm()
	core = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.62, 0.62); core.mesh = q
	core_mat = StandardMaterial3D.new(); core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; core_mat.albedo_texture = _soft(); core_mat.albedo_color = Color(0.72, 0.30, 1.0, 0.0)
	core.material_override = core_mat; core.position = Vector3(0, 0.27, 0.13); core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(core)

static func _soft() -> GradientTexture2D:
	var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(0.5, 0.0); g.width = 128; g.height = 128
	var r := Gradient.new(); r.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0]); r.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 0.9, 1, 0.8), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
	g.gradient = r
	return g

# 断面: [y, 横の半径, 厚みの半径, 奥へのずれ, 色]。甲の側(-Z)に稜線を立てる
static func _pt(s: Array, a: float) -> Vector3:
	var c := cos(a); var n := sin(a)
	var k := 1.0 + 0.16 * pow(maxf(0.0, -n), 6.0)
	return Vector3(signf(c) * pow(absf(c), 0.82) * s[1], s[0] - (s[5] * pow(absf(n), 3.0) if s.size() > 5 else 0.0), signf(n) * pow(absf(n), 0.82) * s[2] * k + s[3])

static func loft(k, secs: Array, seg := 16) -> void:
	for i in secs.size() - 1:
		var p: Array = secs[i]; var q: Array = secs[i + 1]
		for j in seg:
			var a := TAU * j / seg - PI * 0.5; var b := TAU * (j + 1) / seg - PI * 0.5; var m := (a + b) * 0.5
			var v := [_pt(p, a), _pt(p, b), _pt(q, b), _pt(q, a)]
			var fn: Vector3 = (v[1] - v[0]).cross(v[3] - v[0]) + (v[2] - v[1]).cross(v[3] - v[1])
			if fn.dot(_pt(p, m) - Vector3(0, p[0], p[3])) < 0.0: fn = -fn
			fn = fn.normalized()
			var ns := []
			for w in [[p, a], [p, b], [q, b], [q, a]]: ns.append((fn * 0.9 + (_pt(w[0], w[1]) - Vector3(0, w[0][0], w[0][3])).normalized()).normalized())
			var col: Color = q[4]
			if col == IRON:   # 甲の稜線は明るく、手のひら側は暗く
				var up := -sin(m)
				col = IRON_HI if up > 0.93 else (IRON if up > -0.2 else DARK)
			k._tri(v[0], v[1], v[2], ns[0], ns[1], ns[2], col); k._tri(v[0], v[2], v[3], ns[0], ns[2], ns[3], col)

func _mesh(k, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = k.st.commit(); mi.material_override = mat; mi.extra_cull_margin = 2.0; parent.add_child(mi)
	return mi

func _plate(k, y0: float, y1: float, w: float, t: float, z := 0.0, trim := true) -> void:   # 手前が広がった筒の板
	var l := y1 - y0; var tr := GOLD if trim else IRON
	loft(k, [[y0 + 0.02, w * 0.9, t * 0.9, z, DARK], [y0, w * 1.17, t * 1.2, z, DARK], [y0 + 0.012, w * 1.19, t * 1.22, z, tr], [y0 + 0.028, w * 1.13, t * 1.15, z, tr], [y0 + 0.030, w * 1.08, t * 1.10, z, IRON], [y0 + l * 0.55, w, t, z, IRON], [y1 - 0.01, w * 0.94, t * 0.94, z, IRON], [y1, w * 0.70, t * 0.70, z, DARK]])

func _finger(at: Vector3, ln: float, r: float, parent: Node3D) -> Array:
	var out := []; var par := parent; var pos := at
	for i in 3:
		var n := Node3D.new(); par.add_child(n); n.position = pos
		var l: float = ln * [0.44, 0.30, 0.34][i]; var rr: float = r * [1.0, 0.92, 0.82][i]
		var k := Kit.new()
		k.blob(Vector3.ZERO, Vector3(rr * 0.98, rr * 0.9, rr * 0.98), DARK, DARK, 8, 0.0)
		if i < 2:
			_plate(k, 0.012, l * 0.62, rr, rr * 0.92); _plate(k, l * 0.50, l * 0.99, rr * 0.93, rr * 0.86, 0.0, false)
			# 関節の甲の角
			k.xf = Transform3D(Basis.from_euler(Vector3(-0.5, 0, 0)), Vector3(0, 0.0, -rr * 0.95))
			loft_spike(k, rr * 0.42, rr * 1.0, GOLD if i == 0 else IRON_HI)
			k.xf = Transform3D()
		else:   # 爪
			loft(k, [[0.03, rr * 0.9, rr * 0.85, 0.0, DARK], [0.012, rr * 1.14, rr * 1.08, 0.0, DARK], [0.028, rr * 1.12, rr * 1.06, 0.0, GOLD], [0.032, rr * 1.03, rr * 0.98, 0.0, IRON], [l * 0.42, rr * 0.90, rr * 0.80, 0.004, IRON], [l * 0.70, rr * 0.56, rr * 0.52, 0.014, IRON], [l * 0.90, rr * 0.24, rr * 0.24, 0.028, IRON_HI], [l, 0.002, 0.002, 0.040, IRON_HI]], 12)
		_mesh(k, n)
		out.append(n); par = n; pos = Vector3(0, l, 0)
	return out

static func loft_spike(k, r: float, h: float, c: Color) -> void:
	for i in 5:
		var a := TAU * i / 5.0; var b := TAU * (i + 1) / 5.0
		var p := Vector3(cos(a) * r, -r * 0.2, sin(a) * r * 0.7); var q := Vector3(cos(b) * r, -r * 0.2, sin(b) * r * 0.7); var t := Vector3(0, h, 0)
		var n := Vector3(cos((a + b) * 0.5), 0.35, sin((a + b) * 0.5)).normalized()
		k._tri(k.xf * p, k.xf * q, k.xf * t, k.xf.basis * n, k.xf.basis * n, k.xf.basis * n, c)

func _crack(k, secs: Array, a0: float, a1: float, y0: float, y1: float, w: float, sd: int) -> void:   # 表面に沿って走る光るひび
	var r := RandomNumberGenerator.new(); r.seed = sd
	var pts := []; var n := 9
	for i in n + 1:
		var u := float(i) / n; var y := lerpf(y0, y1, u); var a := lerpf(a0, a1, u) + r.randf_range(-0.16, 0.16)
		var s: Array = secs[0]
		for j in secs.size() - 1:
			if y >= secs[j][0] and y <= secs[j + 1][0]:
				var f: float = (y - secs[j][0]) / maxf(0.0001, secs[j + 1][0] - secs[j][0])
				s = [y, lerpf(secs[j][1], secs[j + 1][1], f), lerpf(secs[j][2], secs[j + 1][2], f), lerpf(secs[j][3], secs[j + 1][3], f)]
		var out := Vector3(cos(a), 0, sin(a)); var p := _pt([y, s[1] * 1.03, s[2] * 1.03, s[3]], a) + out * 0.004
		pts.append([p, out])
	var c := Color(VOID.r, VOID.g, VOID.b, 0.0)
	for i in n:
		var p: Array = pts[i]; var q: Array = pts[i + 1]
		var sd0: Vector3 = (q[0] - p[0]).normalized().cross(p[1]).normalized()
		var wa := w * (0.35 + 0.65 * sin(PI * float(i) / n)); var wb := w * (0.35 + 0.65 * sin(PI * float(i + 1) / n))
		for sg in [1.0]:
			k.quad(p[0] - sd0 * wa, p[0] + sd0 * wa, q[0] + sd0 * wb, q[0] - sd0 * wb, p[1], c)

func _palm() -> void:
	var k := Kit.new()
	var s := [[-0.04, 0.10, 0.08, 0.0, DARK], [0.0, 0.135, 0.10, 0.0, IRON], [0.12, 0.185, 0.105, 0.0, IRON], [0.30, 0.215, 0.098, 0.0, IRON], [0.42, 0.215, 0.080, 0.0, IRON], [0.47, 0.19, 0.05, 0.0, DARK]]
	loft(k, s, 22)
	# 甲の盾板と金の縁
	for e in [[0.0, 0.205, 0.115], [0.17, 0.225, 0.11], [0.33, 0.232, 0.098]]:
		loft(k, [[e[0], e[1] * 0.97, e[2] * 0.98, -0.012, DARK], [e[0] + 0.004, e[1], e[2] * 1.06, -0.014, GOLD], [e[0] + 0.020, e[1] * 0.995, e[2] * 1.05, -0.014, GOLD], [e[0] + 0.022, e[1] * 0.98, e[2] * 1.03, -0.012, IRON], [e[0] + 0.15, e[1] * 0.94, e[2] * 0.96, -0.004, IRON]], 22)
	for x in [0.150, 0.052, -0.050, -0.146]:   # こぶしの角
		k.xf = Transform3D(Basis.from_euler(Vector3(-0.75, 0, 0)), Vector3(x, 0.44, -0.07)); loft_spike(k, 0.045, 0.13, GOLD)
	k.xf = Transform3D()
	for i in 5: _crack(k, s, -PI * 0.5 + (i - 2) * 0.30, -PI * 0.5 + (i - 2) * 0.22 + 0.1, 0.02 + i % 2 * 0.05, 0.40, 0.010, 30 + i)
	for i in 6: _crack(k, s, PI * 0.5, PI * 0.5 + (i - 2.5) * 0.42, 0.24, 0.05 if i % 2 else 0.42, 0.011, 50 + i)
	_mesh(k, self)

func _arm() -> void:   # 手首から -Y へ。肘の先は破れた黒い布になって闇に消える
	var k := Kit.new()
	k.blob(Vector3(0, -0.02, 0), Vector3(0.13, 0.12, 0.11), DARK, DARK, 12, 0.0)
	var s := []
	for e in [[-3.6, 0.46, 0.44, 0.0, DARK], [-2.0, 0.36, 0.34, 0.0, DARK], [-1.0, 0.27, 0.25, 0.0, DARK], [-0.3, 0.17, 0.155, 0.0, IRON], [-0.03, 0.125, 0.11, 0.0, IRON]]: s.append(e)
	loft(k, s, 20)
	var y := -0.06
	for i in 7:   # 重なった腕の板
		var l := 0.20 + i * 0.035; var w := 0.155 + i * 0.030; var t := w * 0.92; var v := 0.10 + i * 0.02; var tr := GOLD if i in [0, 3, 6] else IRON_HI
		loft(k, [[y - l, w * 1.26, t * 1.30, 0.0, DARK, v], [y - l + 0.012, w * 1.27, t * 1.31, 0.0, tr, v], [y - l + 0.030, w * 1.23, t * 1.27, 0.0, tr, v], [y - l + 0.032, w * 1.20, t * 1.24, 0.0, IRON, v], [y - l * 0.4, w * 1.05, t * 1.06, 0.0, IRON], [y, w * 0.92, t * 0.92, 0.0, IRON]], 20)
		for a in [-0.55, 0.0, 0.55]:   # 縁の角
			var an: float = -PI * 0.5 + a * 1.5
			k.xf = Transform3D(Basis(Vector3(cos(an), 0, sin(an)).cross(Vector3.UP).normalized(), 2.45), Vector3(cos(an) * w * 1.18, y - l + 0.05, sin(an) * t * 1.28))
			if i % 2 == 0: loft_spike(k, 0.05 + i * 0.006, 0.20 + i * 0.03, IRON_HI)
		k.xf = Transform3D()
		if i < 6:   # 板ごとに途切れるひび(腕の芯がのぞく)
			for q in 4: _crack(k, [[y - l + 0.034, w * 1.20, t * 1.24, 0.0], [y - l * 0.4, w * 1.05, t * 1.06, 0.0], [y, w * 0.92, t * 0.92, 0.0]], TAU * (q + i * 0.37) / 4.0, TAU * (q + i * 0.37) / 4.0 + 0.5, y - l * 0.75, y - l * 0.18, 0.012 + i * 0.002, 70 + i * 5 + q)
		y -= l * 0.80
	var r := RandomNumberGenerator.new(); r.seed = 4
	for i in 26:   # 破れた黒い布
		var a := r.randf() * TAU; var yy := r.randf_range(-3.2, -1.3); var o := Vector3(cos(a), 0, sin(a)); var sd := o.cross(Vector3.UP) * r.randf_range(0.10, 0.22); var p := o * (0.24 - yy * 0.08) + Vector3(0, yy, 0)
		var tip := p + Vector3(0, -r.randf_range(0.5, 1.1), 0) + o * r.randf_range(0.15, 0.55)
		for sg in [1.0, -1.0]: k._tri(p - sd + o * 0.003 * sg, p + sd + o * 0.003 * sg, tip, o * sg, o * sg, o * sg, Color(0.24, 0.05, 0.13) if i % 3 == 0 else DARK)
	_mesh(k, arm)

func set_clip(n: Vector3, at: Vector3) -> void:
	for m in [mat, ink]: m.set_shader_parameter("clip", Vector4(n.x, n.y, n.z, -n.dot(at)))

# 手首の位置、指の向き、手のひらの向き、腕の根元を決める
func place(wrist: Vector3, f: Vector3, palm: Vector3, root: Vector3) -> void:
	var y := f.normalized(); var x := y.cross(palm).normalized(); var z := x.cross(y)
	var s := scale.x
	global_transform = Transform3D(Basis(x, y, z).scaled(Vector3.ONE * s), wrist)
	var ay := (wrist - root).normalized(); var ax := ay.cross(z).normalized()
	arm.global_transform = Transform3D(Basis(ax, ay, ax.cross(ay)).scaled(Vector3.ONE * s), wrist)

func pose(c: Array, sp: float, dur := 0.5, trans := Tween.TRANS_SINE) -> void:
	var from := curl.duplicate(); var s0 := spread
	var tw := create_tween()
	tw.tween_method(func(u: float) -> void:
		for i in 5: curl[i] = lerpf(from[i], c[i], u)
		spread = lerpf(s0, sp, u), 0.0, 1.0, dur).set_trans(trans).set_ease(Tween.EASE_OUT)

func light_core(a: float, dur := 0.5) -> void:
	create_tween().tween_property(core_mat, "albedo_color:a", a, dur)

func _process(delta: float) -> void:
	_t += delta
	for i in 5:
		var c: float = curl[i] + 0.035 * sin(_t * 1.7 + i * 1.1) + tremble * sin(_t * 41.0 + i * 2.0)
		var sp: float = spread * [-0.20, -0.05, 0.10, 0.26, 0.0][i]
		var f: Array = fingers[i]
		var th := i == 4
		(f[0] as Node3D).rotation = Vector3(c * (0.7 if th else 1.35), 0, sp)
		(f[1] as Node3D).rotation = Vector3(c * (0.9 if th else 1.55) + 0.08, 0, 0)
		(f[2] as Node3D).rotation = Vector3(c * (0.9 if th else 1.1) + 0.08, 0, 0)
