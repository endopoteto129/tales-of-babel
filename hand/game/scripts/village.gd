# 1章の試作：レンの村の朝。歩いて村人と話し、空が裂けて最初の戦闘へ
extends Node3D

signal to_battle

const NPCS := [
	{"id": "mina", "name": "ミナ", "pos": Vector3(4.5, 0, -3.0), "col": [Color(0.82, 0.34, 0.40), Color(0.95, 0.88, 0.72)], "scale": 0.72, "kind": "kid",
	 "lines": [["ミナ", "レン兄ちゃん！ 見て見て、わたしのトリガー！", "smile", "cheer"], ["ミナ", "ちっちゃいスコップ！ これで畑のお手伝いするの", "smile", "show"], ["レン", "すごいな、ミナ。おばあちゃん、きっと喜ぶよ", "smile", "nod"]]},
	{"id": "oldo", "name": "鍛冶屋のオルド", "pos": Vector3(-6.44, 0, 1.20), "col": [Color(0.30, 0.36, 0.46), Color(0.24, 0.24, 0.30)], "scale": 1.08, "kind": "smith",
	 "lines": [["オルド", "レン、また人の荷物運びか。お人好しにもほどがあるぞ", "angry", "shake"], ["オルド", "……で、お前のトリガーは、まだ出ねえのか", "normal", "lean"], ["レン", "うん。でも手が空いてるから、誰の手伝いでもできるよ", "smile", "palm"], ["オルド", "ハッ。そういうとこだぞ、お前は", "smirk", "nod"]]},
	{"id": "elder", "name": "長老", "pos": Vector3(0.5, 0, -9.0), "col": [Color(0.38, 0.34, 0.52), Color(0.82, 0.74, 0.56)], "scale": 0.96, "kind": "elder", "last": true,
	 "lines": [["長老", "……レン。西の空の音を聞いたか", "hurt", "sky"], ["長老", "古い言い伝えじゃ。空が裂けるとき、黒い手が人を連れ去る、と", "normal", "front"], ["レン", "黒い、手……？", "surprise", "own"]]},
]

var player: Humanoid
var cam: Camera3D
var cam_yaw := 0.0
var cam_pitch := -0.22
var npcs: Array = []
var talked := {}
var _talk: Array = []
var _talk_i := 0
var _talk_cb: Callable
var _ui: CanvasLayer
var _dlg: Control
var _name_l: Label
var _text_l: Label
var _prompt: Label3D
var _hint: Label
var _sky: ShaderMaterial
var _sun: DirectionalLight3D
var _env: Environment
var _busy := false
var _t := 0.0
var auto := false   # テスト用：自動で歩いて話す
var _shots: Array = []
var _quit_at := -1.0
var _with = null      # 話している相手
var well: MeshInstance3D
var talk_d := 3.4     # 会話のカメラの距離
var pace := 5.2
var talk_at = null    # 3人以上の会話で、カメラが見る相手の側の位置
var _scene := false   # イベントシーン中(カメラは場面の側が動かす)
var _far: Array = []   # 遠くの山の材質(空が裂けたら暗くする)
var obst: Array = [[Vector3.ZERO, 1.35, 1.75]]   # [中心, 当たりの半径, 背の高い物はカメラを止める半径]

func _ready() -> void:
	preload("res://scripts/battle.gd")._inputs()
	for a in OS.get_cmdline_user_args():
		if a == "--autoplay": auto = true
		if a.begins_with("--quit="): _quit_at = float(a.split("=")[1])
		if a.begins_with("--shots="): for x in a.split("=")[1].split(","): _shots.append(float(x))
	_world()
	var t0 := Time.get_ticks_msec()
	_village()
	print("[village] built in %d ms" % (Time.get_ticks_msec() - t0))
	player = Humanoid.new()
	add_child(player)
	player.setup("ren")
	for w in [player.weapon, player.weapon_l]:
		if w: w.visible = false
	player.position = Vector3(0, 0, 6)
	_cast()
	cam = Camera3D.new(); cam.fov = 55; add_child(cam); HitFeel.camera = cam; HitFeel.base_fov = 55.0
	_make_ui()
	_opening()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cam="): _fix = a.split("=")[1].split_floats(",")   # 確認用：カメラを固定して動きを見る
		if a == "--rift": _rift.call_deferred()   # 確認用：裂け目の場面から
		if a.begins_with("--look="): _look(a.split("=")[1])

# 森の場面(forest.gd)が差し替えるところ
func _cast() -> void:
	for d in NPCS: _npc(d)
	for n in npcs: _work(n, true)
	_life = Critters.new(); add_child(_life)
	_life.setup(player, obst, [Vector3(3.4, 0, 3.4), Vector3(4.6, 0, 4.4), Vector3(5.2, 0, 3.0), Vector3(-3.4, 0, -6.6), Vector3(-4.4, 0, -5.6)], Vector3(-7.3, 0.9, 3.9), [Vector3(7.0, 1.0, 1.2), Vector3(8.6, 1.1, -0.4), Vector3(-6.4, 0.9, -7.6), Vector3(5.6, 0.9, 8.4)])

# 話していない間の仕事: オルドは金床を打ち、ミナは苗の世話をする
var _life: Critters
var _fix: PackedFloat64Array = []
var _beat := 0.0
func _work(n: Dictionary, on: bool) -> void:
	var b: Body = n.b
	match n.d.kind:
		"smith":
			if not n.has("tool"):
				var t := Node3D.new(); b.hand_r.add_child(t); n.tool = t; t.position = Vector3(0, 0.02, 0.04)
				for q in [[Vector3(0.035, 0.42, 0.035), Vector3(0, 0.13, 0), Color(0.55, 0.38, 0.24)], [Vector3(0.10, 0.10, 0.20), Vector3(0, 0.35, 0), Color(0.42, 0.44, 0.54)]]:
					var m := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = q[0]; m.mesh = bx; m.position = q[1]
					var sm := StandardMaterial3D.new(); sm.albedo_color = q[2]; sm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON; sm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; m.material_override = sm; t.add_child(m)
			n.tool.visible = on
			if on: b.rotation.y = atan2(-(-6.9 - b.position.x), -(0.6 - b.position.z)); b.play("ual1/Idle", 1.0, 0.3)
			else: b.hum._look.hands["Right"] = null; b.play("ual2/Idle_FoldArms", 1.0, 0.25)
			_beat = 0.0 if on else -1.0
		"kid":
			if on: n.busy = true; b.rotation.y = -1.9; b.play("ual2/Farm_Harvest", 0.8)
			else: n.erase("busy"); b.play("idle", 1.0, 0.25)

func _smith(delta: float) -> void:   # 振り上げて、打つ。火花と音は当たる瞬間に合わせる
	var kid: Body = npcs[0].b
	if npcs[0].has("busy") and not kid.ap.is_playing(): kid.clip = ""; kid.play("ual2/Farm_Harvest", 0.8, 0.4)
	if _beat < 0.0: return
	var n: Dictionary = npcs[1]; var was := _beat; _beat += delta
	if _beat > 1.35: _beat = 0.001
	# 腕の位置と槌の向きを直に決める: ゆっくり振り上げ、すばやく落とし、少し跳ね返る
	var k2 := smoothstep(0.0, 0.62, _beat) if _beat < 0.70 else 1.0 - minf(1.0, (_beat - 0.70) / 0.10)
	if _beat > 0.80: k2 = sin(clampf((_beat - 0.80) / 0.25, 0.0, 1.0) * PI) * 0.12
	var b: Body = n.b; var fw := Vector3(-6.9 - b.position.x, 0, 0.6 - b.position.z).normalized(); var rt := fw.cross(Vector3.UP)
	var lo := Vector3(-6.9, 1.02, 0.6) - fw * 0.36; var hi: Vector3 = b.position + fw * 0.22 + rt * 0.34 + Vector3(0, 1.78, 0)
	b.hum._look.hands["Right"] = {"at": lo.lerp(hi, k2) + (rt * 0.10 + fw * 0.16) * sin(k2 * PI), "reach": 0.98, "el": rt * 0.9 - fw * 0.3 - Vector3(0, 0.6, 0)}
	var y := (fw - Vector3(0, 0.12, 0)).slerp((Vector3.UP - fw * 0.75).normalized(), k2).normalized()
	(n.tool as Node3D).global_basis = Basis(rt, y, rt.cross(y))
	if was < 0.80 and _beat >= 0.80:
		var at := Vector3(-6.9, 0.93, 0.6); Fx.root = self; Fx.sparks(at, Color(1.0, 0.74, 0.30), 7, 7.0)
		var k := clampf(1.0 - player.position.distance_to(at) / 16.0, 0.0, 1.0)
		if k > 0.0: Se.play("guard", -26.0 + 14.0 * k, 1.75, 0.06)

func _opening() -> void:
	_say_hint("村のみんなと話そう(□ / J で話す)")

func _limit(p: Vector3) -> Vector3:   # 歩ける範囲
	return p.normalized() * 17.0 if Vector2(p.x, p.z).length() > 17.0 else p

func _auto_dir() -> Vector3:   # テスト用：まだ話していない人へ歩く(長老は最後)
	for n in npcs:
		if not talked.has(n.d.id) and (not n.d.get("last", false) or talked.size() >= npcs.size() - 1):
			var to: Vector3 = n.b.position - player.position; to.y = 0
			return to.normalized() if to.length() > 1.6 else Vector3.ZERO
	return Vector3.ZERO

func _look(spec: String) -> void:   # 確認用：--look=x,y,z,見る先x,y,z;... の写真を撮って終わる
	set_process(false)
	DirAccess.make_dir_recursive_absolute("/tmp/hand_shots")
	var i := 0
	for v in spec.split(";"):
		var f := v.split_floats(",")
		cam.look_at_from_position(Vector3(f[0], f[1], f[2]), Vector3(f[3], f[4], f[5]))
		for k in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/hand_shots/look_%d.jpg" % i, 0.9); i += 1
	get_tree().quit()

# ---------- 舞台：朝の村
func _world() -> void:
	_env = Environment.new()
	var sky := Sky.new()
	_sky = ShaderMaterial.new(); _sky.shader = preload("res://shaders/hand_sky.gdshader")
	_sky.set_shader_parameter("top_col", Color(0.30, 0.48, 0.80))
	_sky.set_shader_parameter("mid_col", Color(0.56, 0.68, 0.88))
	_sky.set_shader_parameter("hor_col", Color(0.98, 0.86, 0.66))
	_sky.set_shader_parameter("cloud_lit", Color(1.0, 0.97, 0.9))
	_sky.set_shader_parameter("cloud_dark", Color(0.62, 0.66, 0.82))
	_sky.set_shader_parameter("sun_dir", Vector3(0.6, 0.62, 0.55))
	_sky.set_shader_parameter("crack_k", 0.0)
	_sky.set_shader_parameter("red_k", 0.0)
	sky.sky_material = _sky
	_env.background_mode = Environment.BG_SKY; _env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.70, 0.70, 0.86); _env.ambient_light_energy = 0.42
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.fog_enabled = true; _env.fog_light_color = Color(0.70, 0.76, 0.90); _env.fog_density = 0.004; _env.fog_sky_affect = 0.1
	_env.glow_enabled = true; _env.glow_intensity = 0.25
	var we := WorldEnvironment.new(); we.environment = _env; add_child(we)
	_sun = DirectionalLight3D.new(); _sun.rotation_degrees = Vector3(-38, 48, 0)
	_sun.light_color = Color(1.0, 0.92, 0.78); _sun.light_energy = 0.85; _sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; _sun.directional_shadow_max_distance = 32.0
	add_child(_sun)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(130, 220); g.mesh = pm
	var gm := ShaderMaterial.new(); gm.shader = preload("res://shaders/hand_ground.gdshader")
	gm.set_shader_parameter("plaza_r", 7.5); gm.set_shader_parameter("gold_k", 0.0); gm.set_shader_parameter("path_k", 1.0)
	gm.set_shader_parameter("grass_a", Color(0.33, 0.40, 0.18)); gm.set_shader_parameter("grass_b", Color(0.52, 0.53, 0.24))
	g.material_override = gm; add_child(g)

func _village() -> void:
	var k := preload("res://scripts/village_kit.gd").new()
	var wk := preload("res://scripts/village_kit.gd").new()   # 井戸は別の形にする(イベントのカメラをふさぐ時に隠せるように)
	wk.well(Vector3.ZERO); well = wk.done(self)
	# 家(扉は広場を向く)
	var roofs := [Color(0.44, 0.13, 0.15), Color(0.22, 0.26, 0.42), Color(0.56, 0.33, 0.20), Color(0.26, 0.35, 0.31)]
	var spots := [[Vector3(-9.6, 0, -4.4), 0.95, 4.6], [Vector3(-9, 0, 7.6), 2.3, 4.2], [Vector3(9.6, 0, -5.4), -0.85, 4.4], [Vector3(10, 0, 6.5), -2.2, 4.4], [Vector3(-3.6, 0, -14.5), 0.18, 4.8], [Vector3(5.6, 0, -14), -0.3, 4.2]]
	var smokes := []
	for i in spots.size():
		obst.append([spots[i][0], 2.9, 2.8])
		var top: Vector3 = k.house(spots[i][0], spots[i][1], spots[i][2], 3.7, 2.7 + (i % 3) * 0.3, roofs[i % roofs.size()])
		if i in [0, 2, 4]: smokes.append(top)
	for f in [[Vector3(-13, 0, -14), 0.7], [Vector3(14.5, 0, -14), -0.7], [Vector3(-17.5, 0, 0.5), 1.4], [Vector3(17.5, 0, 0), -1.5], [Vector3(1.0, 0, -21), 0.0]]:
		obst.append([f[0], 3.0, 2.8]); k.house(f[0], f[1], 4.4, 3.8, 3.0, roofs[obst.size() % 4], true)
	# オルドの鍛冶場
	k.forge(Vector3(-9.0, 0, 1.7), PI * 0.5); obst.append([Vector3(-9.2, 0, 1.7), 1.7, 1.9])
	k.anvil(Vector3(-6.9, 0, 0.6), 0.5); obst.append([Vector3(-6.9, 0, 0.6), 0.45])
	for p in [[Vector3(-7.3, 0, 3.9), 1.0], [Vector3(-6.7, 0, 4.6), 0.85], [Vector3(6.9, 0, -7.6), 1.0]]:
		k.barrel(p[0], p[1]); obst.append([p[0], 0.45])
	# ミナの畑と、暮らしの小物
	k.garden(Vector3(8.6, 0, 0.6), PI * 0.5)
	k.fence(Vector3(7.3, 0, -1.4), Vector3(7.3, 0, 2.6)); k.fence(Vector3(7.3, 0, 2.6), Vector3(10.2, 0, 2.6)); obst.append([Vector3(8.8, 0, 0.6), 1.9])
	k.sprouts(Vector3(5.25, 0, -2.75), 0.35)
	k.crate(Vector3(6.2, 0, -3.6), 0.4, 0.62, Color(0.90, 0.30, 0.20)); k.crate(Vector3(6.1, 0, -4.5), 0.1, 0.62, Color(0.96, 0.72, 0.28)); obst.append([Vector3(6.2, 0, -4.0), 0.8])
	k.cart(Vector3(2.9, 0, -11.2), 0.5); obst.append([Vector3(2.9, 0, -11.2), 1.3])
	k.sign_post(Vector3(3.0, 0, 9.2), 2.7)
	k.laundry(Vector3(-7.6, 0, -9.6), Vector3(-6.0, 0, -12.2))
	k.flags(Vector3(-7.6, 4.3, -5.2), Vector3(-2.8, 4.4, -12.4)); k.flags(Vector3(7.6, 4.2, -5.8), Vector3(5.0, 4.4, -12.0)); k.flags(Vector3(-2.2, 4.4, -12.4), Vector3(4.6, 4.4, -12.0))
	k.fence(Vector3(-6, 0, 12), Vector3(-1.8, 0, 12.6)); k.fence(Vector3(1.8, 0, 12.6), Vector3(6.4, 0, 12))
	k.fence(Vector3(-13, 0, 3), Vector3(-12.4, 0, 5)); k.fence(Vector3(13, 0, 3.4), Vector3(13, 0, -2))
	for p in [Vector3(-11.8, 0, -2.0), Vector3(-6.6, 0, -6.2), Vector3(6.8, 0, -9.4), Vector3(12.4, 0, -3.4), Vector3(-0.6, 0, -13.6), Vector3(-6.6, 0, 9.2), Vector3(8.2, 0, 9.0), Vector3(-7.4, 0, -14.4)]: k.bush(p, 1.1)
	for p in [Vector3(-5.2, 0, 11.0), Vector3(12.6, 0, 4.6), Vector3(9.6, 0, -9.6), Vector3(-11.0, 0, -8.4)]: k.rock(p, 1.0)
	# 木
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	for i in 26:
		var a := TAU * i / 26.0
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(21, 30)
		if absf(p.x) < 2.6 and p.z > 0: continue
		k.tree(p, rng.randf_range(1.0, 1.7), 0.75 if i % 7 == 3 else 0.0)
	for t in [[Vector3(-13.2, 0, -8.6), 1.35], [Vector3(12.6, 0, -9.6), 1.25], [Vector3(-13.6, 0, 6.6), 1.2]]:
		k.tree(t[0], t[1]); obst.append([t[0], 0.6, 1.6])
	var vm: MeshInstance3D = k.done(self)
	print("[village] tris %d" % (vm.mesh.surface_get_array_len(0) / 3))
	_far = k.hills(self)
	k.meadow(self, func(p: Vector3) -> bool:
		if absf(p.x - sin(p.z * 0.35) * 0.6) < 1.7 and absf(p.z) > 7.0: return true   # 道
		for o in obst:
			if p.distance_to(o[0]) < o[1] - 0.2: return true
		return false)
	for s in smokes: _smoke(s)
	var fire := OmniLight3D.new(); fire.light_color = Color(1.0, 0.55, 0.22); fire.light_energy = 1.6; fire.omni_range = 3.2
	add_child(fire); fire.position = Vector3(-8.8, 1.5, 1.9)

func _smoke(pos: Vector3) -> void:   # 朝の煮炊きの煙
	var p := CPUParticles3D.new(); p.amount = 22; p.lifetime = 5.0; p.preprocess = 5.0
	var sp := SphereMesh.new(); sp.radius = 0.24; sp.height = 0.42; sp.radial_segments = 10; sp.rings = 6; p.mesh = sp
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; p.material_override = m
	p.direction = Vector3(0.35, 1, 0); p.spread = 9.0; p.initial_velocity_min = 0.55; p.initial_velocity_max = 0.8; p.gravity = Vector3(0.05, 0.02, 0)
	var c := Curve.new(); c.add_point(Vector2(0, 0.8)); c.add_point(Vector2(1, 2.8)); p.scale_amount_curve = c
	var g := Gradient.new(); g.set_color(0, Color(0.96, 0.94, 0.93, 0.3)); g.set_color(1, Color(0.92, 0.92, 0.97, 0.0)); p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos; add_child(p)

func _npc(d: Dictionary) -> void:
	var b := Body.new().setup_model(d.id)
	add_child(b)
	b.position = d.pos
	b.scale = Vector3.ONE * float(d.scale)
	b.rotation.y = atan2(-(0.0 - d.pos.x), -(6.0 - d.pos.z))
	b.play({"elder": "ual1/Idle_Talking", "smith": "ual2/Idle_FoldArms"}.get(d.kind, "idle"))
	if d.kind == "kid":   # 小さなスコップのトリガー(金色に光る)
		var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.95, 0.66, 0.2); gm.emission_enabled = true; gm.emission = Color(1, 0.7, 0.25); gm.emission_energy_multiplier = 0.25
		var t := Node3D.new(); b.hand_r.add_child(t); t.position = Vector3(0, 0.02, 0.04)
		var stick := CylinderMesh.new(); stick.top_radius = 0.014; stick.bottom_radius = 0.014; stick.height = 0.24
		var grip := CapsuleMesh.new(); grip.radius = 0.02; grip.height = 0.10
		var blade := BoxMesh.new(); blade.size = Vector3(0.13, 0.11, 0.016)
		var tip := PrismMesh.new(); tip.size = Vector3(0.13, 0.09, 0.016)
		var parts := [[stick, Vector3(0, 0.10, 0), Vector3.ZERO, Vector3.ONE], [grip, Vector3(0, -0.03, 0), Vector3(0, 0, PI / 2), Vector3.ONE], [blade, Vector3(0, 0.27, 0), Vector3.ZERO, Vector3.ONE], [tip, Vector3(0, 0.37, 0), Vector3.ZERO, Vector3.ONE]]
		for q in parts:
			var m := MeshInstance3D.new(); m.mesh = q[0]; m.position = q[1]; m.rotation = q[2]; m.scale = q[3]; m.material_override = gm; t.add_child(m)
	var l := Label3D.new(); l.text = d.name; l.font_size = 48; l.outline_size = 12; l.pixel_size = 0.008
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.position = Vector3(0, 2.12, 0)
	l.modulate = Color(1, 0.95, 0.85); l.outline_modulate = Color(0.08, 0.06, 0.14)
	b.add_child(l)
	npcs.append({"d": d, "b": b})

# ---------- 会話の表示(下の帯に名前と台詞)
func _make_ui() -> void:
	_ui = CanvasLayer.new(); add_child(_ui)
	_dlg = Control.new(); _dlg.set_anchors_preset(Control.PRESET_FULL_RECT); _dlg.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ui.add_child(_dlg)
	var band := TextureRect.new(); band.texture = UiKit.fade_band(Color(0.03, 0.04, 0.12, 0.85))
	band.position = Vector2(0, 560); band.size = Vector2(1280, 160); band.stretch_mode = TextureRect.STRETCH_SCALE
	_dlg.add_child(band)
	_name_l = Label.new(); _name_l.position = Vector2(220, 582); _name_l.add_theme_font_size_override("font_size", 24)
	_name_l.add_theme_color_override("font_color", Color(0.95, 0.78, 0.38)); _dlg.add_child(_name_l)
	_text_l = Label.new(); _text_l.position = Vector2(220, 620); _text_l.size = Vector2(840, 80); _text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_l.add_theme_font_size_override("font_size", 28); _text_l.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92)); _dlg.add_child(_text_l)
	_dlg.visible = false
	_hint = Label.new(); _hint.position = Vector2(40, 30); _hint.add_theme_font_size_override("font_size", 22)
	_hint.add_theme_color_override("font_color", Color(1, 0.97, 0.9)); _hint.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.12))
	_hint.add_theme_constant_override("outline_size", 8); _ui.add_child(_hint)
	_prompt = Label3D.new(); _prompt.text = "□ 話す"; _prompt.font_size = 44; _prompt.outline_size = 12; _prompt.pixel_size = 0.005
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _prompt.no_depth_test = true; _prompt.modulate = Color(1, 0.85, 0.4)
	_prompt.visible = false; add_child(_prompt)

func _say_hint(t: String) -> void:
	_hint.text = t

func talk(lines: Array, cb := Callable()) -> void:
	_talk = lines; _talk_i = 0; _talk_cb = cb
	_dlg.visible = true
	_show_line()

func _show_line() -> void:
	var l: Array = _talk[_talk_i]
	_name_l.text = l[0]; _text_l.text = l[1]; Se.play("text", -14.0)
	_text_l.visible_ratio = 0.0
	var tw := create_tween(); tw.tween_property(_text_l, "visible_ratio", 1.0, 0.02 * l[1].length())
	for n in npcs:   # 話している人の口を動かし、互いに顔を見る
		var hm: Humanoid = n.b.hum
		hm.speaking = 1.0 if String(n.d.name).ends_with(l[0]) else 0.0
		hm.look_target = player if n == _with else null
	player.speaking = 1.0 if l[0] == "レン" else 0.0
	player.look_target = _with.b.hum if _with != null else null
	if _with != null: _gesture(player if l[0] == "レン" else _with.b.hum, _with.b.hum if l[0] == "レン" else player, l[2] if l.size() > 2 else "normal", l[3] if l.size() > 3 else "")
	tw.tween_interval(0.25)
	tw.tween_callback(_hush)

# 台詞ごとの表情と身ぶり。話していない人は、相手を見て軽く反応する
func _gesture(h: Humanoid, o: Humanoid, face: String, g: String) -> void:
	h.gest(""); o.gest("")
	var f := (o.global_position - h.global_position).normalized(); var r := f.cross(Vector3.UP)   # 相手の向きと、本人の右
	var k := h.global_basis.get_scale().y * (h.get_parent() as Node3D).scale.y if h != player else 1.0
	var base := h.global_position
	var tilt := 0.0; var nod := 0.0; var lean := 0.0; var at = o
	match g:
		"cheer": h.gest("cheer"); lean = 0.06; tilt = 0.10
		"show": h.gest("reach", base + (f * 0.36 + r * 0.14 + Vector3(0, 1.42, 0)) * k); lean = 0.10
		"palm": h.gest("reach", base + f * 0.36 + r * 0.24 + Vector3(0, 1.10, 0)); h._look.hands["Right"].palm = 0.35; tilt = 0.08
		"own":   # 自分の手を見る
			var p := base + f * 0.30 + r * 0.12 + Vector3(0, 1.18, 0)
			h.gest("reach", p); h._look.hands["Right"].palm = 0.6; at = p; nod = 0.08
		"sky": at = base + Vector3(-12, 9, -2); h.gest("chest", Vector3.INF, "Left")
		"front": h.gest("front"); nod = 0.10
		"lean": lean = 0.14
		"shake": tilt = -0.08; nod = 0.04
	h.act(face, at, tilt, nod, lean)
	o.act("surprise" if face == "hurt" else ("smile" if face in ["smile", "smirk"] else "normal"), at if g == "sky" else h, -0.04)
	if g in ["nod", "shake"]:   # うなずく、首を振る
		var tw := create_tween(); var key := "nod" if g == "nod" else "tilt"; var b0: float = h._look.get(key)
		for i in 2: tw.tween_property(h._look, key, b0 + 0.28, 0.16); tw.tween_property(h._look, key, b0 - (0.0 if g == "nod" else 0.2), 0.2)

func _hush() -> void:
	player.speaking = 0.0
	for n in npcs: n.b.hum.speaking = 0.0

func _advance() -> void:
	if _text_l.visible_ratio < 1.0:
		_text_l.visible_ratio = 1.0; return
	_talk_i += 1
	if _talk_i >= _talk.size():
		_dlg.visible = false; _talk = []; _hush()
		player.act_off(); player.look_target = null
		for n in npcs: n.b.hum.act_off(); n.b.hum.look_target = null
		if _talk_cb.is_valid(): _talk_cb.call()
	else:
		_show_line()

# ---------- 毎フレーム
func _process(delta: float) -> void:
	_t += delta
	if _quit_at > 0 and _t >= _quit_at: get_tree().quit()
	if _shots.size() > 0:   # 確認用の写真。撮る直前だけ描くので速い(--fixed-fps が必要)
		RenderingServer.render_loop_enabled = _shots[0] - _t < 0.12
	if _shots.size() > 0 and _t >= _shots[0]:
		_shots.pop_front()
		DirAccess.make_dir_recursive_absolute("/tmp/hand_shots")
		get_viewport().get_texture().get_image().save_jpg("/tmp/hand_shots/v_%06.2f.jpg" % _t, 0.85)
	var near = _nearest()
	if _talk.size() > 0:
		if _pressed("attack") or _pressed("action") or (auto and fmod(_t, 1.2) < delta): _advance()
	elif not _busy:
		_move(delta, near)
		if near and (_pressed("attack") or (auto and near.b.position.distance_to(player.position) < 1.9)):
			_start_talk(near)
	_prompt.visible = near != null and _talk.is_empty() and not _busy
	if near: _prompt.position = near.b.position + Vector3(0, 2.42 * float(near.d.scale) + 0.12, 0)
	if not _scene: _camera(delta)
	if not _fix.is_empty(): cam.look_at_from_position(Vector3(_fix[0], _fix[1], _fix[2]), Vector3(_fix[3], _fix[4], _fix[5]))
	if _life and not _scene: _smith(delta)

func _pressed(a: String) -> bool:
	return Input.is_action_just_pressed(a)

func _nearest():
	var best = null; var bd := 2.2
	for n in npcs:
		var dd: float = n.b.position.distance_to(player.position)
		if dd < bd: bd = dd; best = n
	return best

func _move(delta: float, near) -> void:
	var mv := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var f := Vector3(sin(cam_yaw), 0, cos(cam_yaw)); var r := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var dir := r * mv.x + f * mv.y
	if auto: dir = _auto_dir()
	if dir.length() > 0.05:
		var sp := pace * minf(1.0, dir.length())
		var nxt := player.position + dir.normalized() * sp * delta
		for o in obst + npcs.map(func(n): return [n.b.position, 0.6]):
			var off: Vector3 = nxt - o[0]; off.y = 0
			if off.length() < o[1]: nxt = o[0] + (off.normalized() * o[1]).rotated(Vector3.UP, 0.06)
		nxt.y = 0
		player.position = _limit(nxt)
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * 10.0))

func _camera(delta: float) -> void:
	var look := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	cam_yaw -= look.x * delta * 2.4
	cam_pitch = clampf(cam_pitch - look.y * delta * 1.6, -0.8, 0.15)
	var pivot := player.position + Vector3(0, 1.35, 0)
	var dir := Vector3(sin(cam_yaw) * cos(cam_pitch), -sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch))
	var want := pivot + dir * 4.6
	if _with != null and not _talk.is_empty() and talk_at == null:
		_talk_cam(); return
	_shot_i = -1; cam.fov = lerpf(cam.fov, 55.0, minf(1.0, delta * 6.0))
	if _with != null and not _talk.is_empty():   # 二人を横から
		var nb: Vector3 = _with.b.position if talk_at == null else talk_at
		var mid := (player.position + nb) * 0.5 + Vector3(0, 1.35, 0)
		var ax := (nb - player.position); ax.y = 0; ax = ax.normalized()
		var side := ax.cross(Vector3.UP)
		if side.dot(cam.position - mid) < 0: side = -side
		want = mid + side * talk_d - ax * 1.0 + Vector3(0, 0.25, 0)
		pivot = mid
	cam.position = cam.position.lerp(want, minf(1.0, delta * 5.0)) if _t > 0.2 else want
	cam.position = _clear(pivot, cam.position)
	cam.look_at(pivot)
	for n in npcs: n.b.get_child(n.b.get_child_count() - 1).visible = _talk.is_empty() and not _busy and n.b.position.distance_to(cam.position) > 4.2

# 二人の会話：最初は二人、次からは話している人の顔を、相手の肩ごしに写す
var _shot_i := -1
var _cam_a: Array = []
func _talk_cam() -> void:
	var o: Humanoid = _with.b.hum
	if _shot_i != _talk_i:
		_shot_i = _talk_i
		var who: String = _talk[_talk_i][0]
		var ax: Vector3 = _with.b.position - player.position; ax.y = 0; ax = ax.normalized()
		var side := ax.cross(Vector3.UP)
		if _talk_i == 0: _cam_side = -1.0 if side.dot(cam.position - player.position) < 0 else 1.0
		side *= _cam_side   # 同じ側から写し続ける(左右が入れ替わらない)
		var hp: Vector3 = player.position + Vector3(0, 1.52, 0); var ho: Vector3 = _with.b.position + Vector3(0, 1.52 * float(_with.d.scale), 0)
		if _talk_i == 0:
			var mid := (hp + ho) * 0.5 - Vector3(0, 0.22, 0)
			_cam_a = [mid + side * (1.15 + 0.5 * hp.distance_to(ho)) - ax * 0.5 + Vector3(0, 0.12, 0), mid, 42.0]
		else:
			var me := hp if who == "レン" else ho; var you := ho if who == "レン" else hp
			var d := (you - me); d.y = 0; d = d.normalized()
			var eye := me + d * 1.30 + side * 0.72 + Vector3(0, clampf((you.y - me.y) * 0.45, -0.25, 0.35), 0)
			_cam_a = [eye, me + Vector3(0, -0.15, 0) + d * 0.08, 36.0]
		cam.position = _clear(_cam_a[1], _cam_a[0]); cam.fov = _cam_a[2]
	cam.position += (_cam_a[1] - cam.position).normalized() * get_process_delta_time() * 0.035   # ごくゆっくり寄る
	cam.look_at(_cam_a[1])
	for n in npcs: n.b.get_child(n.b.get_child_count() - 1).visible = false
var _cam_side := 1.0

var walls: Array = []   # カメラが入れない四角(家)。Rect2 の x,y は x,z
func _clear(from: Vector3, to: Vector3) -> Vector3:   # カメラが家や井戸の屋根に入らないよう、手前で止める
	var d := Vector2(to.x - from.x, to.z - from.z); var ln := d.length()
	if ln < 0.01: return to
	var u := d / ln; var k := 1.0
	for o in obst:
		if o.size() < 3: continue   # 低い物は気にしない
		var c := Vector2(o[0].x - from.x, o[0].z - from.z); var r: float = o[2]
		var t := c.dot(u); var h := c.distance_to(u * t)
		if t <= 0.0 or h >= r: continue
		k = minf(k, maxf(t - sqrt(r * r - h * h), 0.9) / ln)
	for i in 40:   # 家の中や壁の向こうに出ない
		if walls.is_empty(): break
		var f := (i + 1) / 40.0; var p := from.lerp(to, f)
		if walls.any(func(w: Rect2) -> bool: return w.has_point(Vector2(p.x, p.z))):
			k = minf(k, i / 40.0); break
	return from.lerp(to, k)

func _start_talk(n) -> void:
	var b: Body = n.b
	_work(n, false)
	var to := player.position - b.position
	b.rotation.y = atan2(-to.x, -to.z)
	player.rotation.y = atan2(to.x, to.z)
	talked[n.d.id] = true
	_with = n
	if n.d.get("last", false):
		if talked.size() < npcs.size():
			talk([[n.d.name, "……ほかの者とは話したか？ 村の皆に顔を見せてやれ"]]); talked.erase(n.d.id); return
		talk(n.d.lines, _rift)
	else:
		talk(n.d.lines)
		if talked.size() == npcs.size() - 1: _say_hint("長老のところへ行こう")

# ---------- 空が裂ける
func darken(k: float) -> void:   # 空が裂けるにつれて、村全体が赤黒く沈む
	_sky.set_shader_parameter("red_k", k)
	_sky.set_shader_parameter("cloud_lit", Color(1.0, 0.97, 0.9).lerp(Color(0.50, 0.24, 0.42), k))
	_sky.set_shader_parameter("top_col", Color(0.30, 0.48, 0.80).lerp(Color(0.07, 0.08, 0.22), k))
	_sky.set_shader_parameter("mid_col", Color(0.56, 0.68, 0.88).lerp(Color(0.30, 0.16, 0.34), k))
	_sky.set_shader_parameter("hor_col", Color(0.98, 0.86, 0.66).lerp(Color(0.95, 0.40, 0.30), k))
	_sky.set_shader_parameter("cloud_dark", Color(0.62, 0.66, 0.82).lerp(Color(0.30, 0.22, 0.42), k))
	_sun.light_color = Color(1.0, 0.92, 0.78).lerp(Color(0.86, 0.50, 0.62), k); _sun.light_energy = 0.85 - 0.45 * k
	_env.ambient_light_color = Color(0.70, 0.70, 0.86).lerp(Color(0.46, 0.38, 0.66), k)
	_env.fog_light_color = Color(0.70, 0.76, 0.90).lerp(Color(0.40, 0.26, 0.42), k)
	for m in _far: m.albedo_color = Color.WHITE.lerp(Color(0.42, 0.30, 0.50), k)

func sub(who: String, text: String) -> void:   # イベント中の字幕。空なら消す
	_dlg.visible = text != ""
	if text == "": return
	_name_l.text = who; _text_l.text = text; _text_l.visible_ratio = 0.0
	create_tween().tween_property(_text_l, "visible_ratio", 1.0, 0.03 * text.length())

func _rift() -> void:
	_busy = true; _with = null; _scene = true
	if _life:
		_life.queue_free(); _life = null   # 生き物は気配を感じて、もういない
		for n in npcs: _work(n, false)
	_say_hint("")
	var s := RiftScene.new(); add_child(s); s.setup(self); s.run()
