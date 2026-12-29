# ポッツと敵のモデル。基本形状で組み、手続きアニメで動かす。前方は -Z。
class_name Creature
extends Node3D

var kind := "slime"
var anim := "idle"
var anim_t := 0.0
var t := 0.0
var moving := 0.0
var flash := 0.0
var _mats: Array = []
var body: Node3D
var head: Node3D
var legs: Array = []
var wings: Array = []
var arm: Node3D        # ボスの掴み腕
var eye_mat: ShaderMaterial
var size := 1.0

# 無料(CC0)の動き付きモデル。コードの体は消し、body ピボットの下に置く（手続きの上下動・傾きはそのまま効く）
# scale=全体の大きさ、yaw=前方(-Z)に向ける回転、clips=ゲームの動作名→モデルの動き名
const MODELS := {
	# 設定画から直接作ったモデル（art_src/models/beast56）。toon=専用シェーダーとアトラスで描く
	"wolf": {"path": "res://assets/enemies/wolf56.glb", "scale": 1.0, "yaw": 180.0, "y": 0.0, "toon": "res://assets/enemies/wolf56_atlas.png",
		"clips": {"idle": "idle", "walk": "walk", "windup": "windup", "attack": "attack", "hurt": "hurt"}},
	"bat": {"path": "res://assets/enemies/bat56.glb", "scale": 1.0, "yaw": 180.0, "y": -0.81, "toon": "res://assets/enemies/bat56_atlas.png", "gain": 0.68,
		"clips": {"idle": "idle", "walk": "walk", "windup": "windup", "attack": "attack", "hurt": "hurt"}},
	"golem": {"path": "res://assets/enemies/golem56.glb", "scale": 1.0, "yaw": 180.0, "y": 0.0, "toon": "res://assets/enemies/golem56_atlas.png", "gain": 0.47,   # 石が日なたで白く飛ばないように
		"clips": {"idle": "idle", "walk": "walk", "windup": "windup", "attack": "attack", "hurt": "hurt", "down": "down"}},
	"beast": {"path": "res://assets/enemies/granbauros56.glb", "scale": 1.0, "yaw": 180.0, "y": 0.0, "toon": "res://assets/enemies/granbauros56_atlas.png", "gain": 0.7,
		"clips": {"idle": "idle", "walk": "walk", "windup": "windup", "attack": "attack", "hurt": "hurt", "roar": "roar", "swipe_windup": "swipe_windup", "swipe": "swipe",
			"grab": "grab", "hold": "hold", "down": "down", "die": "die"}},
}
static var model_scale_override := {}

# 次の戦いに出る敵を、戦っている間に裏で読み込んでおく（戦いが切り替わる瞬間のひっかかりを減らす）
static func read_ahead(kinds: Array) -> void:
	if OS.has_feature("web"):
		return
	for k in kinds:
		if MODELS.has(k):
			for path: String in [MODELS[k].path, MODELS[k].toon]:
				if not ResourceLoader.has_cached(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
					ResourceLoader.load_threaded_request(path)
var model: Node3D
var ap: AnimationPlayer
var _clip := ""

func setup(k: String) -> Creature:
	kind = k
	body = Toon.pivot(self, Vector3.ZERO, "body")
	match k:
		"pots": _pots()
		"slime": _slime()
		"wolf": _wolf()
		"bat": _bat()
		"beast": _beast()
		"golem": _golem()
		"wisp": _wisp()
	if MODELS.has(k) and ResourceLoader.exists(MODELS[k].path):
		_use_model(k)
	return self

func _use_model(k: String) -> void:
	var d: Dictionary = MODELS[k]
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		mi.queue_free()
	model = (load(d.path) as PackedScene).instantiate() as Node3D
	var sc: float = model_scale_override.get(k, d.scale)
	var holder := Node3D.new()
	holder.rotation_degrees.y = d.yaw
	holder.scale = Vector3.ONE * sc
	holder.position.y = d.y
	body.add_child(holder)
	holder.add_child(model)
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	if aps.size() > 0:
		ap = aps[0]
	for sk in model.find_children("*", "Skeleton3D", true, false):   # 掴み腕の爪の位置（ナインをつかむ場面で使う）
		if (sk as Skeleton3D).find_bone("Claw") >= 0:
			claw_at = BoneAttachment3D.new()
			sk.add_child(claw_at)
			claw_at.bone_name = "Claw"
	var ov := ShaderMaterial.new()
	ov.shader = preload("res://shaders/flash_overlay.gdshader")
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = ov
		if d.has("toon"):
			(mi as MeshInstance3D).material_override = _toon_mat(d.toon, 2.2)
			_toons[d.toon].set_shader_parameter("cloth_gain", d.get("gain", 0.8))
			_toons[d.toon].set_shader_parameter("hair_gain", d.get("gain", 0.8))
			(mi as MeshInstance3D).extra_cull_margin = 0.6
			continue
		# 単色モデルの塗り替え（草原ウルフは白だと浮くので枯れ草色に）
		if d.has("recolor"):
			var mesh0: Mesh = (mi as MeshInstance3D).mesh
			for i in mesh0.get_surface_count():
				var bm0 := mesh0.surface_get_material(i) as BaseMaterial3D
				if bm0:
					var nm0 := bm0.duplicate() as BaseMaterial3D
					nm0.albedo_color = d.recolor
					nm0.roughness = 1.0
					nm0.metallic_specular = 0.1
					(mi as MeshInstance3D).set_surface_override_material(i, nm0)
		# テクスチャの無い白い面は、苔むした石の色で塗る
		if d.has("plain"):
			var mesh: Mesh = (mi as MeshInstance3D).mesh
			for i in mesh.get_surface_count():
				var bm := mesh.surface_get_material(i) as BaseMaterial3D
				if bm and bm.albedo_texture == null:
					var nm := bm.duplicate() as BaseMaterial3D
					nm.albedo_color = d.plain
					(mi as MeshInstance3D).set_surface_override_material(i, nm)
	_mats.append(ov)
	if false and not d.has("toon"):
		_model_rim(model)

static var _toons := {}
# 大きな敵が操作キャラを隠している間、キャラの周りだけ丸く透かす（battle.gd から毎フレーム）
var _hole := 0.0
func see_through(at: Vector3, on: bool, delta: float) -> void:
	_hole = lerpf(_hole, 1.0 if on else 0.0, 1.0 - exp(-delta * 10.0))
	var path: String = MODELS.get(kind, {}).get("toon", "")
	if path != "" and _toons.has(path):
		for m in [_toons[path], _toons[path].next_pass] + _mats:
			m.set_shader_parameter("hole_on", _hole)
			m.set_shader_parameter("hole_pos", at)

# 顔のアップで網目に抜けないよう、カットの間だけ near_cut を切る。材質は共有なので必ず戻すこと
static func near_fade(who: String, on: bool) -> void:
	var m: ShaderMaterial = _toons.get(MODELS.get(who, {}).get("toon", ""))
	if m == null: return
	for q in [m, m.next_pass]: (q as ShaderMaterial).set_shader_parameter("near_cut", 2.2 if on else 0.0)

static func _toon_mat(path: String, near_cut := 0.0) -> ShaderMaterial:   # near_cut：大きな敵だけ、カメラが中に入ったとき透かす
	if not _toons.has(path):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/char_toon.gdshader")
		m.set_shader_parameter("atlas", load(path))
		m.set_shader_parameter("hair_gloss", 0.0)   # 毛には照りの帯を出さない
		m.set_shader_parameter("hair_deep", 1.7)
		m.set_shader_parameter("hair_edge", -1.0)
		m.set_shader_parameter("hair_rim", Vector3(0.40, 0.40, 0.34))
		m.next_pass = ShaderMaterial.new()
		(m.next_pass as ShaderMaterial).shader = preload("res://shaders/char_ink.gdshader")
		m.set_shader_parameter("near_cut", near_cut)
		(m.next_pass as ShaderMaterial).set_shader_parameter("near_cut", near_cut)
		(m.next_pass as ShaderMaterial).set_shader_parameter("hair_tint", 0.30)   # 毛の線は毛の色を濃くした色
		_toons[path] = m
	return _toons[path]

const _RIM := preload("res://shaders/rim_pass.gdshader")

static func _sun_dir() -> Vector3:
	# Look.setup_env の太陽の回転(-38, 35, 0)と合わせる。ライトは -Z を照らすので、太陽へ向かう向きは +Z
	return Basis.from_euler(Vector3(deg_to_rad(-38.0), deg_to_rad(35.0), 0.0)) * Vector3(0, 0, 1)

# 敵モデルの縁に暖色の2値リムを重ね、背景から浮かせる（PC版）
func _model_rim(root_n: Node) -> void:
	for mi in root_n.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		for i in m3.mesh.get_surface_count():
			var bm := m3.get_surface_override_material(i) as BaseMaterial3D
			if bm == null:
				var src := m3.mesh.surface_get_material(i) as BaseMaterial3D
				if src == null:
					continue
				bm = src.duplicate() as BaseMaterial3D
				m3.set_surface_override_material(i, bm)
			bm.rim_enabled = false
			bm.roughness = 0.85
			var rp := ShaderMaterial.new()
			rp.shader = _RIM
			rp.set_shader_parameter("sun_dir", _sun_dir())
			bm.next_pass = rp

func _model_anim() -> void:
	if ap == null:
		return
	var clips: Dictionary = MODELS[kind].clips
	var key := anim
	if not clips.has(key):
		key = "walk" if moving > 0.3 else "idle"
	if anim == "tired" and clips.has("down"):   # 倒れる動きの途中で止めて、脚をついた姿勢にする
		if _clip != "tired":
			_clip = "tired"; ap.play(clips.down, 0.35, 1.0)
		elif ap.current_animation_position > ap.current_animation_length * 0.3:
			ap.speed_scale = 0.0
		return
	ap.speed_scale = 1.0
	var c: String = clips.get(key, clips.idle)
	var spd := 1.0
	if key == "windup": spd = 0.5
	if not ap.has_animation(c):
		return
	if c != _clip or (key in ["windup", "attack", "hurt", "swipe_windup", "swipe", "roar", "down"] and anim_t < 0.02):
		_clip = c
		var loop := key in ["idle", "walk", "hold"]
		ap.get_animation(c).loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
		ap.play(c, 0.12, max(spd, 0.001))

func _golem() -> void:
	size = 1.4
	var rock := _m(Color(0.56, 0.6, 0.52), 0.03)
	var moss := _m(Color(0.35, 0.6, 0.3), 0.03)
	var dark := _m(Color(0.36, 0.38, 0.34), 0.03)
	Toon.part(body, Toon.box(Vector3(1.5, 1.2, 1.0)), rock, Vector3(0, 1.9, 0), Vector3(6, 0, 0))
	Toon.part(body, Toon.box(Vector3(1.6, 0.35, 1.1)), moss, Vector3(0, 2.55, 0.05), Vector3(4, 0, 0))
	Toon.part(body, Toon.box(Vector3(1.0, 0.7, 0.8)), dark, Vector3(0, 1.1, 0))
	head = Toon.pivot(body, Vector3(0, 2.7, -0.25))
	Toon.part(head, Toon.box(Vector3(0.6, 0.5, 0.55)), rock, Vector3(0, 0.15, 0))
	_eyes(head, Vector3(0, 0.18, -0.28), 0.14, 0.06, Color(1.0, 0.85, 0.3))
	for s in [-1, 1]:
		var a := Toon.pivot(body, Vector3(0.95 * s, 2.3, 0))
		Toon.part(a, Toon.box(Vector3(0.5, 1.3, 0.55)), rock, Vector3(0, -0.6, 0))
		Toon.part(a, Toon.box(Vector3(0.7, 0.6, 0.7)), dark, Vector3(0, -1.4, -0.05))
		wings.append(a)
		var l := Toon.pivot(body, Vector3(0.4 * s, 0.85, 0))
		Toon.part(l, Toon.box(Vector3(0.5, 0.85, 0.55)), dark, Vector3(0, -0.42, 0))
		legs.append(l)

func _m(c: Color, ol := 0.02, glow := 0.0) -> ShaderMaterial:
	var m := Toon.mat(c, ol, glow)
	_mats.append(m)
	return m

func _eyes(parent: Node3D, pos: Vector3, gap: float, r: float, c: Color) -> void:
	eye_mat = _m(c, 0.0, 1.2)
	for s in [-1, 1]:
		Toon.part(parent, Toon.sphere(r, 6, 10), eye_mat, pos + Vector3(gap * s, 0, 0), Vector3.ZERO, Vector3(1, 1.2, 0.6))

# ポッツ：設定画の三面図から。塗り分けは shaders/pots.gdshader が位置から計算する
const _POTS := preload("res://shaders/pots.gdshader")
var mood := 0                 # 0:ふつう 1:笑う 2:怒る
var speaking := 0.0
var look_to = null            # 見る相手（Node3D か Vector3）
var _rings: Array = []
var _pblink := 2.0

func _pots_mat(p: int, ol := 0.006) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _POTS
	m.set_shader_parameter("part", p)
	if ol > 0.0:
		var o := ShaderMaterial.new()
		o.shader = preload("res://shaders/outline.gdshader")
		o.set_shader_parameter("width", ol)
		o.set_shader_parameter("color", Color(0.05, 0.05, 0.12))
		m.next_pass = o
	return m

# 耳：前へ少しくぼんだ三角の板。UV は表の面だけ 0..1（裏と縁は負）
static var _ear_mesh: ArrayMesh
static func _ear() -> ArrayMesh:
	if _ear_mesh:
		return _ear_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	var pt := func(side: int, i: int, j: int) -> Array:
		var v := float(j) / n
		var u := float(i) / n * 2.0 - 1.0
		var hw := 0.075 * pow(1.0 - v, 0.72) * (1.0 + 0.25 * sin(v * PI)) + 0.004 * (1.0 - v)
		var th := (0.026 * (1.0 - v) + 0.005) * sqrt(maxf(0.0, 1.0 - u * u))
		var z := 0.022 * u * u * (1.0 - v) + 0.03 * v * v
		return [Vector3(u * hw, v * 0.175, z + (-th * 0.35 if side == 0 else th)), Vector2(float(i) / n, v) if side == 0 else Vector2(0.5, -1.0)]
	for side in 2:
		for j in n:
			for i in n:
				var q := [pt.call(side, i, j), pt.call(side, i + 1, j), pt.call(side, i + 1, j + 1), pt.call(side, i, j + 1)]
				for k: int in ([0, 1, 2, 0, 2, 3] if side == 0 else [0, 2, 1, 0, 3, 2]):
					st.set_uv(q[k][1])
					st.set_smooth_group(0)
					st.add_vertex(q[k][0])
	st.generate_normals()
	_ear_mesh = st.commit()
	return _ear_mesh

func _pots() -> void:
	size = 0.5
	body.position.y = 1.35
	eye_mat = _pots_mat(0)
	Toon.part(body, Toon.sphere(0.21, 32, 48), eye_mat)
	var gold := _pots_mat(3, 0.004)
	var shell := _pots_mat(2, 0.005)
	var ear := _pots_mat(1, 0.005)
	for s in [-1, 1]:
		Toon.part(body, _ear(), ear, Vector3(0.118 * s, 0.145, 0.03), Vector3(14, 0, -30 * s))
		var disc := TorusMesh.new()
		disc.inner_radius = 0.026; disc.outer_radius = 0.066; disc.rings = 32; disc.ring_segments = 14
		Toon.part(body, disc, gold, Vector3(0.200 * s, -0.002, 0.0), Vector3(0, 0, 90), Vector3(1, 1.15, 1))
		Toon.part(body, Toon.cyl(0.036, 0.036, 0.03, 24), Toon.mat(Color(0.10, 0.42, 0.47), 0.0), Vector3(0.200 * s, -0.002, 0), Vector3(0, 0, 90))
		var w := Toon.pivot(body, Vector3(0.262 * s, 0.03, 0.02))
		Toon.part(w, Toon.sphere(0.12, 14, 20), shell, Vector3(0.036 * s, -0.09, 0), Vector3(0, 0, 21 * s), Vector3(0.24, 1.0, 0.13))
		Toon.part(w, Toon.sphere(0.024, 10, 16), gold, Vector3(0.006 * s, -0.012, 0), Vector3(0, 0, 21 * s), Vector3(0.7, 1.15, 0.85))
		wings.append(w)
	for i in 2:   # 浮いている下の光の輪
		var t := TorusMesh.new()
		var ro: float = [0.17, 0.125][i]
		t.outer_radius = ro; t.inner_radius = ro - 0.009; t.rings = 48; t.ring_segments = 6
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.albedo_color = Color(0.10, 0.80, 0.86)
		var mi := Toon.part(body, t, gm, Vector3(0, -0.275 - 0.035 * i, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rings.append(mi)

func _pots_tick(delta: float) -> void:
	body.position.y = 1.35 + sin(t * 2.4) * 0.05
	body.rotation_degrees.z = sin(t * 1.7) * 4
	_pblink -= delta
	if _pblink < -0.16:
		_pblink = randf_range(1.8, 4.6)
	eye_mat.set_shader_parameter("blink", sin(clampf(-_pblink / 0.16, 0.0, 1.0) * PI))
	eye_mat.set_shader_parameter("mood", mood)
	eye_mat.set_shader_parameter("talk", speaking)
	var g := Vector2.ZERO
	if look_to != null and (not look_to is Object or is_instance_valid(look_to)):
		var at: Vector3 = look_to if look_to is Vector3 else (look_to.head_at() if look_to.has_method("head_at") else (look_to as Node3D).global_position + Vector3(0, 1.0, 0))
		var d := (global_basis.inverse() * (at - body.global_position)).normalized()
		g = Vector2(d.x, d.y).limit_length(1.0) * 0.15
	_pgaze = _pgaze.lerp(g, 1.0 - exp(-delta * 7.0))
	eye_mat.set_shader_parameter("gaze", _pgaze)
	for i in wings.size():
		wings[i].rotation_degrees.z = (4.0 + sin(t * 3.0) * 7.0 + sin(t * 14.0) * 5.0 * speaking) * (1 if i == 1 else -1)
	for i in _rings.size():
		(_rings[i] as Node3D).position.y = -0.275 - 0.035 * i + sin(t * 3.4 - i * 0.9) * 0.010
		(_rings[i] as Node3D).scale = Vector3.ONE * (1.0 + 0.06 * sin(t * 3.4 - i * 1.2)) * Vector3(1, 0.5, 1)
var _pgaze := Vector2.ZERO

func _slime() -> void:
	size = 0.6
	var c := Color(0.45, 0.85, 0.55)
	var m := _m(c, 0.02)
	m.set_shader_parameter("rim", 0.7)
	Toon.part(body, Toon.sphere(0.5, 12, 20), m, Vector3(0, 0.42, 0), Vector3.ZERO, Vector3(1, 0.85, 1))
	Toon.part(body, Toon.sphere(0.12, 6, 10), _m(Color(0.8, 1, 0.85), 0.0, 0.4), Vector3(-0.18, 0.7, -0.25))
	_eyes(body, Vector3(0, 0.5, -0.43), 0.14, 0.06, Color(0.1, 0.15, 0.1))
	head = body

func _wolf() -> void:
	size = 0.8
	var fur := _m(Color(0.52, 0.55, 0.68))
	var belly := _m(Color(0.85, 0.85, 0.9))
	Toon.part(body, Toon.capsule(0.26, 1.1), fur, Vector3(0, 0.62, 0), Vector3(90, 0, 0))
	Toon.part(body, Toon.capsule(0.2, 0.8), belly, Vector3(0, 0.55, -0.05), Vector3(90, 0, 0), Vector3(0.9, 1, 0.9))
	head = Toon.pivot(body, Vector3(0, 0.85, -0.6))
	Toon.part(head, Toon.sphere(0.24, 10, 14), fur, Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 0.85, 1))
	Toon.part(head, Toon.cyl(0.07, 0.12, 0.28, 8), belly, Vector3(0, -0.06, -0.24), Vector3(90, 0, 0))
	Toon.part(head, Toon.sphere(0.04), _m(Color(0.1, 0.1, 0.12), 0.0), Vector3(0, -0.02, -0.38))
	for s in [-1, 1]:
		Toon.part(head, Toon.cyl(0.0, 0.08, 0.2, 4), fur, Vector3(0.13 * s, 0.22, 0.04), Vector3(-10, 0, -15 * s))
	_eyes(head, Vector3(0, 0.06, -0.19), 0.1, 0.04, Color(1.0, 0.85, 0.2))
	for p in [Vector3(-0.17, 0.45, -0.38), Vector3(0.17, 0.45, -0.38), Vector3(-0.17, 0.45, 0.38), Vector3(0.17, 0.45, 0.38)]:
		var l := Toon.pivot(body, p)
		Toon.part(l, Toon.capsule(0.07, 0.48), fur, Vector3(0, -0.2, 0))
		legs.append(l)
	var tail := Toon.part(body, Toon.cyl(0.02, 0.11, 0.55, 8), fur, Vector3(0, 0.78, 0.72), Vector3(-60, 0, 0))
	tail.name = "tail"

func _bat() -> void:
	size = 0.6
	body.position.y = 1.3
	var fur := _m(Color(0.5, 0.32, 0.65))
	var wing := _m(Color(0.32, 0.2, 0.45), 0.012)
	Toon.part(body, Toon.sphere(0.28, 10, 14), fur, Vector3.ZERO)
	for s in [-1, 1]:
		Toon.part(body, Toon.cyl(0.0, 0.08, 0.2, 4), fur, Vector3(0.14 * s, 0.28, 0), Vector3(0, 0, -15 * s))
		var w := Toon.pivot(body, Vector3(0.22 * s, 0.05, 0))
		Toon.part(w, Toon.box(Vector3(0.6, 0.03, 0.36)), wing, Vector3(0.3 * s, 0, 0.05))
		Toon.part(w, Toon.box(Vector3(0.35, 0.03, 0.28)), wing, Vector3(0.62 * s, -0.04, 0.12), Vector3(0, 0, -15 * s))
		wings.append(w)
	_eyes(body, Vector3(0, 0.05, -0.25), 0.09, 0.05, Color(1.0, 0.3, 0.3))
	Toon.part(body, Toon.cyl(0.0, 0.025, 0.06, 4), _m(Color(1, 1, 1), 0.0), Vector3(0.05, -0.1, -0.24), Vector3(180, 0, 0))
	head = body

# 第2層の光の玉（ウィスプ）：体のない光の現象。芯・輝き・まわりを回る小さな火の粉
const _ORB := preload("res://shaders/glow_orb.gdshader")
var orbs: Array = []

func _orb(parent: Node3D, r: float, c: Color, sd: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = _ORB
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("seed", sd)
	var mi := Toon.part(parent, q, m, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * r)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 2
	return mi

func _wisp() -> void:
	size = 0.5
	body.position.y = 1.5
	var c := Color(0.55, 0.85, 1.0)
	_orb(body, 1.9, c, randf() * 10.0)
	# 芯：輪郭なしの光る球（ヒット時の白フラッシュ用に _mats へ）
	var core := Toon.part(body, Toon.sphere(0.16, 8, 12), _m(Color(0.85, 0.97, 1.0), 0.0, 2.5), Vector3.ZERO)
	core.layers = 2
	for i in 3:
		var sp := Toon.pivot(body, Vector3.ZERO)
		sp.rotation_degrees = Vector3(randf_range(-50, 50), randf() * 360.0, 0)
		var o := _orb(sp, 0.42, Color(0.75, 0.6, 1.0), float(i) * 3.1)
		o.position = Vector3(0.55, 0, 0)
		orbs.append(sp)
	_eyes(body, Vector3(0, 0.03, -0.14), 0.07, 0.03, Color(0.15, 0.2, 0.5))
	head = body

func _beast() -> void:
	size = 2.6
	var fur := _m(Color(0.5, 0.4, 0.33), 0.04)
	var dark := _m(Color(0.3, 0.22, 0.2), 0.04)
	var horn := _m(Color(0.92, 0.88, 0.75), 0.03)
	Toon.part(body, Toon.sphere(1.5, 14, 20), fur, Vector3(0, 2.4, 0.3), Vector3.ZERO, Vector3(1.15, 0.95, 1.3))
	Toon.part(body, Toon.sphere(1.1, 12, 18), dark, Vector3(0, 3.2, 0.9), Vector3.ZERO, Vector3(1.3, 0.6, 1.0))   # たてがみ
	head = Toon.pivot(body, Vector3(0, 2.9, -1.5))
	Toon.part(head, Toon.sphere(0.85, 12, 18), fur, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.85, 1.05))
	Toon.part(head, Toon.box(Vector3(0.9, 0.35, 0.5)), dark, Vector3(0, -0.4, -0.6))
	for s in [-1, 1]:
		Toon.part(head, Toon.cyl(0.0, 0.18, 0.9, 8), horn, Vector3(0.6 * s, 0.55, 0.1), Vector3(-30, 0, -40 * s))
		Toon.part(head, Toon.cyl(0.0, 0.06, 0.25, 4), horn, Vector3(0.22 * s, -0.62, -0.82), Vector3(180, 0, 0))
	_eyes(head, Vector3(0, 0.15, -0.78), 0.34, 0.12, Color(1.0, 0.55, 0.1))
	for p in [Vector3(-1.1, 1.6, -0.6), Vector3(1.1, 1.6, -0.6), Vector3(-1.1, 1.6, 1.2), Vector3(1.1, 1.6, 1.2)]:
		var l := Toon.pivot(body, p)
		Toon.part(l, Toon.capsule(0.42, 1.8), fur, Vector3(0, -0.75, 0))
		Toon.part(l, Toon.box(Vector3(0.7, 0.3, 0.8)), dark, Vector3(0, -1.5, -0.1))
		legs.append(l)
	# 掴み腕（右前脚の上から伸びる太い腕）
	arm = Toon.pivot(body, Vector3(1.3, 2.6, -0.9))
	Toon.part(arm, Toon.capsule(0.35, 1.6), fur, Vector3(0, -0.7, 0))
	var claw := Toon.pivot(arm, Vector3(0, -1.5, 0), "claw")
	for i in 3:
		Toon.part(claw, Toon.cyl(0.0, 0.1, 0.4, 4), horn, Vector3(-0.15 + i * 0.15, -0.15, -0.15), Vector3(150, 0, 0))
	Toon.part(body, Toon.cyl(0.1, 0.35, 1.6, 8), fur, Vector3(0, 2.4, 2.2), Vector3(-60, 0, 0))

var flinch := 0.0
func play(a: String) -> void:
	anim = a
	anim_t = 0.0

var pop := 0.0   # 被弾の揺れ（見た目だけ。AIのタイマーには触らない）
var _flash_t := -1.0
func hit_flash(c := Color(1, 1, 1)) -> void:
	pop = 0.16
	# 4人で殴り続けても真っ白のままにならないよう、光るのは0.3秒に1回まで
	if t - _flash_t < (0.7 if kind == "beast" else 0.3):   # 4人で殴ると白く光りっぱなしになるので間を空ける
		return
	_flash_t = t
	flash = 1.0
	for m in _mats:
		m.set_shader_parameter("flash_color", c)

func _process(delta: float) -> void:
	t += delta
	anim_t += delta
	if flash > 0.0:
		flash = max(0.0, flash - delta * 6.0)
		for m in _mats:
			m.set_shader_parameter("flash", flash * (0.12 + 0.26 * flash) * (0.22 if kind == "beast" else 0.4 if kind == "golem" else 0.8))
	var k := 1.0 - exp(-delta * 14.0)
	if model:
		_model_anim()
		# 被弾ののけぞり：モデルに「被弾」の動きがない敵も、後ろへ反って縮み、すぐ戻る（ヒットストップなしで当たりを見せる）
		flinch = 0.0
		if anim == "hurt" and anim_t < 0.32:
			flinch = sin(anim_t / 0.32 * PI) * (1.0 - anim_t / 0.32 * 0.4)
		if pop > 0.0:
			pop = max(0.0, pop - delta)
			flinch = max(flinch, 0.45 * sin(pop / 0.16 * PI))
			body.rotation.z = sin(t * 90.0) * 0.06 * pop / 0.16 if pop > 0.0 else 0.0
		if kind != "wolf":
			body.rotation.x = lerp(body.rotation.x, -0.38 * flinch, 1.0 - exp(-delta * 30.0))
		var sq := 1.0 - 0.12 * flinch
		body.scale = Vector3(1.0 / sqrt(sq), sq, 1.0 / sqrt(sq))
	match kind:
		"pots":
			_pots_tick(delta)
		"slime":
			var sq := sin(t * (10.0 if moving > 0.1 else 4.0))
			var sy := 1.0 + sq * 0.08
			if anim == "windup":
				sy = 0.7
			elif anim == "attack":
				sy = 1.25
			body.scale = body.scale.lerp(Vector3(1.0 / sqrt(sy), sy, 1.0 / sqrt(sy)), k)
			body.position.y = max(0.0, sq) * 0.15 * moving
		"wolf":
			var s := sin(t * 14.0) * moving
			for i in legs.size():
				legs[i].rotation_degrees.x = s * 40 * (1 if i % 3 == 0 else -1)
			var pitch := 0.0
			if model == null:   # モデル側に予備動作と噛みつきの動きがある
				if anim == "windup": pitch = -12.0
				elif anim == "attack": pitch = 8.0
			pitch -= 12.0 * flinch
			body.rotation_degrees.x = lerp(body.rotation_degrees.x, pitch, k)
			body.position.y = abs(cos(t * 14.0)) * 0.06 * moving if model == null else 0.0
			var tl := body.get_node_or_null("tail")
			if tl: tl.rotation_degrees.z = sin(t * 8.0) * 15
		"bat":
			var f := 16.0 if anim != "windup" else 26.0
			for i in wings.size():
				wings[i].rotation_degrees.z = sin(t * f) * 40 * (1 if i == 0 else -1)
			var y := 1.4 + sin(t * 3.0) * 0.1
			if anim == "attack": y = 1.05
			body.position.y = lerp(body.position.y, y, k)
		"wisp":
			var y := 1.5 + sin(t * 2.2) * 0.18
			if anim == "windup": y = 1.9
			elif anim == "attack": y = 1.2
			body.position.y = lerp(body.position.y, y, k * 0.5)
			var spin := 6.0 if anim == "windup" else 2.2
			for i in orbs.size():
				(orbs[i] as Node3D).rotate_y(delta * spin * (1.0 + i * 0.3))
			var pulse := 1.0 + (0.35 * sin(anim_t * 30.0) if anim == "windup" else 0.06 * sin(t * 4.0))
			body.scale = Vector3.ONE * pulse
		"golem":
			var s := sin(t * 4.0) * moving
			for i in legs.size():
				legs[i].rotation_degrees.x = s * 20 * (1 if i == 0 else -1)
			var ar := Vector3(s * 10, 0, 0)
			if anim == "windup": ar = Vector3(-150, 0, 0)
			elif anim == "attack": ar = Vector3(40, 0, 0)
			for w in wings:
				w.rotation_degrees = w.rotation_degrees.lerp(ar, k)
			body.rotation_degrees.z = s * 3.0 if model == null else 0.0
		"beast":
			var s := sin(t * 5.0) * moving
			for i in legs.size():
				legs[i].rotation_degrees.x = s * 22 * (1 if i % 3 == 0 else -1)
			var hp := sin(t * 1.4) * 3.0
			if anim == "windup": hp = -18.0
			elif anim == "attack": hp = 14.0
			elif anim == "roar": hp = -28.0 + sin(t * 30.0) * 3.0
			head.rotation_degrees.x = lerp(head.rotation_degrees.x, hp, k)
			body.position.y = sin(t * 1.4) * 0.05 if model == null else 0.0
			if arm:
				var ar := Vector3(10, 0, 8)
				if anim == "swipe_windup": ar = Vector3(-120, 0, -20)
				elif anim == "swipe": ar = Vector3(70, 0, -10)
				elif anim == "grab": ar = Vector3(60, 0, 0)
				elif anim == "hold": ar = Vector3(120, 0, 10)
				arm.rotation_degrees = arm.rotation_degrees.lerp(ar, k * 0.8)
	if anim == "hurt" and anim_t > 0.25:
		anim = "idle"
	if anim == "hurt":
		body.rotation_degrees.y = sin(anim_t * 60.0) * 4.0 * (1.0 - anim_t * 4.0)
	if anim == "die" and model and not "die" in MODELS[kind].clips:   # 倒れる動きのないモデルは、横倒しにする
		body.rotation_degrees.z = 86.0 * (1.0 - exp(-anim_t * 6.0))
	elif anim == "die" and model == null:
		scale = scale.lerp(Vector3(1.3, 0.05, 1.3), 1.0 - exp(-delta * 5.0))

var claw_at: BoneAttachment3D
func claw_point() -> Vector3:
	if claw_at:
		return claw_at.global_position
	if arm:
		return arm.get_node("claw").global_position
	return global_position
