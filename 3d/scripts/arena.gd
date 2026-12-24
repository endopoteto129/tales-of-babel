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
	e.ambient_light_energy = 0.3
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.9
	e.fog_enabled = true
	e.fog_light_color = Color(0.75, 0.84, 0.95)
	e.fog_density = 0.002
	e.fog_sky_affect = 0.25
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 1.25
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.08
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		# PC版(Forward+)だけの上乗せ：接地の陰り・やわらかい影・空気の奥行き
		e.ssao_enabled = true
		e.ssao_radius = 1.2
		e.ssao_intensity = 1.6
		e.ssil_enabled = true
		e.fog_density = 0.0035
		e.volumetric_fog_enabled = true
		e.volumetric_fog_density = 0.008
		e.volumetric_fog_albedo = Color(0.85, 0.9, 1.0)
		e.volumetric_fog_length = 80.0
		e.glow_intensity = 0.8
		e.adjustment_contrast = 1.05
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 35, 0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sun.light_angular_distance = 1.5
		sun.directional_shadow_max_distance = 80.0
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

const NAT := "res://assets/nature/"

static func _place(root: Node3D, name: String, pos: Vector3, yaw: float, sc: float) -> Node3D:
	var path := NAT + name + ".gltf"
	if not ResourceLoader.exists(path):
		return null
	var n := (load(path) as PackedScene).instantiate() as Node3D
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE * sc
	root.add_child(n)
	return n

# 石の輪（戦闘場の外周）と、まわりの岩・小石
static func _stones(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var rocks := ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]
	for i in 14:
		var a := TAU * i / 14.0 + 0.1
		_place(root, rocks[i % 3], Vector3(cos(a) * 23.5, -0.15, sin(a) * 23.5), rng.randf() * TAU, rng.randf_range(0.9, 1.4))
	for i in 26:
		var a := rng.randf() * TAU
		var d := rng.randf_range(26.0, 50.0)
		_place(root, rocks[rng.randi() % 3], Vector3(cos(a) * d, -0.2, sin(a) * d), rng.randf() * TAU, rng.randf_range(0.5, 1.8))
	var pebbles := ["Pebble_Round_1", "Pebble_Round_2", "Pebble_Square_1"]
	for i in 40:
		var a := rng.randf() * TAU
		var d := rng.randf_range(9.0, 30.0)
		_place(root, pebbles[rng.randi() % 3], Vector3(cos(a) * d, 0, sin(a) * d), rng.randf() * TAU, rng.randf_range(0.8, 1.6))

# 木・茂み・草花。戦闘場の外側ほど背が高いものを置く
static func _trees(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var trees := ["CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4", "CommonTree_5", "CommonTree_1", "CommonTree_3", "TwistedTree_1", "Pine_1", "Pine_2", "Pine_3"]
	for i in 70:
		var a := rng.randf() * TAU
		var d := rng.randf_range(30.0, 80.0)
		_place(root, trees[rng.randi() % trees.size()], Vector3(cos(a) * d, -0.2, sin(a) * d), rng.randf() * TAU, rng.randf_range(1.1, 1.9))
	var bushes := ["Bush_Common", "Bush_Common_Flowers", "Fern_1", "Plant_1_Big"]
	for i in 60:
		var a := rng.randf() * TAU
		var d := rng.randf_range(22.0, 40.0)
		_place(root, bushes[rng.randi() % bushes.size()], Vector3(cos(a) * d, -0.1, sin(a) * d), rng.randf() * TAU, rng.randf_range(0.9, 1.6))
	var flowers := ["Flower_3_Group", "Flower_4_Group", "Grass_Common_Tall", "Grass_Wispy_Tall", "Clover_1", "Mushroom_Common"]
	for i in 140:
		var a := rng.randf() * TAU
		var k := rng.randi() % flowers.size()
		# 背の高い草はカメラの前をふさがないよう外側だけ
		var d := rng.randf_range(24.0, 36.0) if k == 2 or k == 3 else rng.randf_range(14.0, 34.0)
		_place(root, flowers[k], Vector3(cos(a) * d, 0, sin(a) * d), rng.randf() * TAU, rng.randf_range(0.8, 1.4))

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
	pillar.material_override = Toon.add_mat(Color(0.6, 0.8, 1.0), 3, 0.18)
	pillar.position = Vector3(30, 100, -120)
	root.add_child(pillar)
