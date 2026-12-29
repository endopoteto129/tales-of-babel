# 戦闘エフェクト。縁のはっきりした平塗りの板とメッシュで作る（画風C。Compatibility でも軽い）
class_name Fx
extends RefCounted

static var root: Node3D

static func _quad(size: Vector2) -> QuadMesh:
	var q := QuadMesh.new(); q.size = size
	return q

static func _arc_mesh(radius: float, width: float, angle: float, segs := 18) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var a0 := -angle * 0.5 + angle * float(i) / segs
		var a1 := -angle * 0.5 + angle * float(i + 1) / segs
		var u0 := float(i) / segs
		var u1 := float(i + 1) / segs
		var p := [Vector3(sin(a0), 0, -cos(a0)), Vector3(sin(a1), 0, -cos(a1))]
		var inner0: Vector3 = p[0] * (radius - width); var outer0: Vector3 = p[0] * radius
		var inner1: Vector3 = p[1] * (radius - width); var outer1: Vector3 = p[1] * radius
		# u は「振り終わり側」が 1
		for v in [[inner0, Vector2(1.0 - u0, 0)], [outer0, Vector2(1.0 - u0, 1)], [outer1, Vector2(1.0 - u1, 1)],
				[inner0, Vector2(1.0 - u0, 0)], [outer1, Vector2(1.0 - u1, 1)], [inner1, Vector2(1.0 - u1, 0)]]:
			st.set_uv(v[1]); st.add_vertex(v[0])
	return st.commit()

static func _add(n: Node3D) -> void:
	if root and is_instance_valid(root):
		root.add_child(n)

# 斬撃の弧。xf はワールドの姿勢（-Z が中心方向）。roll で傾ける
static func slash(xf: Transform3D, color: Color, radius := 1.4, angle := 2.4, roll := 0.0, width := 0.55, dur := 0.22) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _arc_mesh(radius, width, angle)
	var m := Toon.fx_mat(color, 4)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(mi)
	mi.global_transform = xf * Transform3D(Basis(Vector3(0, 0, 1), roll), Vector3.ZERO)
	var tw := mi.create_tween()
	tw.tween_method(func(v): m.set_shader_parameter("progress", v), 0.15, 2.0, dur)
	tw.parallel().tween_property(mi, "scale", Vector3.ONE * 1.08, dur)
	tw.tween_callback(mi.queue_free)

# 刃の通り道 [[根元, 切っ先], ...] から三日月の面を作る（u は切っ先の道のりで割る）
static func ribbon(rows: Array) -> ArrayMesh:
	var len_at := [0.0]
	for i in range(1, rows.size()):
		len_at.append(len_at[i - 1] + (rows[i][1] as Vector3).distance_to(rows[i - 1][1]))
	var total: float = maxf(len_at[-1], 0.01)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows.size() - 1:
		var u0: float = len_at[i] / total
		var u1: float = len_at[i + 1] / total
		for v in [[rows[i][0], Vector2(u0, 0)], [rows[i][1], Vector2(u0, 1)], [rows[i + 1][1], Vector2(u1, 1)],
				[rows[i][0], Vector2(u0, 0)], [rows[i + 1][1], Vector2(u1, 1)], [rows[i + 1][0], Vector2(u1, 0)]]:
			st.set_uv(v[1]); st.add_vertex(v[0])
	return st.commit()

# 刃の通り道に沿った斬撃。当たる瞬間に半分まで出ていて、すぐ振り切って消える
static func blade(xf: Transform3D, mesh: ArrayMesh, color: Color, dur := 0.22) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := Toon.fx_mat(color, 4)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(mi)
	mi.global_transform = xf
	var tw := mi.create_tween()
	tw.tween_method(func(v): m.set_shader_parameter("progress", v), 0.55, 1.0, 0.05)
	tw.tween_method(func(v): m.set_shader_parameter("progress", v), 1.0, 2.0, dur)
	tw.tween_callback(mi.queue_free)

static func burst(pos: Vector3, color: Color, size := 1.0, dur := 0.25) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _quad(Vector2.ONE * size)
	var m := Toon.fx_mat(color, 8)
	m.set_shader_parameter("alpha", 1.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(mi)
	mi.global_position = pos
	_billboard(mi)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * 2.2, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(v): m.set_shader_parameter("alpha", v), 1.0, 0.0, dur)
	tw.tween_callback(mi.queue_free)

static func _billboard(mi: MeshInstance3D) -> void:
	var m: ShaderMaterial = mi.material_override
	# 加算シェーダーはビルボード指定がないので、カメラの方を向ける
	var cam := mi.get_viewport().get_camera_3d() if mi.is_inside_tree() else null
	if cam:
		mi.look_at(cam.global_position, Vector3.UP, true)

# 回避の速さの線：進む向きに沿った細い筋が、後ろへ流れて消える
static func streak(pos: Vector3, color: Color, dir: Vector3) -> void:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	if d.length() < 0.5:
		return
	for i in 6:
		var mi := MeshInstance3D.new()
		mi.mesh = _quad(Vector2(0.07, randf_range(1.0, 1.9)))
		var m := Toon.fx_mat(color, 9)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(mi)
		var p := pos + Vector3(randf_range(-0.3, 0.3), -0.7 + i * 0.28, randf_range(-0.3, 0.3))
		# 筋の長い向き(Y)を進む向きに、面をカメラへ向ける
		var cam := mi.get_viewport().get_camera_3d()
		var n := (cam.global_position - p) if cam else Vector3.UP
		n = (n - d * n.dot(d)).normalized()
		mi.global_transform = Transform3D(Basis(d.cross(n), d, n), p)
		var tw := mi.create_tween()
		tw.tween_property(mi, "global_position", p - d * 0.8, 0.24).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_method(func(v): m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.24)
		tw.tween_callback(mi.queue_free)

static func ring(pos: Vector3, color: Color, size := 2.0, dur := 0.35, flat := true) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _quad(Vector2.ONE * size)
	var m := Toon.fx_mat(color, 2)
	m.set_shader_parameter("thick", clampf(2.4 / size, 0.15, 1.0))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(mi)
	mi.global_position = pos + Vector3(0, 0.06, 0)
	if flat:
		mi.rotation_degrees.x = -90
	else:
		_billboard(mi)
	mi.scale = Vector3.ONE * 0.3
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(v): m.set_shader_parameter("alpha", v), 1.0, 0.0, dur)
	tw.tween_callback(mi.queue_free)

static func pillar(pos: Vector3, color: Color, radius := 1.0, height := 6.0, dur := 0.6) -> void:
	radius *= 0.6
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new(); c.top_radius = radius; c.bottom_radius = radius; c.height = height; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 20
	mi.mesh = c
	var m := Toon.fx_mat(color, 3)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(mi); mi.add_to_group("pillar")
	mi.global_position = pos + Vector3(0, height * 0.5, 0)
	mi.scale = Vector3(0.2, 1, 0.2)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(1, 1, 1), dur * 0.3).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v): m.set_shader_parameter("alpha", v), 1.0, 0.0, dur * 0.7)
	tw.tween_callback(mi.queue_free)

# 火柱：揺らめく炎の板を輪に並べて噴き上げる（焚き火と同じ炎シェーダー）
const _FLAME := preload("res://shaders/flame.gdshader")
static func fire_pillar(pos: Vector3, radius := 2.0, height := 6.0, dur := 0.8) -> void:
	var root := Node3D.new()
	_add(root)
	root.global_position = pos
	var n := 7
	for k in n + 1:
		var f := MeshInstance3D.new()
		var q := QuadMesh.new()
		var inner := k >= n
		var w := radius * (1.1 if inner else 0.8)
		q.size = Vector2(w, height * (1.0 if inner else randf_range(0.55, 0.8)))
		q.center_offset = Vector3(0, q.size.y * 0.5, 0)
		f.mesh = q
		var m := ShaderMaterial.new()
		m.shader = _FLAME
		m.set_shader_parameter("seed", randf() * 10.0)
		f.material_override = m
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.layers = 2
		var a := TAU * k / n
		f.position = Vector3.ZERO if inner else Vector3(cos(a), 0, sin(a)) * radius * 0.55
		root.add_child(f)
	root.scale = Vector3(1, 0.05, 1)
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3(1, 1.15, 1), dur * 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "scale", Vector3(1, 0.9, 1), dur * 0.4)
	tw.tween_property(root, "scale", Vector3(0.6, 0.0, 0.6), dur * 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(root.queue_free)
	rise_sparks(pos, Color(1.0, 0.6, 0.25), 14)
	dust(pos, radius * 0.8)

# 飛ぶ火の玉の見た目。頭の半径 r。-Z が進む向き
const _FIREBALL := preload("res://shaders/fireball.gdshader")
static func fireball(r := 0.44) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := _quad(Vector2(2.0, 3.0) * r)
	q.center_offset = Vector3(0, r * 0.5, 0)   # 頭の中心を原点に置く
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _FIREBALL
	m.set_shader_parameter("seed", randf() * 10.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -r * 3.0, Vector3.ONE * r * 6.0)   # 向きをシェーダーで変えるので、広めに取る
	return mi

# 火の粉：小さな炎が後ろへ流れ、上へ昇りながら燃え尽きる
static func ember(pos: Vector3, dir: Vector3, r := 0.13, spd := 0.7, dur := 0.28) -> void:
	var mi := fireball(r * randf_range(0.7, 1.3))
	_add(mi)
	if not mi.is_inside_tree():
		mi.free()
		return
	var j := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
	mi.global_position = pos + j * 0.16
	var to := mi.global_position + (dir + j * 0.35).normalized() * spd + Vector3(0, 0.25, 0)
	mi.look_at(to, Vector3.UP if absf((to - mi.global_position).normalized().y) < 0.95 else Vector3.RIGHT)
	var m: ShaderMaterial = mi.material_override
	var tw := mi.create_tween()
	tw.tween_property(mi, "global_position", to, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_method(func(v): m.set_shader_parameter("fade", v), 0.0, 1.0, dur).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(mi.queue_free)

# 火の玉が当たった時：炎が四方へはじける
static func fire_hit(pos: Vector3, dir: Vector3) -> void:
	burst(pos, Color(1.0, 0.45, 0.15), 1.1, 0.2)
	var side := dir.cross(Vector3.UP).normalized()
	if side.length() < 0.5:
		side = Vector3.RIGHT
	for i in 7:
		var a := TAU * i / 7.0 + randf_range(-0.3, 0.3)
		ember(pos, (side * cos(a) + Vector3.UP * sin(a) - dir * 0.35).normalized(), 0.22, randf_range(0.7, 1.2), 0.34)

static func sparks(pos: Vector3, color: Color, n := 8, spd := 6.0) -> void:
	for i in n:
		var mi := MeshInstance3D.new()
		mi.mesh = _quad(Vector2(0.07, 0.4))
		var m := Toon.fx_mat(color, 9)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(mi)
		var dir := Vector3(randf_range(-1, 1), randf_range(-0.3, 1.0), randf_range(-1, 1)).normalized()
		mi.global_position = pos
		var to := pos + dir * spd * randf_range(0.08, 0.16)
		if dir.cross(Vector3.UP).length() > 0.01:
			mi.look_at(to, Vector3.UP)
		mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		var tw := mi.create_tween()
		tw.tween_property(mi, "global_position", to, 0.18).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_method(func(v): m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.18)
		tw.tween_callback(mi.queue_free)

# 多段ヒットの数字が塊にならないよう、近い場所に続けて出る数字は上へずらし、出し過ぎは間引く
static var _num_t := -10.0
static var _num_pos := Vector3.ZERO
static var _num_n := 0

static var num_gap := 0.18
static var hide_numbers := false   # 「総攻撃！」の大文字が出ている間は、ダメージ数字を出さない
static func number(pos: Vector3, text: String, color: Color, size := 64, dur := 0.8) -> void:
	if hide_numbers:
		return
	var now: float = HitFeel._clock   # ゲームの時計(動画撮影の固定フレームでも本番と同じ間隔)
	var small := size < 80 and not text.contains("!")
	if small and now - _num_t < num_gap:
		return
	if now - _num_t < 0.7 and pos.distance_to(_num_pos) < 3.0:
		_num_n += 1
	else:
		_num_n = 0
		_num_pos = pos
	_num_t = now
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	# トンマナ：数字は生成り〜金、縁は焦げた深紅（設定画のダメージ表示）
	l.outline_size = 16
	l.modulate = color
	l.outline_modulate = Color(0.16, 0.03, 0.10)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 40   # 炎などの光に文字が隠れない
	l.outline_render_priority = 39
	l.fixed_size = false
	l.pixel_size = 0.0068
	l.font = UiKit.num_font()
	_add(l)
	var k := _num_n % 6
	# 当たった体の手前（カメラ側）に出し、続く数字は上と左右へ互い違いにずらす
	var cam := l.get_viewport().get_camera_3d()
	var to_cam := Vector3.ZERO
	var side := Vector3.RIGHT
	if cam:
		to_cam = (cam.global_position - pos); to_cam.y = 0
		to_cam = to_cam.normalized()
		side = cam.global_basis.x
	var far := 1.0   # 遠いほど間隔を広げ、数字どうしが重ならないように
	if cam:
		far = clampf(cam.global_position.distance_to(pos) / 5.0, 1.0, 2.4)
	l.global_position = pos + to_cam * 1.2 + (side * [0.0, 1.0, -1.0, 0.5, -0.5, 1.5][k] + Vector3(0, [0.0, 0.35, 0.35, 0.95, 0.95, 0.95][k], 0)) * far
	# カメラのすぐ前で出た数字は小さく（画面いっぱいの巨大な数字にしない）
	var ds := 1.0
	if cam:
		ds = clamp(cam.global_position.distance_to(l.global_position) / 6.0, 0.3, 1.0)
	l.scale = Vector3.ONE * 1.6 * ds
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE * ds, 0.1)
	tw.tween_property(l, "global_position", l.global_position + Vector3(0, 0.7, 0), dur).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, dur * 0.4).set_delay(dur * 0.65)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, dur * 0.35).set_delay(dur * 0.7)
	tw.tween_callback(l.queue_free)

# 地面の魔法陣（詠唱）
static func circle(pos: Vector3, color: Color, size := 2.0, dur := 0.6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _quad(Vector2.ONE * size)
	var m := Toon.fx_mat(color, 10)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(mi)
	mi.global_position = pos + Vector3(0, 0.05, 0)
	mi.rotation_degrees.x = -90
	var tw := mi.create_tween()
	tw.tween_property(mi, "rotation_degrees:y", 180.0, dur)
	tw.tween_method(func(v): m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.2)
	tw.tween_callback(mi.queue_free)
	return mi

# 土煙：地面に広がる茶色い円と、舞い上がる粒
static var leafy := false   # 森の戦い: 土煙といっしょに落ち葉が舞う
static func leaf_kick(pos: Vector3, n := 10) -> void:
	var p := CPUParticles3D.new(); var src := preload("res://scripts/village_kit.gd").leaves(p, Vector3.ONE, 1); p.mesh = src.mesh; p.material_override = src.material_override; p.color_initial_ramp = src.color_initial_ramp; src.free()
	p.amount = n; p.lifetime = 1.5; p.one_shot = true; p.explosiveness = 0.95; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.6
	p.direction = Vector3.UP; p.spread = 62.0; p.initial_velocity_min = 2.0; p.initial_velocity_max = 5.2; p.gravity = Vector3(0, -3.4, 0); p.damping_min = 1.2; p.damping_max = 2.4; p.angle_max = 360.0; p.angular_velocity_min = -260.0; p.angular_velocity_max = 260.0; p.scale_amount_min = 1.1; p.scale_amount_max = 2.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _add(p)
	if not p.is_inside_tree(): p.free(); return
	p.global_position = pos + Vector3(0, 0.15, 0); p.emitting = true
	p.get_tree().create_timer(1.7).timeout.connect(p.queue_free)

static func dust(pos: Vector3, size := 1.0) -> void:
	if leafy: leaf_kick(pos, int(8 + 6 * size))
	var col := Color(0.90, 0.80, 0.68)
	ring(pos, col, size * 3.0, 0.45)
	# 大きな土煙は、玉を大きくせず数を増やして輪の上に並べる（画面をふさがない）
	var ball: float = minf(size, 1.0)
	for i in int(6 + minf(size, 4.0) * 5):
		var mi := MeshInstance3D.new()
		mi.mesh = _quad(Vector2.ONE * randf_range(0.45, 0.9) * ball)
		var m := Toon.fx_mat(col, 1)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(mi)
		var a := randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		mi.global_position = pos + d * 0.55 * size + Vector3(0, 0.2, 0)
		_billboard(mi)
		var to := pos + d * randf_range(1.0, 1.8) * size + Vector3(0, randf_range(0.3, 0.9) * ball, 0)
		var dur := randf_range(0.35, 0.55)
		var tw := mi.create_tween()
		tw.tween_property(mi, "global_position", to, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.parallel().tween_property(mi, "scale", Vector3.ONE * 1.8, dur)
		tw.parallel().tween_method(func(v): m.set_shader_parameter("alpha", v), 1.0, 0.0, dur)
		tw.tween_callback(mi.queue_free)

# 打ち上げ技：上へ噴き上がる火の粉
static func rise_sparks(pos: Vector3, color: Color, n := 10) -> void:
	for i in n:
		var mi := MeshInstance3D.new()
		mi.mesh = _quad(Vector2(0.16, 0.9))
		var m := Toon.fx_mat(color, 9)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(mi)
		var p0 := pos + Vector3(randf_range(-0.6, 0.6), randf_range(0.0, 0.6), randf_range(-0.6, 0.6))
		mi.global_position = p0
		var cam := mi.get_viewport().get_camera_3d()
		if cam:
			var fwd := (cam.global_position - p0); fwd.y = 0
			if fwd.length() > 0.01:
				mi.look_at(p0 - fwd, Vector3.UP)
		var dur := randf_range(0.3, 0.5)
		var tw := mi.create_tween()
		tw.tween_property(mi, "global_position", p0 + Vector3(randf_range(-0.3, 0.3), randf_range(2.0, 3.4), randf_range(-0.3, 0.3)), dur).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_method(func(v): m.set_shader_parameter("alpha", v), 1.0, 0.0, dur)
		tw.tween_callback(mi.queue_free)

# 稲妻：ジグザグの帯をカメラ向きに立てる
static func bolt(pos: Vector3, color: Color, height := 12.0, w := 0.3) -> void:
	var pts: Array[Vector3] = []
	var segs := 9
	for i in segs + 1:
		var y := height * (1.0 - float(i) / segs)
		var off := 0.0 if i == 0 or i == segs else randf_range(-0.9, 0.9)
		pts.append(Vector3(off, y, 0))
	for k in 1:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in segs:
			var a := pts[i]; var b := pts[i + 1]
			var v := [a + Vector3(-w, 0, 0), a + Vector3(w, 0, 0), b + Vector3(w, 0, 0), b + Vector3(-w, 0, 0)]
			var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_uv(uv[idx]); st.add_vertex(v[idx])
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := Toon.fx_mat(color, 5)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(mi)
		mi.global_position = pos
		var cam := mi.get_viewport().get_camera_3d()
		if cam:
			var f := cam.global_position - pos; f.y = 0
			if f.length() > 0.01:
				mi.look_at(pos - f, Vector3.UP)
		var tw := mi.create_tween()
		tw.tween_interval(0.06)
		tw.tween_method(func(v): m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.25)
		tw.tween_callback(mi.queue_free)

# 場所や場面の切り替えの幕（紺の幕が赤と金の縁をつけて斜めに走る）。wipe_in で覆い、wipe_out で同じ向きへ抜ける
static func wipe_in(host: Node, dur := 0.32, layer := 50) -> ColorRect:
	var r := _wipe_rect(host, layer, 0.0)
	r.create_tween().tween_property(r.material, "shader_parameter/t", 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	return r

static func wipe_out(r: ColorRect, dur := 0.42) -> void:
	var tw := r.create_tween()
	tw.tween_property(r.material, "shader_parameter/t", 2.0, dur).from(1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(r.get_parent().queue_free)

# 前の場面が wipe_in で終わったとき、次の場面の始まりに使う（覆った状態から抜ける）
static func wipe_open(host: Node, dur := 0.45) -> void:
	var r := _wipe_rect(host, 50, 1.0)
	for i in 3:   # 読み込み直後の重いコマで、幕の動きが飛ばないように待つ
		await host.get_tree().process_frame
	if is_instance_valid(r):
		wipe_out(r, dur)

static func _wipe_rect(host: Node, layer: int, t: float) -> ColorRect:
	var cl := CanvasLayer.new()
	cl.layer = layer
	var r := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/wipe.gdshader")
	m.set_shader_parameter("t", t)
	r.material = m
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(r)
	host.add_child(cl)
	return r

# 画面全体の白い閃光（フィールド→戦闘の切り替わりで、戦闘側の始まりに使う）
static func flash_in(dur := 0.6, col := Color(1, 0.98, 0.92)) -> void:
	if root == null:
		return
	var cl := CanvasLayer.new()
	cl.layer = 50
	var r := ColorRect.new()
	r.color = Color(col.r, col.g, col.b, 1)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(r)
	root.add_child(cl)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 0.0, dur).set_ease(Tween.EASE_OUT)
	tw.tween_callback(cl.queue_free)
