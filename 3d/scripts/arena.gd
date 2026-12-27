# 戦闘の舞台：塔の中の草原。空・霧・遠くの塔の内壁・石の輪・草・木
class_name Arena
extends RefCounted

# フィールドで使う：木や岩を置かない場所 [Vector2中心, 半径] と、歩きでぶつかる障害物 [Vector2, 半径]
static var clear_zones: Array = []
static var obstacles: Array = []
# 草を生やさない円 [Vector2中心, 半径]（焚き火のまわりなど）
static var grass_clear: Array = []
# フィールドの起伏：(x, z) -> 高さ。空なら平地（戦闘場）
# 小物（草花も含む）を一切置かない円 [Vector2, 半径]。草は生える（高台の上など）
static var prop_clear: Array = []
# 木・岩・茂みを置いてよい所（フィールドが道の外だけに絞る）
static var solid_ok: Callable
# 踏み固められた道（0〜1）。フィールドが渡すと、地面の土の筋と草の薄さに使う（戦闘場の中央の土の広場は消す）
static var trail: Callable
static var trail_tex: Texture2D
static var grass_h: Callable
const TRAIL_HALF := 56.0
# 戦闘場の景色。meadow=花の草原、wood=森、court=遺跡の石畳、rocks=岩場、lair=巨獣の住みか
static var theme := "meadow"
static var battle_ring := false   # 戦闘場：輪の中の草を短くして足元を見せる
static var height: Callable = Callable()
# 層ごとの空気（環境・太陽の色）を上書きする関数 (Environment, DirectionalLight3D)。戦闘場にも引き継ぐ
static var mood: Callable = Callable()
static var steep: Callable = Callable()   # (x, z) -> 傾き。草や小物を崖・水に置かないため

static func h(x: float, z: float) -> float:
	return height.call(x, z) if height.is_valid() else 0.0

# 草や小物を置いてよいか（水の中・崖の面はだめ）
# 草も小物も置かない四角（街の石畳の中など）
static var bare_rects: Array = []

static func placeable(x: float, z: float) -> bool:
	for r in bare_rects:
		if (r as Rect2).has_point(Vector2(x, z)):
			return false
	if not height.is_valid():
		return true
	if h(x, z) < -0.3:
		return false
	return not steep.is_valid() or steep.call(x, z) < 0.7

static func build(root: Node3D) -> void:
	obstacles.clear()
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
		sun.light_volumetric_fog_energy = 0.6   # 木の影が霧の粗い格子で地面に四角く出るのを抑える
	if Look.is_pc():
		Look.setup_env(e, sun)
	else:
		# Web版も手描きの空（塔の内壁）を出す
		var ssm := ShaderMaterial.new()
		ssm.shader = load("res://shaders/sky.gdshader")
		ssm.set_shader_parameter("pano", load("res://assets/painted/sky_f1.png"))
		ssm.set_shader_parameter("use_pano", 1.0)
		ssm.set_shader_parameter("pano_turn", 0.67)
		sky.sky_material = ssm
		sun.light_color = Color(1.0, 0.85, 0.66)
		e.fog_light_color = Color(0.64, 0.68, 0.88)
		e.fog_sky_affect = 0.1
	# 画質の切り分け用（テストのみ）
	var ua := OS.get_cmdline_user_args()
	if "--no_vfog" in ua: e.volumetric_fog_enabled = false
	if "--no_ssil" in ua: e.ssil_enabled = false
	if "--no_ssao" in ua: e.ssao_enabled = false
	if mood.is_valid():
		mood.call(e, sun)
	root.add_child(sun)
	_ground(root)
	_grass(root)
	_trees(root)
	_stones(root)   # 木を先に：蔦が木の葉の素材を使う
	if not trail.is_valid():
		preload("res://scripts/lair.gd").dress(root, theme)
	_tower(root)
	if Look.is_pc():
		_mountains(root)
	_motes(root)

static func _ground(root: Node3D) -> void:
	if height.is_valid():
		_ground_hf(root)
		return
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	pm.subdivide_width = 1
	pm.subdivide_depth = 1
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ground.gdshader")
	_paint_ground(m)
	if theme == "lair" or theme == "court":
		m.set_shader_parameter("dirt_in", 11.5)
		m.set_shader_parameter("dirt_out", 18.0)
	if theme == "court":
		m.set_shader_parameter("pave", 1.0)
	m.set_shader_parameter("flags", {"wood": 0.45, "rocks": 0.3, "lair": 0.0}.get(theme, 0.8))
	mi.material_override = m
	root.add_child(mi)

# コンセプトアートの手描きテクスチャを地面に貼る
static func _paint_ground(m: ShaderMaterial) -> void:
	m.set_shader_parameter("grass_tex", load("res://assets/painted/grass.png"))
	m.set_shader_parameter("path_tex", load("res://assets/painted/path.png"))
	m.set_shader_parameter("rock_tex", load("res://assets/painted/rock.png"))
	m.set_shader_parameter("use_paint", 1.0)
	m.set_shader_parameter("stone_gain", Vector3(0.92, 0.88, 0.80) if Look.is_pc() else Vector3(1.40, 1.47, 1.66))

# 起伏のある地面：中央 ±54m を 0.5m 格子の高さ場で、その外は平らな帯で囲む
static func _ground_hf(root: Node3D) -> void:
	var half := 54.0
	var stp := 0.5
	var n := int(half * 2.0 / stp)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hs := PackedFloat32Array()
	hs.resize((n + 1) * (n + 1))
	for j in n + 1:
		for i in n + 1:
			hs[j * (n + 1) + i] = h(-half + i * stp, -half + j * stp)
	for j in n + 1:
		for i in n + 1:
			var x := -half + i * stp
			var z := -half + j * stp
			var hl: float = hs[j * (n + 1) + max(i - 1, 0)]
			var hr: float = hs[j * (n + 1) + min(i + 1, n)]
			var hd: float = hs[max(j - 1, 0) * (n + 1) + i]
			var hu: float = hs[min(j + 1, n) * (n + 1) + i]
			st.set_normal(Vector3(hl - hr, 2.0 * stp, hd - hu).normalized())
			st.add_vertex(Vector3(x, hs[j * (n + 1) + i], z))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			st.add_index(a); st.add_index(a + 1); st.add_index(a + n + 1)
			st.add_index(a + 1); st.add_index(a + n + 2); st.add_index(a + n + 1)
	# 外周：平らな帯4枚
	var big := 200.0
	var ring := [[-big, -big, big, -half], [-big, half, big, big], [-big, -half, -half, half], [half, -half, big, half]]
	for r in ring:
		var b := (n + 1) * (n + 1) + ring.find(r) * 4
		st.set_normal(Vector3.UP); st.add_vertex(Vector3(r[0], 0, r[1]))
		st.set_normal(Vector3.UP); st.add_vertex(Vector3(r[2], 0, r[1]))
		st.set_normal(Vector3.UP); st.add_vertex(Vector3(r[2], 0, r[3]))
		st.set_normal(Vector3.UP); st.add_vertex(Vector3(r[0], 0, r[3]))
		st.add_index(b); st.add_index(b + 1); st.add_index(b + 2)
		st.add_index(b); st.add_index(b + 2); st.add_index(b + 3)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ground.gdshader")
	_paint_ground(m)
	if trail_tex:
		m.set_shader_parameter("trail_mask", trail_tex)
		m.set_shader_parameter("use_trail", 1.0)
		m.set_shader_parameter("trail_half", TRAIL_HALF)
		m.set_shader_parameter("rock_hi", 0.5)
		m.set_shader_parameter("rock_lo", 0.3)
		for k in mini(grass_clear.size(), 2):   # 焚き火のまわりと、巨獣の寝床
			var gc: Array = grass_clear[k]
			m.set_shader_parameter(["spot_a", "spot_b"][k], Vector4(gc[0].x, gc[0].y, gc[1] * (0.8 if k == 0 else 1.05), 0.8 if k == 0 else 0.3))
	mi.material_override = m
	root.add_child(mi)

static func _grass(root: Node3D) -> void:
	if Look.is_pc():
		_grass_pc(root)
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_blade(st, Transform3D.IDENTITY, 0.07)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = st.commit()
	var n := 9000
	mm.instance_count = n
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		var r := rng.randf_range(17.0, 60.0) if i > n / 6 else rng.randf_range(6.5, 21.0)
		var a := rng.randf() * TAU
		var sc := rng.randf_range(0.6, 1.5) * (0.6 if r < 21.0 else 1.0)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.8, 1.6), sc))
		b = b.rotated(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0, 0.3))
		var gx := cos(a) * r
		var gz := sin(a) * r
		var bald := not placeable(gx, gz)
		for z in grass_clear:   # 焚き火のまわりと寝床には生やさない（PC版と同じ）
			bald = bald or Vector2(gx, gz).distance_to(z[0]) < z[1]
		if bald:
			b = b.scaled(Vector3.ZERO)
		mm.set_instance_transform(i, Transform3D(b, Vector3(gx, h(gx, gz), gz)))
		mm.set_instance_color(i, Color(rng.randf(), rng.randf(), 0))
	_grass_node(root, mm)

# 少し前へ反った2節の葉を1枚。UV.y が根元0→先端1
static func _blade(st: SurfaceTool, xf: Transform3D, w: float) -> void:
	var pts := [[-w, 0.0, 0.0, 0.0], [w, 0.0, 0.0, 0.0], [-w * 0.7, 0.3, 0.05, 0.5], [w * 0.7, 0.3, 0.05, 0.5], [0.0, 0.58, 0.16, 1.0]]
	var nrm := (xf.basis * Vector3(0, 0.6, 0.8)).normalized()
	for tri in [[0, 1, 3], [0, 3, 2], [2, 3, 4]]:
		for k in tri:
			var p: Array = pts[k]
			st.set_uv(Vector2(0.5 + p[0] / (2.0 * w), p[3]))
			st.set_normal(nrm)
			st.add_vertex(xf * Vector3(p[0], p[1], p[2]))

static func _grass_node(root: Node3D, mm: MultiMesh) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/grass.gdshader")
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)
	return mmi

# PC版：葉を束ねた「株」を12m四方の区画ごとに敷き詰める。重くなりすぎないよう、区画ごとに距離で切り替える：
#   カメラから35m以内 … 7枚の株を1m²あたり8株（約56枚）
#   35〜80m          … 3枚の株を半分の数だけ（遠くは細部が見えないので、色の面として見えれば十分）
#   80m より先        … 描かず、下に敷いた地面の色に任せる
# 画面内の草はおよそ30万三角形（以前のまばらな草の約3倍）に収まる
static func _tuft(blades: int, seed: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trng := RandomNumberGenerator.new()
	trng.seed = seed
	for k in blades:
		var off := Vector3(trng.randf_range(-0.13, 0.13), 0, trng.randf_range(-0.13, 0.13))
		var hb := trng.randf_range(0.7, 1.45)
		var b := Basis(Vector3.UP, trng.randf() * TAU).scaled(Vector3(1, hb, 1))
		b = Basis(Vector3(off.z, 0, -off.x).normalized() if off.length() > 0.01 else Vector3.RIGHT, trng.randf_range(0.12, 0.45)) * b   # 外へしなる柔らかい葉
		_blade(st, Transform3D(b, off), 0.062 if blades > 3 else 0.085)
	return st.commit()

static func _grass_pc(root: Node3D) -> void:
	var near_mesh := _tuft(7, 3)
	var far_mesh := _tuft(3, 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var fn := FastNoiseLite.new()
	fn.seed = 5
	fn.frequency = 0.06
	var cell := 12.0
	var bare := 8.0 if theme == "lair" or theme == "court" else 0.0   # 土の広場が広いぶん、草を外へ
	for gx in range(-6, 6):
		for gz in range(-6, 6):
			var c0 := Vector2(gx * cell, gz * cell)
			var cc := c0 + Vector2(cell * 0.5, cell * 0.5)
			if cc.length() > 68.0:
				continue
			# 戦闘の輪(半径26m以内)はカメラが低く手前の地面が見えやすいので、少し密に
			var tries := int(cell * cell * (7.5 if cc.length() < 26.0 else 5.5))
			var xs: Array = []
			for i in tries:
				var p := c0 + Vector2(rng.randf() * cell, rng.randf() * cell)
				var r := p.length()
				if r > 64.0:
					continue
				var skip := false
				var edge := smoothstep(6.3 + bare, 10.0 + bare, r) if not trail.is_valid() else 1.0   # 土の広場の縁ほど低く（境目をなじませる）
				if trail.is_valid():
					var tv: float = trail.call(p.x, p.y)
					if tv > 0.5 or rng.randf() < tv * 1.4:
						continue   # 道の上は草なし、縁で段階的に生える
					edge = 1.0 - tv * 0.75
					# 歩く所（道と広場）は草を低めに：足元とキャラが草に埋もれないように
					if grass_h.is_valid():
						edge *= float(grass_h.call(p.x, p.y))
				for z in grass_clear:
					var dz: float = p.distance_to(z[0])
					if dz < z[1] and rng.randf() > smoothstep(z[1] - 1.0, z[1], dz):
						skip = true
					edge = min(edge, smoothstep(z[1] - 1.0, z[1] + 2.0, dz))
				if skip or not placeable(p.x, p.y):
					continue
				# 岩肌（急斜面）には草を生やさない：崖の面に草がまばらに刺さって見えるため
				if trail.is_valid():
					var hc := h(p.x, p.y)
					if max(abs(h(p.x + 0.4, p.y) - hc), abs(h(p.x, p.y + 0.4) - hc)) > 0.4:
						continue
				# 土の広場(半径約7m)の縁は確率で薄くする
				if not trail.is_valid() and r < 9.5 + bare and rng.randf() > smoothstep(6.3 + bare, 9.5 + bare, r):
					continue
				var cl := (fn.get_noise_2d(p.x, p.y) + 1.0) * 0.5
				# フィールドでは草の密度にムラ（均一な水玉模様にしない）：大きなノイズで疎な所をつくる
				if trail.is_valid():
					var dn := (fn.get_noise_2d(p.x * 0.35 + 91.0, p.y * 0.35 - 37.0) + 1.0) * 0.5
					# 疎な所は地面がのぞく（0）〜濃い所（1）まで、強弱をはっきり
					if rng.randf() > smoothstep(0.32, 0.6, dn):
						continue
				var hs: float = lerp(0.75, 1.45, smoothstep(0.25, 0.75, cl)) * (0.85 if r < 21.0 else 1.0) * lerp(0.35, 1.0, edge)
				if battle_ring:
					hs *= lerp(0.38, 1.0, smoothstep(15.0, 21.0, r))
				elif trail.is_valid():
					hs *= 1.3   # フィールドはキーアートのような長く柔らかい草（道の上は上で間引き済み）
				var sc := rng.randf_range(0.8, 1.25)
				var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * hs * rng.randf_range(0.85, 1.2), sc))
				xs.append([Transform3D(b, Vector3(p.x, h(p.x, p.y), p.y)), Color(rng.randf(), rng.randf(), 0)])
			if xs.is_empty():
				continue
			for lod in 2:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_colors = true
				mm.mesh = near_mesh if lod == 0 else far_mesh
				var step := 1 if lod == 0 else 2
				mm.instance_count = int(ceil(xs.size() / float(step)))
				for i in mm.instance_count:
					var x: Array = xs[i * step]
					var xf: Transform3D = x[0]
					if lod == 1:
						xf.basis = xf.basis.scaled(Vector3(1.3, 1.0, 1.3))
					mm.set_instance_transform(i, xf)
					mm.set_instance_color(i, x[1])
				var mmi := _grass_node(root, mm)
				if lod == 0:
					mmi.visibility_range_end = 35.0
					mmi.visibility_range_end_margin = 4.0
				else:
					mmi.visibility_range_begin = 35.0
					mmi.visibility_range_begin_margin = 4.0
					mmi.visibility_range_end = 80.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

const NAT := "res://assets/nature/"
const WIND_MATS := ["Leaves", "Leaf", "Grass", "Flower", "Fern", "Plant", "Clover", "Bush"]
static var _wind_cache := {}

# 岩の青灰色を、草原と崖の暖かい土色に寄せる（元のテクスチャに色を掛ける）
static func _warm_rock(n: Node) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = Toon.rock_mat()

# 葉や草花のマテリアルを、風で揺れるシェーダーに差し替える（元テクスチャはそのまま使う）
static func _windify(n: Node, amp: float) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as BaseMaterial3D
			if m == null:
				continue
			var hit := false
			for k in WIND_MATS:
				if m.resource_name.contains(k):
					hit = true
			if not hit:
				continue
			var key := "%s:%.3f:%d" % [m.resource_name, amp, int((mi as MeshInstance3D).get_aabb().size.y * 4.0)]
			if not _wind_cache.has(key):
				var sm := ShaderMaterial.new()
				sm.shader = preload("res://shaders/foliage_wind.gdshader")
				sm.set_shader_parameter("albedo_tex", m.albedo_texture)
				sm.set_shader_parameter("tint", m.albedo_color)
				sm.set_shader_parameter("cutoff", m.alpha_scissor_threshold if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.2)
				sm.set_shader_parameter("wind", amp)
				if amp < 0.05 and Look.is_pc():
					# 木：樹冠をひとかたまりの球として陰影をつける
					var aabb := (mi as MeshInstance3D).get_aabb()
					sm.set_shader_parameter("sphere", 0.75)
					sm.set_shader_parameter("canopy_y", aabb.position.y + aabb.size.y * 0.62)
				_wind_cache[key] = sm
			(mi as MeshInstance3D).set_surface_override_material(i, _wind_cache[key])

static func _place(root: Node3D, name: String, pos: Vector3, yaw: float, sc: float) -> Node3D:
	var path := NAT + name + ".gltf"
	if not ResourceLoader.exists(path):
		return null
	for z in grass_clear:
		if Vector2(pos.x, pos.z).distance_to(z[0]) < z[1] + 1.0:
			return null
	if not placeable(pos.x, pos.z):
		return null
	for z in prop_clear:
		if Vector2(pos.x, pos.z).distance_to(z[0]) < z[1]:
			return null
	# 草花は踏み固められた道の上には置かない
	if trail.is_valid() and not (name.contains("Tree") or name.begins_with("Pine") or name.begins_with("Rock") or name.begins_with("Bush") or name.begins_with("Pebble")) and float(trail.call(pos.x, pos.z)) > 0.25:
		return null
	var base_h := h(pos.x, pos.z)
	if name.begins_with("Rock") and trail.is_valid():
		# 岩は足場の一番低い所まで沈め、急斜面の上には置かない（浮いて見えるため）
		var lo := base_h
		var hi := base_h
		for k in 6:
			var a := TAU * k / 6.0
			var q := h(pos.x + cos(a) * sc, pos.z + sin(a) * sc)
			lo = min(lo, q); hi = max(hi, q)
		if hi - lo > 1.1 * sc:
			return null
		base_h = lo - 0.18 * sc
	pos.y += base_h
	if not trail.is_valid() and name.begins_with("Flower"):
		# 戦う広さ（半径21m）の中の花は膝の高さまで。キャラを隠さない
		sc *= (0.42 if theme == "meadow" else 0.24) if Vector2(pos.x, pos.z).length() < 23.0 else 0.55
	if trail.is_valid() and (name.begins_with("Flower") or name.contains("Tall")):
		sc *= 0.6   # 草花はキャラより小さく（手前で狼を隠さない）
	var solid := name.contains("Tree") or name.begins_with("Pine") or name.begins_with("Rock") or name.begins_with("Bush")
	if solid:
		if solid_ok.is_valid() and not solid_ok.call(pos.x, pos.z):
			return null
		for z in clear_zones:
			if Vector2(pos.x, pos.z).distance_to(z[0]) < z[1]:
				return null
		var rad := (0.7 if name.begins_with("Bush") else 0.9) * sc
		if name.begins_with("Rock"): rad = 1.1 * sc
		obstacles.append([Vector2(pos.x, pos.z), rad])
	var n := (load(path) as PackedScene).instantiate() as Node3D
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE * sc
	root.add_child(n)
	if name.begins_with("Rock") or name.begins_with("Pebble"):
		_warm_rock(n)
		return n
	if name.begins_with("Mushroom"):
		return n
	# 木は幹がしならないよう控えめ、草花は大きめに揺らす
	_windify(n, 0.012 if name.contains("Tree") or name.begins_with("Pine") else 0.09)
	if name.begins_with("CommonTree") or name.begins_with("Bush_Common"):
		_paint_canopy(n, int(pos.x * 13.0 + pos.z * 7.0))
	return n

# 広葉樹の葉を、手描きの葉の塊（設定画と同じ筆致）を貼った板の群れに置き換える
static var _leaf_mat: ShaderMaterial
static var _hide_mat: ShaderMaterial
static func _paint_canopy(n: Node, seed: int) -> void:
	if _leaf_mat == null:
		_leaf_mat = ShaderMaterial.new()
		_leaf_mat.shader = preload("res://shaders/leafcard.gdshader")
		_leaf_mat.set_shader_parameter("atlas", load("res://assets/painted/leaves.png"))
		if not Look.is_pc():   # ブラウザ版は明るい面が白く飛んで水色に見えるので、黄緑へ寄せる
			_leaf_mat.set_shader_parameter("tint", Color(0.88, 0.86, 0.62))
			_leaf_mat.set_shader_parameter("shade", Color(0.50, 0.58, 0.62))
		_hide_mat = ShaderMaterial.new()
		var hs := Shader.new()
		hs.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nvoid fragment() { discard; }\n"
		_hide_mat.shader = hs
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i)
			if m == null or not m.resource_name.contains("Leaves"):
				continue
			var verts: PackedVector3Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			if verts.is_empty():
				continue
			var ab := AABB(verts[0], Vector3.ZERO)
			for v in verts:
				ab = ab.expand(v)
			(mi as MeshInstance3D).set_surface_override_material(i, _hide_mat)
			var c := ab.get_center()
			var e := ab.size * 0.5
			var count := clampi(int(e.x * e.y * e.z * 3.0), 24, 110)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			var q := QuadMesh.new()
			var cs := clampf(min(e.x, e.z) * 0.85, 0.8, 2.2)
			q.size = Vector2(cs, cs)
			mm.mesh = q
			mm.instance_count = count
			for k in count:
				# 楕円体の表面寄りに散らす（中はすかすかにしない程度に少し入れる）
				var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 1), rng.randf_range(-1, 1)).normalized()
				var r := rng.randf_range(0.55, 0.95)
				var p := c + d * e * r
				mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.8, 1.2)), p))
				mm.set_instance_custom_data(k, Color(rng.randf(), d.x * 0.5 + 0.5, d.y * 0.5 + 0.5, d.z * 0.5 + 0.5))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = _leaf_mat
			(mi as MeshInstance3D).add_child(mmi)

# 石の輪（戦闘場の外周）と、まわりの岩・小石
static var _ruin_mat: ShaderMaterial
static var _ruin_one: ShaderMaterial   # 迫石・帯石・落ちた石：箱ひとつが石ひとつ
static func ruin_mat() -> ShaderMaterial:
	if _ruin_mat == null:
		_ruin_mat = Toon.mat(Color(0.86, 0.8, 0.7), 0.014)
		_ruin_mat.set_shader_parameter("paint_tex", load("res://assets/painted/stone.png"))
		_ruin_mat.set_shader_parameter("paint", 1.0)
		_ruin_mat.set_shader_parameter("paint_scale", 0.26)
		_ruin_mat.set_shader_parameter("shade", Color(0.66, 0.52, 0.56))   # 影は紫がかった茶
		_ruin_mat.set_shader_parameter("rim", 0.0)
		_ruin_mat.set_shader_parameter("blocks", 1.0)
		_ruin_mat.set_shader_parameter("stone_gain", Vector3(0.80, 0.76, 0.68) if Look.is_pc() else Vector3(1.28, 1.36, 1.5))
		_ruin_mat.set_shader_parameter("near_cut", 3.4)
		(_ruin_mat.next_pass as ShaderMaterial).set_shader_parameter("near_cut", 3.4)
		_ruin_one = _ruin_mat.duplicate()
		_ruin_one.set_shader_parameter("blocks", 2.0)
	return _ruin_mat

# 遺跡ひとつ：正面(+Z)を戦闘場へ向けたアーチの壁。片側は段々に崩れる。arch=false は低い石壁だけ
static func ruin(root: Node3D, at: Vector3, yaw: float, rng: RandomNumberGenerator, arch := true, sc := 1.0) -> void:
	var r := Node3D.new()
	r.position = at + Vector3(0, h(at.x, at.z), 0)
	r.rotation.y = yaw
	r.scale = Vector3.ONE * sc
	root.add_child(r)
	# foot=1：地面に立つ石。坂の低い側で宙に浮かないよう、下へ伸ばして地面に届かせる。2：転がった石を、その場の地面に置く
	var box := func(size: Vector3, pos: Vector3, rot := Vector3.ZERO, foot := 0) -> void:
		if foot > 0:
			var low := 1e9
			for c: Vector2 in ([Vector2(-.5, -.5), Vector2(.5, -.5), Vector2(-.5, .5), Vector2(.5, .5)] if foot == 1 else [Vector2.ZERO]):
				var w: Vector3 = r.position + Basis(Vector3.UP, yaw) * (pos + Vector3(c.x * size.x, 0, c.y * size.z)) * sc
				low = minf(low, (h(w.x, w.z) - r.position.y) / sc)
			var bottom := pos.y - size.y * 0.5
			if foot == 2:
				pos.y = low + size.y * 0.32
			elif low - 0.15 < bottom:
				var top := pos.y + size.y * 0.5
				size.y = top - low + 0.15
				pos.y = top - size.y * 0.5
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.position = pos
		mi.rotation = rot
		var big := ruin_mat()
		mi.material_override = _ruin_one if minf(size.x, size.y) < 0.75 or size.x < 1.25 else big
		r.add_child(mi)
	var flip := -1.0 if rng.randf() < 0.5 else 1.0
	if arch:
		var span := rng.randf_range(1.5, 1.9)      # アーチの内側の半径
		var leg := rng.randf_range(2.2, 3.0)
		var pw := 1.5
		var dp := 1.3
		for sx in [-1.0, 1.0]:
			box.call(Vector3(pw, leg, dp), Vector3(sx * (span + pw * 0.5), leg * 0.5, 0), Vector3.ZERO, 1)
			box.call(Vector3(pw + 0.3, 0.4, dp + 0.3), Vector3(sx * (span + pw * 0.5), 0.2, 0), Vector3.ZERO, 1)
			box.call(Vector3(pw + 0.24, 0.32, dp + 0.24), Vector3(sx * (span + pw * 0.5), leg, 0))
		# くさび石を半円に並べる
		for k in 9:
			var a := PI * (k + 0.5) / 9.0
			box.call(Vector3(0.95, (span + 0.45) * PI / 9.0 * 1.02, dp), Vector3(cos(a) * (span + 0.47), leg + 0.16 + sin(a) * (span + 0.47), 0), Vector3(0, 0, a))
		# アーチの上の壁：片側ほど高く残る
		var top := leg + span + 1.05
		box.call(Vector3(span * 2.0 + pw * 1.2, 0.7, dp * 0.92), Vector3(flip * 0.3, top + 0.3, 0))
		box.call(Vector3(span + pw, 0.8, dp * 0.9), Vector3(flip * (span * 0.5 + 0.6), top + 1.0, 0))
		box.call(Vector3(1.3, 0.8, dp * 0.86), Vector3(flip * (span + 0.7), top + 1.75, 0))
		for sx in [-1.0, 1.0]:   # 肩の三角の隙間を埋める
			box.call(Vector3(pw * 0.95, span + 0.95, dp * 0.9), Vector3(sx * (span + pw * 0.52), leg + (span + 1.0) * 0.5, 0))
	# 続く低い石壁：外へ行くほど段々に低い
	var wx := (3.6 if arch else 0.0)
	var wh := rng.randf_range(2.0, 2.8)
	for k in 4:
		var hh := wh * (1.0 - k * 0.24)
		box.call(Vector3(1.5, hh, 1.05), Vector3(flip * (wx + k * 1.48), hh * 0.5, 0), Vector3.ZERO, 1)
	for k in 4:   # 落ちた石材
		var sz := Vector3(0.95, 0.6, 0.7) * rng.randf_range(0.7, 1.3)
		box.call(sz, Vector3(rng.randf_range(-3.5, 4.5) * flip, sz.y * 0.4, rng.randf_range(1.0, 2.6)), Vector3(rng.randf_range(-0.15, 0.15), rng.randf() * PI, rng.randf_range(-0.2, 0.2)), 2)
	# 蔦：手描きの葉の板を、壁の上端から垂らす
	if _leaf_mat:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var q := QuadMesh.new()
		q.size = Vector2(1.0, 1.0)
		mm.mesh = q
		mm.instance_count = 72   # 表と裏の両面
		# 蔦の乱数は別に持つ。共有の乱数は従来と同じ回数だけ進め、後に続く遺跡や岩の並びを変えない
		var iv := RandomNumberGenerator.new()
		iv.seed = rng.randi()
		for k in 103:
			rng.randi()
		for k in mm.instance_count:
			var g := k % 3
			var gx: float = flip * [wx + 0.2, (2.6 if arch else 1.6), -2.4 if arch else 3.0][g]
			var gy: float = [wh, 5.4 if arch else wh * 0.9, 4.2 if arch else wh * 0.6][g]
			var drop := iv.randf()
			mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ONE * lerpf(1.15, 0.6, drop)), Vector3(gx + iv.randf_range(-0.7, 0.7) * (1.0 - drop * 0.6), gy + 0.15 - drop * 1.7, (0.62 + iv.randf_range(0.0, 0.2)) * (1.0 if (k / 3) % 2 == 0 else -1.0))))
			mm.set_instance_custom_data(k, Color(iv.randf(), 0.5, 0.75, 0.95 if (k / 3) % 2 == 0 else 0.05))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _leaf_mat
		r.add_child(mmi)

static func _stones(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var rocks := ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]
	# 戦闘場を囲む、崩れたアーチと石壁の遺跡。隙間にだけ岩を置く（フィールドは field.gd が道に合わせて遺跡を置く）
	if not trail.is_valid():
		var ruins: int = {"wood": 3, "rocks": 4}.get(theme, 9)
		for i in ruins:
			var a := TAU * (i + 0.5) / float(ruins) + rng.randf_range(-0.1, 0.1)
			var d := rng.randf_range(26.0, 30.0)
			ruin(root, Vector3(cos(a) * d, -0.2, sin(a) * d), PI * 0.5 - a + rng.randf_range(-0.3, 0.3), rng, i % 3 != 1)
	for i in (7 if not trail.is_valid() else 14):
		var a := TAU * i / (7.0 if not trail.is_valid() else 14.0) + 0.1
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
	var trees := ["CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4", "CommonTree_5", "CommonTree_1", "CommonTree_3", "CommonTree_4", "Pine_1", "Pine_2", "Pine_3"]
	# 戦闘場の景色ごとの植え方（フィールドは meadow と同じ）
	var flat := not trail.is_valid()
	var wood := flat and theme == "wood"
	if flat and theme == "rocks":
		trees = ["Pine_1", "Pine_2", "Pine_3", "Pine_1", "CommonTree_2"]
	for i in (120 if wood else 70):
		var a := rng.randf() * TAU
		var d := rng.randf_range(23.5, 60.0) if wood else rng.randf_range(30.0, 80.0)
		_place(root, trees[rng.randi() % trees.size()], Vector3(cos(a) * d, -0.2, sin(a) * d), rng.randf() * TAU, rng.randf_range(1.1, 1.9))
	var bushes := ["Bush_Common", "Bush_Common_Flowers", "Fern_1", "Plant_1_Big"]
	for i in (110 if wood else 60):
		var a := rng.randf() * TAU
		var d := rng.randf_range(21.5 if wood else 22.0, 32.0 if wood else 40.0)
		_place(root, bushes[rng.randi() % bushes.size()], Vector3(cos(a) * d, -0.1, sin(a) * d), rng.randf() * TAU, rng.randf_range(0.9, 1.6))
	var flowers := ["Flower_3_Group", "Flower_4_Group", "Grass_Common_Tall", "Grass_Wispy_Tall", "Clover_1", "Mushroom_Common"]
	for i in (300 if flat and theme == "meadow" else 60 if flat and theme != "wood" else 140):
		var a := rng.randf() * TAU
		var k := rng.randi() % flowers.size()
		# 背の高い草はカメラの前をふさがないよう外側だけ
		var d := rng.randf_range(24.0, 36.0) if k == 2 or k == 3 else rng.randf_range(10.0 if flat and theme == "meadow" else 14.0, 34.0)
		_place(root, flowers[k], Vector3(cos(a) * d, 0, sin(a) * d), rng.randf() * TAU, rng.randf_range(0.8, 1.4))

# 塔の中の草原：遠くに円筒の内壁がうっすら見え、天井の開口部から光が落ちる
# 遠景の山並み：塔の内壁の手前に、霞む稜線を二重に置く
static func _mountains(root: Node3D) -> void:
	var fn := FastNoiseLite.new()
	fn.seed = 21
	fn.frequency = 0.9
	for layer in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rad := 120.0 + layer * 40.0
		var segs := 160
		var prev_top := Vector3.ZERO
		var prev_bot := Vector3.ZERO
		for i in segs + 1:
			var a := TAU * i / segs
			# 空のパノラマ（塔の内壁）を隠さない、低くなだらかな草の丘の連なり
			var h := 2.5 + layer * 3.0 + (fn.get_noise_2d(cos(a) * 3.0 + layer * 10.0, sin(a) * 3.0) + 0.5) * (5.0 + layer * 5.0)
			h += abs(fn.get_noise_2d(cos(a) * 9.0, sin(a) * 9.0 + layer)) * 2.0
			var top := Vector3(cos(a) * rad, h, sin(a) * rad)
			var bot := Vector3(cos(a) * (rad + 10.0), -2.0, sin(a) * (rad + 10.0))
			if i > 0:
				for v in [prev_bot, prev_top, top, prev_bot, top, bot]:
					st.set_normal(Vector3(-v.x, 0, -v.z).normalized()); st.set_uv(Vector2(0, v.y / 60.0)); st.add_vertex(v)
			prev_top = top; prev_bot = bot
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := Toon.mat(Color(0.42, 0.52, 0.36) if layer == 0 else Color(0.5, 0.55, 0.36), 0.0)
		m.set_shader_parameter("rim", 0.0)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)

# 画風C：外周の壁の向こうにそびえる、巨大な螺旋のバベルの塔
const SPIRE_AT := Vector3(66, 0, -330)
static func _monument_mat(haze_top: float, wash: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/monument.gdshader")
	m.set_shader_parameter("tex", load("res://assets/painted/wall_C.png"))
	m.set_shader_parameter("haze_top", haze_top)
	m.set_shader_parameter("far_wash", wash)
	if Look.is_pc():   # トーンマップで沈む分、明るい面を金へ押す
		m.set_shader_parameter("lit_tint", Color(1.0, 0.90, 0.76) * 1.08)
		m.set_shader_parameter("haze_col", Color(1.0, 0.82, 0.54))
	return m

static func _spire(root: Node3D) -> void:
	const STRANDS := 3
	const TURNS := 1.85        # 3本の回廊が互い違いに巻き上がる（1本だと傾きが浅く、ただの段に見える）
	const SEG := 96            # 1周の分割
	const HEIGHT := 270.0
	const BASE_R := 140.0
	var y_at := func(s: float) -> float: return HEIGHT * (1.0 - pow(1.0 - s, 1.3))       # 上ほど段が詰まる
	var r_at := func(s: float) -> float: return lerpf(BASE_R, 9.0, pow(s, 0.8))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(TURNS * SEG)
	for strand in STRANDS:
		var u := 0.0
		for i in n:
			var ring: Array = []
			var u0 := u
			for k in 2:
				var s := float(i + k) / n
				var s2: float = min(1.0, s + 1.0 / (TURNS * STRANDS))
				var a := TAU * TURNS * s + TAU * strand / STRANDS
				var d := Vector3(cos(a), 0, sin(a))
				var y0: float = y_at.call(s)
				var y1: float = max(y_at.call(s2), y0 + 6.0)
				var r0: float = r_at.call(s)
				var r1: float = r_at.call(s2)
				ring.append([d, y0, y1, r0, r1])
			var w: float = ring[0][3] * TAU / SEG
			u += w / (ring[0][2] - ring[0][1]) * 0.25      # 2階ぶんの絵は幅が高さの4倍
			# 壁（1階ぶんの絵）。上へ少し内に倒す
			var row := 0.25 * (strand % 2)
			var p := func(k: int, top: bool) -> Vector3:
				var q: Array = ring[k]
				return q[0] * (q[3] * (0.965 if top else 1.0)) + Vector3(0, q[2] - 0.0 if top else q[1], 0)
			var nm: Vector3 = ring[0][0]
			for v in [[0, false], [0, true], [1, true], [0, false], [1, true], [1, false]]:
				st.set_color(Color(1.0 if v[1] else 0.55, 1, 1))   # 回廊の上の壁は、足元ほど陰る
				st.set_normal((nm + Vector3(0, 0.05, 0)).normalized())
				st.set_uv(Vector2(u0 if v[0] == 0 else u, row + (0.004 if v[1] else 0.496)))
				st.add_vertex(p.call(v[0], v[1]))
			# 張り出した回廊の縁と、その上の道（明るいクリームの帯が螺旋を描く）
			var lip := 1.07
			var th := 5.0
			for v in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				var q: Array = ring[v[0]]
				st.set_color(Color.WHITE)
				st.set_normal(nm)
				st.set_uv(Vector2(u0 if v[0] == 0 else u, 0.0 if v[1] == 1 else 0.022))
				st.add_vertex(q[0] * (q[3] * lip) + Vector3(0, q[1] + (th if v[1] == 1 else -1.0), 0))
			for v in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				var q: Array = ring[v[0]]
				st.set_color(Color.WHITE)
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(u0 if v[0] == 0 else u, 0.012))
				st.add_vertex(q[0] * (q[3] * (lip if v[1] == 0 else 0.9)) + Vector3(0, q[1] + th, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _monument_mat(100.0, 0.2)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = SPIRE_AT
	mi.scale = Vector3(1.22, 1.3, 1.22)
	root.add_child(mi)
	# 塔の腹と裾にかかる雲。塔の大きさが伝わるように、手前へ重ねる
	const CELLS := [Vector4(0, 0, 1, 0.5), Vector4(0, 0.5, 0.5, 0.25), Vector4(0.5, 0.5, 0.5, 0.5), Vector4(0, 0.74, 0.5, 0.26)]
	# [塔の中心からの横, 高さ, 手前へ, 幅, 絵]
	for c in [[-150.0, 92.0, 150.0, 190.0, 0], [120.0, 128.0, 140.0, 170.0, 2], [40.0, 72.0, 160.0, 130.0, 1], [-70.0, 190.0, 110.0, 110.0, 3], [190.0, 70.0, 130.0, 200.0, 0]]:
		var cl: Vector4 = CELLS[c[4]]
		var q := QuadMesh.new()
		q.size = Vector2(c[3], c[3] * cl.w / cl.z * 0.5)
		var cm := ShaderMaterial.new()
		cm.shader = preload("res://shaders/cloud_card.gdshader")
		cm.set_shader_parameter("tex", preload("res://assets/painted/cloud_cards.png"))
		cm.set_shader_parameter("cell", cl)
		cm.set_shader_parameter("phase", c[0] * 0.07)
		cm.set_shader_parameter("gain", 1.25 if Look.is_pc() else 1.0)
		var qi := MeshInstance3D.new()
		qi.mesh = q
		qi.material_override = cm
		qi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(qi)
		var fw := -SPIRE_AT.normalized()
		qi.position = SPIRE_AT + fw * float(c[2]) + fw.cross(Vector3.UP) * -float(c[0]) + Vector3(0, c[1], 0)
		qi.rotation.y = atan2(fw.x, fw.z)

static func _tower(root: Node3D) -> void:
	# 外周：崩れかけたアーチの壁。空と塔が主役になるよう低く抑える
	const R := 190.0
	const H := 38.0
	const REP := 16.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 128:
		var a0 := TAU * i / 128.0
		var a1 := TAU * (i + 1) / 128.0
		for v in [[a0, 0], [a0, 1], [a1, 1], [a0, 0], [a1, 1], [a1, 0]]:
			var a: float = v[0]
			st.set_color(Color.WHITE)
			st.set_normal(-Vector3(cos(a), 0, sin(a)))
			st.set_uv(Vector2(a / TAU * REP, 0.25 if v[1] == 1 else 0.75))
			st.set_uv2(Vector2(a / TAU * 160.0, float(v[1])))
			st.add_vertex(Vector3(cos(a) * R, H if v[1] == 1 else -4.0, sin(a) * R))
	var wall := MeshInstance3D.new()
	wall.mesh = st.commit()
	var m := _monument_mat(26.0, 0.0)
	m.set_shader_parameter("ruin", 0.55)
	m.set_shader_parameter("haze_amount", 0.6)
	wall.material_override = m
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(wall)
	_spire(root)
	# 光の柱（上層へのエレベーター）：塔の頂から天へ昇る
	var pillar := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 9.0; pc.bottom_radius = 9.0; pc.height = 1000.0; pc.cap_top = false; pc.cap_bottom = false
	pillar.mesh = pc
	# 加算で描くと白い雲の上で消えるので、ふつうに重ねる
	var core := StandardMaterial3D.new()
	core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core.albedo_color = Color(0.78, 0.9, 1.0, 0.82)
	core.disable_fog = true
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	pillar.material_override = core
	pillar.position = SPIRE_AT + Vector3(0, 740, 0)
	root.add_child(pillar)

# 空中を漂う光の粒（塔の上から落ちる光の名残）。CPUParticlesなのでブラウザ版でも動く
static func _motes(root: Node3D) -> void:
	var p := CPUParticles3D.new()
	p.amount = 160
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(30, 3, 30)
	p.position = Vector3(0, 2.5, 0)
	p.direction = Vector3(0.3, 1, 0.1)
	p.spread = 40.0
	p.gravity = Vector3(0, 0.02, 0)
	p.initial_velocity_min = 0.08
	p.initial_velocity_max = 0.3
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.95, 0.7, 0))
	g.add_point(0.2, Color(1, 0.95, 0.7, 0.9))
	g.add_point(0.8, Color(0.85, 1.0, 0.9, 0.7))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var m := StandardMaterial3D.new()
	# 丸い粒にし、カメラ直前の粒は消す（白い四角に見えていた）
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5)
	var gg := Gradient.new()
	gg.set_color(0, Color(1, 1, 1, 1)); gg.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = gg
	gt.width = 32; gt.height = 32
	m.albedo_texture = gt
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 1.5
	m.distance_fade_max_distance = 4.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.6, 1.5, 1.1)
	q.material = m
	p.mesh = q
	root.add_child(p)
