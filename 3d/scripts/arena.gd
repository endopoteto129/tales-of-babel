# 戦闘の舞台：塔の中の草原。空・霧・遠くの塔の内壁・石の輪・草・木
class_name Arena
extends RefCounted

static func build(root: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.28, 0.5, 0.85)
	sm.sky_horizon_color = Color(0.78, 0.86, 0.95)
	sm.ground_horizon_color = Color(0.7, 0.78, 0.8)
	sm.ground_bottom_color = Color(0.35, 0.42, 0.35)
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.68, 0.85)
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.0
	e.fog_enabled = true
	e.fog_light_color = Color(0.75, 0.84, 0.95)
	e.fog_density = 0.0035
	e.fog_sky_affect = 0.25
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 1.25
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.08
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 35, 0)
	sun.light_energy = 1.0
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	root.add_child(sun)
	_ground(root)
	_grass(root)
	_stones(root)
	_trees(root)
	_tower(root)

static func _ground(root: Node3D) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	pm.subdivide_width = 1
	pm.subdivide_depth = 1
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ground.gdshader")
	mi.material_override = m
	root.add_child(mi)

static func _grass(root: Node3D) -> void:
	var blade := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.07
	var h := 0.55
	for v in [[Vector3(-w, 0, 0), Vector2(0, 0)], [Vector3(w, 0, 0), Vector2(1, 0)], [Vector3(0, h, 0), Vector2(0.5, 1)]]:
		st.set_uv(v[1]); st.set_normal(Vector3.UP); st.add_vertex(v[0])
	blade = st.commit()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade
	var n := 9000
	mm.instance_count = n
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		var r := rng.randf_range(17.0, 60.0) if i > 1500 else rng.randf_range(6.5, 21.0)
		var a := rng.randf() * TAU
		var s := rng.randf_range(0.6, 1.5) * (0.6 if r < 21.0 else 1.0)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.6), s))
		b = b.rotated(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0, 0.3))
		mm.set_instance_transform(i, Transform3D(b, Vector3(cos(a) * r, 0, sin(a) * r)))
		mm.set_instance_color(i, Color(rng.randf(), 0, 0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/grass.gdshader")
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)

static func _stones(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var mat := Toon.mat(Color(0.66, 0.66, 0.62), 0.03)
	var moss := Toon.mat(Color(0.42, 0.58, 0.32), 0.02)
	for i in 14:
		var a := TAU * i / 14.0 + 0.1
		var s := MeshInstance3D.new()
		var h := rng.randf_range(2.0, 3.6)
		s.mesh = Toon.box(Vector3(1.1, h, 0.7))
		s.material_override = mat
		s.position = Vector3(cos(a) * 23.5, h * 0.5 - 0.1, sin(a) * 23.5)
		s.rotation = Vector3(rng.randf_range(-0.08, 0.08), -a + PI * 0.5, rng.randf_range(-0.06, 0.06))
		root.add_child(s)
		var top := MeshInstance3D.new()
		top.mesh = Toon.box(Vector3(1.2, 0.25, 0.8))
		top.material_override = moss
		top.position = Vector3(0, h * 0.5, 0)
		s.add_child(top)
	for i in 30:
		var r := MeshInstance3D.new()
		r.mesh = Toon.sphere(rng.randf_range(0.3, 0.9), 6, 8)
		r.material_override = mat
		var a := rng.randf() * TAU
		var d := rng.randf_range(24.0, 45.0)
		r.position = Vector3(cos(a) * d, 0.1, sin(a) * d)
		r.scale = Vector3(1.3, 0.7, 1.0)
		root.add_child(r)

static func _trees(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var trunk := Toon.mat(Color(0.45, 0.32, 0.22), 0.03)
	var leaves := [Toon.mat(Color(0.3, 0.55, 0.28), 0.04), Toon.mat(Color(0.38, 0.62, 0.3), 0.04), Toon.mat(Color(0.26, 0.48, 0.3), 0.04)]
	for i in 46:
		var a := rng.randf() * TAU
		var d := rng.randf_range(30.0, 75.0)
		var t := Node3D.new()
		t.position = Vector3(cos(a) * d, 0, sin(a) * d)
		var s := rng.randf_range(0.8, 1.6)
		t.scale = Vector3.ONE * s
		var tr := MeshInstance3D.new()
		tr.mesh = Toon.cyl(0.25, 0.35, 3.0, 8)
		tr.material_override = trunk
		tr.position.y = 1.5
		t.add_child(tr)
		for k in 3:
			var l := MeshInstance3D.new()
			l.mesh = Toon.sphere(1.6 - k * 0.3, 8, 12)
			l.material_override = leaves[rng.randi() % 3]
			l.position = Vector3(rng.randf_range(-0.5, 0.5), 3.6 + k * 1.0, rng.randf_range(-0.5, 0.5))
			t.add_child(l)
		root.add_child(t)

# 塔の中の草原：遠くに円筒の内壁がうっすら見え、天井の開口部から光が落ちる
static func _tower(root: Node3D) -> void:
	var wall := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 190.0; cm.bottom_radius = 190.0; cm.height = 160.0; cm.radial_segments = 48
	cm.cap_top = false; cm.cap_bottom = false
	wall.mesh = cm
	var m := Toon.mat(Color(0.62, 0.6, 0.66), 0.0)
	m.set_shader_parameter("rim", 0.0)
	wall.material_override = m
	wall.position.y = 60.0
	wall.scale = Vector3(-1, 1, 1)   # 内側を向ける
	root.add_child(wall)
	# 内壁の横帯（階層の継ぎ目）
	for k in 4:
		var band := MeshInstance3D.new()
		var b := CylinderMesh.new()
		b.top_radius = 188.0; b.bottom_radius = 188.0; b.height = 2.0; b.radial_segments = 48; b.cap_top = false; b.cap_bottom = false
		band.mesh = b
		band.material_override = Toon.mat(Color(0.5, 0.48, 0.55), 0.0)
		band.position.y = 25.0 + k * 30.0
		band.scale = Vector3(-1, 1, 1)
		root.add_child(band)
	# 光の柱（上層へのエレベーター）
	var pillar := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 3.0; pc.bottom_radius = 3.0; pc.height = 200.0; pc.cap_top = false; pc.cap_bottom = false
	pillar.mesh = pc
	pillar.material_override = Toon.add_mat(Color(0.6, 0.8, 1.0), 3, 0.35)
	pillar.position = Vector3(30, 100, -120)
	root.add_child(pillar)
