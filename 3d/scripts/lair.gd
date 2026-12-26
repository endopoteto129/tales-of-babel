# 巨獣の住みか：獲物の巨大なあばら骨、倒れた柱、爪あと。ボス戦の戦闘場と、フィールドの巣の奥に置く
extends RefCounted

static var _bone: ShaderMaterial
static func bone_mat() -> ShaderMaterial:
	if _bone == null:
		_bone = Toon.mat(Color(0.93, 0.85, 0.68), 0.02, 0.0, 0.0)
		_bone.set_shader_parameter("paint_tex", load("res://assets/painted/stone.png"))
		_bone.set_shader_parameter("paint", 0.35)
		_bone.set_shader_parameter("paint_scale", 0.2)
		_bone.set_shader_parameter("shade", Color(0.42, 0.42, 0.68))
	return _bone

# 根元が太く、先へ細る曲がった骨。cut<1 で途中から折れる。+Z へ倒れ込む
static func rib(height: float, lean: float, cut := 1.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 22
	var m := 12
	var pts: Array = []
	for i in n + 1:
		var t := cut * i / float(n)
		# 外へふくらんでから内へ巻き込む弧
		var a := lerpf(-0.35, 1.55, t)
		pts.append(Vector3(0, height * (sin(a) - sin(-0.35)) / (1.0 + sin(0.35)), lean * (1.0 - cos(a) - (1.0 - cos(0.35)))))
	for i in n + 1:
		var t := cut * i / float(n)
		var tan: Vector3 = ((pts[min(i + 1, n)] as Vector3) - (pts[max(i - 1, 0)] as Vector3)).normalized()
		var side := Vector3.RIGHT
		var nor := side.cross(tan)
		var r := height * 0.075 * (pow(1.0 - t, 0.6) * 0.92 + 0.08) * (1.0 + 0.35 * exp(-t * 14.0))
		if cut < 1.0 and i == n:
			r *= 0.55
		for j in m + 1:
			var b := TAU * j / m
			var d := side * cos(b) * 0.72 + nor * sin(b)
			st.set_normal((side * cos(b) / 0.72 + nor * sin(b)).normalized())
			st.add_vertex(pts[i] + d * r * (1.0 + (0.16 * sin(j * 2.1) if cut < 1.0 and i >= n - 1 else 0.0)))
	for i in n:
		for j in m:
			var a := i * (m + 1) + j
			st.add_index(a); st.add_index(a + 1); st.add_index(a + m + 1)
			st.add_index(a + 1); st.add_index(a + m + 2); st.add_index(a + m + 1)
	# 先のふた
	var c := (n + 1) * (m + 1)
	st.set_normal(((pts[n] as Vector3) - (pts[n - 1] as Vector3)).normalized())
	st.add_vertex(pts[n])
	for j in m:
		st.add_index(n * (m + 1) + j); st.add_index(n * (m + 1) + j + 1); st.add_index(c)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = bone_mat()
	return mi

# 円形に並ぶあばら骨。from〜to（角度）の間だけ
static func ribs(root: Node3D, at: Vector3, radius: float, count: int, tall: float, from := 0.0, to := TAU, seed := 5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in count:
		var a := lerpf(from, to, (i + 0.5) / count) + rng.randf_range(-0.05, 0.05)
		var p := at + Vector3(cos(a), 0, sin(a)) * (radius + rng.randf_range(-0.6, 0.9))
		var r := rib(tall * rng.randf_range(0.78, 1.15), tall * 0.42, rng.randf_range(0.45, 0.7) if i % 4 == 2 else 1.0)
		r.position = Vector3(p.x, Arena.h(p.x, p.z) - tall * 0.05, p.z)
		r.rotation = Vector3(rng.randf_range(-0.06, 0.06), PI * 1.5 - a + rng.randf_range(-0.18, 0.18), rng.randf_range(-0.1, 0.1))
		root.add_child(r)

# 倒れて割れた柱
static func column(root: Node3D, at: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var c := Node3D.new()
	c.position = at
	c.rotation.y = yaw
	root.add_child(c)
	var x := 0.0
	for k in 4:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		var l := rng.randf_range(1.1, 1.7)
		cm.top_radius = 0.62; cm.bottom_radius = 0.66; cm.height = l; cm.radial_segments = 14
		mi.mesh = cm
		mi.material_override = Arena.ruin_mat()
		mi.position = Vector3(x + l * 0.5, 0.42 - k * 0.05, rng.randf_range(-0.12, 0.12) * k)
		mi.rotation = Vector3(0, rng.randf_range(-0.12, 0.12) * k, PI * 0.5 + rng.randf_range(-0.05, 0.05))
		c.add_child(mi)
		x += l + rng.randf_range(0.03, 0.35) * k

# 地面をえぐった3本の爪あと
static func claw(root: Node3D, at: Vector3, yaw: float, length: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var l: float = length * [0.8, 1.0, 0.72][k]
		var x0: float = (k - 1) * 0.62
		for i in 12:
			var pts := []
			for q in [i, i + 1]:
				var t: float = q / 12.0
				var w := 0.17 * sin(PI * pow(t, 0.7)) + 0.004
				var cx := x0 + 0.5 * t * t
				pts.append(Vector3(cx - w, 0, (t - 0.5) * l)); pts.append(Vector3(cx + w, 0, (t - 0.5) * l))
			for v in [pts[0], pts[1], pts[2], pts[1], pts[3], pts[2]]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.36, 0.25, 0.19)
	m.roughness = 0.97
	mi.material_override = m
	mi.position = at + Vector3(0, 0.02, 0)
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

# ボス戦の戦闘場
static func dress(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	ribs(root, Vector3.ZERO, 22.5, 14, 9.0)
	for i in 6:
		var a := TAU * (i + 0.3) / 6.0
		column(root, Vector3(cos(a) * 19.0, 0, sin(a) * 19.0), rng.randf() * TAU, rng)
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf_range(-0.3, 0.3)
		var d := rng.randf_range(5.0, 14.0)
		claw(root, Vector3(cos(a) * d, 0, sin(a) * d), rng.randf() * TAU, rng.randf_range(2.6, 4.2))
