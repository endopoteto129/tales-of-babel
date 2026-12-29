# △で止めた瞬間の見た目: バリアはガラスのように砕け、詠唱の陣は輪ごと割れて散る
class_name StopFx
extends RefCounted

static func play(f: Node3D, kind: String, c: Vector3, size: float, col: Color) -> void:
	var g := Vector3(f.global_position.x, 0.12, f.global_position.z)
	match kind:
		"chant":
			_go(_disc(), g, col, 2.6 + size * 1.3, 4.6, -1.6, 1.15)     # 足元の陣が割れて、浮き上がりながら散る
			_go(_ball(), c, col.lightened(0.25), size * 0.75, 5.0, 3.0, 0.8)
			Fx.pillar(g, col, 0.5 + size * 0.25, 5.0, 0.4)
		_:
			_go(_ball(), c, col, size * 1.5, 6.5, 7.0, 0.95)
	_star(c, minf(size, 1.25))
	Fx.ring(g, Color(1, 0.96, 0.88), 5.0 + size * 2.0, 0.4)
	HitFeel.add_trauma(0.35)

static func _go(m: ArrayMesh, at: Vector3, col: Color, k: float, spd: float, grav: float, dur: float) -> void:
	var mi := MeshInstance3D.new(); mi.mesh = m; var sm := ShaderMaterial.new(); sm.shader = preload("res://shaders/shard.gdshader")
	sm.set_shader_parameter("col", col); sm.set_shader_parameter("dur", dur); sm.set_shader_parameter("spd", spd / k); sm.set_shader_parameter("grav", grav / k)
	mi.material_override = sm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.extra_cull_margin = 8.0; Fx._add(mi)
	if not mi.is_inside_tree(): mi.free(); return
	mi.global_position = at; mi.scale = Vector3.ONE * k
	var tw := mi.create_tween(); tw.tween_method(func(v: float) -> void: sm.set_shader_parameter("t", v), 0.0, dur, dur); tw.tween_callback(mi.queue_free)

# 中心から走る白い割れ目。一瞬だけ
static func _star(c: Vector3, size: float) -> void:
	var cam := Fx.root.get_viewport().get_camera_3d() if Fx.root and is_instance_valid(Fx.root) else null
	if cam == null: return
	var n := (cam.global_position - c).normalized(); var x := cam.global_basis.x; var y := n.cross(x).normalized()
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / 11.0; var d := x * cos(a) + y * sin(a); var w := n.cross(d) * size * 0.09; var ln := size * randf_range(1.2, 2.6)
		for v in [d * size * 0.25 + w, d * size * 0.25 - w, d * ln]: s.add_vertex(v)
	var mi := MeshInstance3D.new(); mi.mesh = s.commit(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1, 0.98, 0.92); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.no_depth_test = true; m.disable_fog = true
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; Fx._add(mi); mi.global_position = c + n * size * 0.6
	var tw := mi.create_tween(); mi.scale = Vector3.ONE * 0.5; tw.tween_property(mi, "scale", Vector3.ONE * 1.25, 0.09).set_ease(Tween.EASE_OUT); tw.tween_property(mi, "scale", Vector3.ONE * 0.02, 0.12); tw.tween_callback(mi.queue_free)

static var _b: ArrayMesh
static var _d: ArrayMesh
static func _tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, r: RandomNumberGenerator) -> void:
	var m := (a + b + c) / 3.0; var k := Color(r.randf(), r.randf(), r.randf()); var uv := [Vector2(1, 0), Vector2(0, 1), Vector2(0, 0)]; var i := 0
	for v in [a, b, c]: s.set_normal(m); s.set_color(k); s.set_uv(uv[i]); s.add_vertex(v); i += 1

static func _ball() -> ArrayMesh:   # いびつに割った半径1の球
	if _b: return _b
	var r := RandomNumberGenerator.new(); r.seed = 5; var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var rows := []
	for j in 7:
		var row := []; var e := -PI / 2 + PI * j / 6.0
		for i in 10:
			var a := TAU * (i + (0.5 if j % 2 else 0.0) + (r.randf_range(-0.3, 0.3))) / 10.0; var ee := e + (r.randf_range(-0.14, 0.14) if j > 0 and j < 6 else 0.0)
			row.append(Vector3(cos(a) * cos(ee), sin(ee), sin(a) * cos(ee)))
		rows.append(row)
	for j in 6:
		for i in 10:
			var i2 := (i + 1) % 10
			if j > 0: _tri(s, rows[j][i], rows[j][i2], rows[j + 1][i], r)
			if j < 5: _tri(s, rows[j][i2], rows[j + 1][i2], rows[j + 1][i], r)
	_b = s.commit(); return _b

static func _disc() -> ArrayMesh:   # 二重の輪を割った破片
	if _d: return _d
	var r := RandomNumberGenerator.new(); r.seed = 9; var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[0.80, 1.0, 26], [0.42, 0.55, 16]]:
		for i in int(q[2]):
			var a: float = TAU * i / float(q[2]); var b: float = TAU * (i + 1) / float(q[2]); var p := func(an: float, rr: float) -> Vector3: return Vector3(cos(an) * rr, 0.0, sin(an) * rr)
			_tri(s, p.call(a, q[0]), p.call(a, q[1]), p.call(b, q[1]), r); _tri(s, p.call(a, q[0]), p.call(b, q[1]), p.call(b, q[0]), r)
	_d = s.commit(); return _d
