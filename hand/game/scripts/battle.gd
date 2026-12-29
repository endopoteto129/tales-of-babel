# バトル体験版の本体：舞台、カメラ、敵の波、当たり判定、演出
extends Node3D

const WAVES := [
	{"foes": ["wolf", "wolf"], "title": "素手と、借りる力", "hint": "素手は弱いパンチだけ。R1を押しながら十字キーで仲間の力を借りよう"},
	{"foes": ["soldier", "wolf"], "title": "バリア", "hint": "バリアには攻撃が通らない。剣スタイル(R1+↑)の△で壊せる"},
	{"foes": ["mage", "wolf", "wolf"], "title": "特殊詠唱", "hint": "紫の魔法陣は特殊詠唱。魔法スタイル(R1+→)の△で止められる"},
	{"foes": ["boar"], "title": "突進", "hint": "赤い帯は突進の予告。盾スタイル(R1+↓)の△で受け止める。ギリギリの回避でもOVLがたまる"},
	{"foes": ["treant", "wolf"], "title": "リジェネ", "hint": "緑の光はリジェネ。銃スタイル(R1+←)の△で止める。銃は撃つたびにHPが回復"},
	{"foes": ["boss"], "title": "異界の守護獣", "hint": "R1を押したまま十字キーを2つ押して離すとダブルスタイル。OVLが満タンならL3+R3", "ovl": 0.6},
]
# 1章の試作：素手の戦い → 「折れた剣と手」(ライガ加入) → 剣で押し返す
const STORY_WAVES := [
	{"foes": ["wolf"], "title": "裂け目から来たもの", "hint": "今のレンは素手。□で殴り、×で避けよう", "hp_k": 0.14, "atk_k": 0.6},
	{"foes": ["soldier", "wolf"], "title": "剣で押し返す", "hint": "R1+↑でライガの剣を借りる。剣の△でバリアを壊せ", "atk_k": 0.8},
	{"foes": ["mage", "wolf"], "title": "詠唱を止めろ", "hint": "紫の魔法陣は特殊詠唱。R1+→でリリカの魔法を借り、△で止めよう"},
	{"foes": ["soldier", "mage"], "title": "二人の手を同時に", "hint": "R1を押したまま↑と→を押して離すとダブルスタイル。バリアも詠唱も一度に崩せる"},
	{"foes": ["boss"], "title": "砦の影", "hint": "1章のボス。剣・魔法・ダブルを使い分けよう", "hp_k": 0.55, "atk_k": 0.6, "name": "砦の影", "gimmicks": ["barrier", "chant"]},
]
var story := false
var unlocked: Array = ["raiga", "lilica", "bram", "sierra"]
var ev_cam: Array = []          # イベント中のカメラ [位置, 注視点]
var talk: TalkBox
var ren: Ren
var hud: Hud
var cam: Camera3D
var cam_yaw := 0.0
var cam_pitch := -0.24
var cam_dist := 4.3
var _cam_extra := 0.0
var lock: Foe = null
var foes: Array = []
var wave := 0
var frozen := false
var force_guard := false
var autoplay := false
var _r3_t := -1.0
var _l3_t := -1.0
var _flick := 0.0
var _wave_clear := false
var _mouse_drag := false
var _shots: Array = []
var _t := 0.0
var _shot_mode := false

func _ready() -> void:
	Fx.root = self
	_inputs()
	_world()
	cam = Camera3D.new()
	cam.fov = 58.0
	add_child(cam)
	HitFeel.camera = cam
	HitFeel.base_fov = 58.0
	ren = Ren.new().setup(self)
	add_child(ren)
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wave="): wave = int(a.split("=")[1]) - 1
		if a == "--story": story = true
		if a.begins_with("--pitch="): cam_pitch = float(a.split("=")[1])
		if a == "--autoplay": autoplay = true
		if a == "--guard": force_guard = true
		if a.begins_with("--shots="): _shots = Array(a.split("=")[1].split(",")).map(func(s): return float(s)); _shot_mode = true
		if a.begins_with("--quit="):
			get_tree().create_timer(float(a.split("=")[1]), true, false, false).timeout.connect(get_tree().quit)
	ren.bot = autoplay
	talk = TalkBox.new(); talk.auto = autoplay; add_child(talk)
	if story:
		unlocked = []
		ren.double_ok = false; ren.ovl_ok = false
	ren.global_position = Vector3(0, 0, 6)
	cam_yaw = 0.0
	if "--event=lilica" in OS.get_cmdline_user_args():   # 確認用：リリカの場面から
		story = true; wave = 1; unlocked = ["raiga"]
		_event_lilica.call_deferred()
		return
	if "--event=double" in OS.get_cmdline_user_args():   # 確認用：ダブル解放の場面から
		story = true; wave = 2; unlocked = ["raiga", "lilica"]
		_event_double.call_deferred()
		return
	_start_wave()

static func _inputs() -> void:
	var add := func(n: String, keys: Array, pads: Array, mouse := []):
		if InputMap.has_action(n): return
		InputMap.add_action(n, 0.2)
		for k in keys:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(n, e)
		for p in pads:
			var e := InputEventJoypadButton.new(); e.button_index = p; InputMap.action_add_event(n, e)
		for m in mouse:
			var e := InputEventMouseButton.new(); e.button_index = m; InputMap.action_add_event(n, e)
	add.call("attack", [KEY_J], [JOY_BUTTON_X], [MOUSE_BUTTON_LEFT])
	add.call("action", [KEY_I], [JOY_BUTTON_Y])
	add.call("dodge", [KEY_K, KEY_SPACE], [JOY_BUTTON_A])
	add.call("r1", [KEY_Q, KEY_SHIFT], [JOY_BUTTON_RIGHT_SHOULDER])
	add.call("dpad_up", [KEY_1], [JOY_BUTTON_DPAD_UP])
	add.call("dpad_right", [KEY_2], [JOY_BUTTON_DPAD_RIGHT])
	add.call("dpad_down", [KEY_3], [JOY_BUTTON_DPAD_DOWN])
	add.call("dpad_left", [KEY_4], [JOY_BUTTON_DPAD_LEFT])
	add.call("r3", [KEY_TAB], [JOY_BUTTON_RIGHT_STICK], [MOUSE_BUTTON_MIDDLE])
	add.call("l3", [], [JOY_BUTTON_LEFT_STICK])
	add.call("ovl_key", [KEY_F], [])
	add.call("pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	for p in [["move_left", KEY_A, JOY_AXIS_LEFT_X, -1.0], ["move_right", KEY_D, JOY_AXIS_LEFT_X, 1.0], ["move_up", KEY_W, JOY_AXIS_LEFT_Y, -1.0], ["move_down", KEY_S, JOY_AXIS_LEFT_Y, 1.0],
			["cam_left", KEY_LEFT, JOY_AXIS_RIGHT_X, -1.0], ["cam_right", KEY_RIGHT, JOY_AXIS_RIGHT_X, 1.0], ["cam_up", KEY_UP, JOY_AXIS_RIGHT_Y, -1.0], ["cam_down", KEY_DOWN, JOY_AXIS_RIGHT_Y, 1.0]]:
		if InputMap.has_action(p[0]): continue
		InputMap.add_action(p[0], 0.2)
		var e := InputEventKey.new(); e.physical_keycode = p[1]; InputMap.action_add_event(p[0], e)
		var j := InputEventJoypadMotion.new(); j.axis = p[2]; j.axis_value = p[3]; InputMap.action_add_event(p[0], j)

# ---------- 舞台：紺の夜空と金色の雲、崩れた石柱の輪
func _world() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/hand_sky.gdshader")
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.55, 0.78)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.30, 0.24, 0.38)
	env.fog_density = 0.0045
	env.fog_sky_affect = 0.15
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.05
	var we := WorldEnvironment.new(); we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 150, 0)
	sun.light_color = Color(1.0, 0.86, 0.68)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(68, 68)
	g.mesh = pm
	var gm := ShaderMaterial.new(); gm.shader = preload("res://shaders/hand_ground.gdshader")
	g.material_override = gm
	add_child(g)
	# 崩れた柱の輪(トゥーン＋輪郭線)
	var stone := _toon_mat(Color(0.55, 0.47, 0.44))
	var stone_d := _toon_mat(Color(0.40, 0.34, 0.36))
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var h := rng.randf_range(3.0, 8.0) if i % 3 else rng.randf_range(0.9, 2.2)
		var pos := Vector3(cos(a) * 19.0, 0, sin(a) * 19.0)
		_box(pos + Vector3(0, 0.3, 0), Vector3(2.0, 0.6, 2.0), stone_d, rng.randf() * 0.4)
		var c := CylinderMesh.new(); c.top_radius = 0.62; c.bottom_radius = 0.7; c.height = h; c.radial_segments = 12
		var p := MeshInstance3D.new(); p.mesh = c; p.material_override = stone
		add_child(p)
		p.position = pos + Vector3(0, 0.6 + h * 0.5, 0)
		p.rotation.z = rng.randf_range(-0.05, 0.05)
		if h > 5.0 and i % 2 == 0:
			_box(pos + Vector3(0, 0.6 + h + 0.25, 0), Vector3(1.8, 0.5, 1.8), stone_d, a)
		else:
			# 折れた上半分が足元に転がっている
			var q := MeshInstance3D.new(); var qc := CylinderMesh.new(); qc.top_radius = 0.6; qc.bottom_radius = 0.62; qc.height = rng.randf_range(1.5, 2.8); qc.radial_segments = 12
			q.mesh = qc; q.material_override = stone
			add_child(q)
			q.position = pos + Vector3(cos(a + 0.6) * 1.6, 0.55, sin(a + 0.6) * 1.6)
			q.rotation = Vector3(PI / 2, rng.randf() * TAU, 0)
	# 遠景: 台地の崖と、崩れた水道橋のアーチ(紺のシルエット)
	var far := StandardMaterial3D.new(); far.albedo_color = Color(0.17, 0.15, 0.30); far.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var far2 := StandardMaterial3D.new(); far2.albedo_color = Color(0.26, 0.21, 0.36); far2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 10:
		var a := TAU * i / 10.0 + 0.2
		var m := MeshInstance3D.new()
		var cy := CylinderMesh.new(); cy.top_radius = rng.randf_range(8, 16); cy.bottom_radius = cy.top_radius * 1.3; cy.height = rng.randf_range(8, 26); cy.radial_segments = 7
		m.mesh = cy; m.material_override = far if i % 2 else far2
		add_child(m)
		var rr := rng.randf_range(120, 150)
		m.position = Vector3(cos(a) * rr, cy.height * 0.5 - 8.0, sin(a) * rr)
	for k in 2:
		var base_a := 0.9 + k * 2.6
		for j in 7:
			var a := base_a + j * 0.075
			var pos := Vector3(cos(a) * 75, 0, sin(a) * 75)
			var pm2 := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(2.2, 18, 2.2)
			pm2.mesh = bm; pm2.material_override = far2; add_child(pm2)
			pm2.position = pos + Vector3(0, 4, 0)
			if j < 6 and (j + k) % 4 != 3:
				var top := MeshInstance3D.new(); var tb := BoxMesh.new(); tb.size = Vector3(2.2, 1.6, 6.2)
				top.mesh = tb; top.material_override = far2; add_child(top)
				var a2 := a + 0.0375
				top.position = Vector3(cos(a2) * 75, 12.2, sin(a2) * 75)
				top.rotation.y = -a2
	# 台地のふち: 外は崖になって落ちる
	var rim := MeshInstance3D.new(); var rc := CylinderMesh.new(); rc.top_radius = 34.0; rc.bottom_radius = 30.0; rc.height = 30.0; rc.radial_segments = 40
	rim.mesh = rc; rim.material_override = _toon_mat(Color(0.33, 0.27, 0.33)); add_child(rim)
	rim.position.y = -15.02

func _toon_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	var o := StandardMaterial3D.new()
	o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	o.albedo_color = Color(0.12, 0.09, 0.16)
	o.cull_mode = BaseMaterial3D.CULL_FRONT
	o.grow = true; o.grow_amount = 0.04
	m.next_pass = o
	return m

func _box(pos: Vector3, size: Vector3, m: Material, ry := 0.0) -> void:
	var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size
	b.mesh = bm; b.material_override = m; add_child(b)
	b.position = pos; b.rotation.y = ry

# ---------- 波
func _start_wave() -> void:
	_wave_clear = false
	lock = null
	for f in foes:
		if is_instance_valid(f): f.queue_free()
	foes.clear()
	var w: Dictionary = _waves()[wave]
	var n: int = w.foes.size()
	for i in n:
		var f := Foe.new()
		add_child(f)
		f.setup(self, w.foes[i])
		if w.has("hp_k"): f.max_hp *= w.hp_k; f.hp = f.max_hp
		if w.has("atk_k"): f.d = f.d.duplicate(); f.d.atk = f.d.atk * w.atk_k
		if w.has("name"): f.d = f.d.duplicate(); f.d.name = w.name
		if w.has("gimmicks"):   # 1章のボスは剣と魔法で崩せる仕掛けだけ
			f.d = f.d.duplicate(); f.d.gimmicks = w.gimmicks
			f.regen_on = false
			for g in f.g_cd.keys():
				if g not in w.gimmicks: f.g_cd.erase(g)
		var a := -0.6 + 1.2 * (float(i) / maxf(1, n - 1)) if n > 1 else 0.0
		f.global_position = Vector3(sin(a) * 9.0, 0, -cos(a) * 9.0 + 2.0)
		f.rotation.y = 0.0
		foes.append(f)
	if w.has("ovl"): ren.ovl = maxf(ren.ovl, w.ovl)
	ren.hp = Ren.MAX_HP
	hud.wave_banner(wave + 1, _waves().size(), w.title, w.hint)

func on_foe_dead(f: Foe) -> void:
	if lock == f: lock = null
	ren.add_ovl(0.08)
	if foes.all(func(x): return x == f or not is_instance_valid(x) or not x.alive()):
		_wave_clear = true
		print("[wave] taken %d hits %d dmg" % [hits_taken, int(dmg_taken)]); print("[wave] clear %d at %.1f hp=%d" % [wave + 1, _t, ren.hp])
		HitFeel.hit("kill", [])
		if story and wave == 0:
			get_tree().create_timer(2.2).timeout.connect(_event_raiga)
		elif story and wave == 1:
			get_tree().create_timer(2.2).timeout.connect(_event_lilica)
		elif story and wave == 2:
			get_tree().create_timer(2.2).timeout.connect(_event_double)
		else:
			get_tree().create_timer(2.2).timeout.connect(_next_wave)
		hud.notify("WAVE CLEAR", Color(1, 0.85, 0.4))

func _waves() -> Array:
	return STORY_WAVES if story else WAVES

func _next_wave() -> void:
	wave += 1
	if wave >= _waves().size():
		if story:
			hud.big_word("1章 試作はここまで", "2章へ続く。Escでタイトルへ", Color(1, 0.85, 0.4))
		else:
			hud.finish()
		return
	_start_wave()

func on_player_down() -> void:
	print("[down] wave %d at %.1f" % [wave + 1, _t])
	hud.notify("やられた…　この波をやり直す", Color(1, 0.5, 0.5))
	get_tree().create_timer(2.5).timeout.connect(func():
		ren.state = "move"; ren.hp = Ren.MAX_HP; ren.global_position = Vector3(0, 0, 6)
		_start_wave())

func alive_foes() -> Array:
	return foes.filter(func(f): return is_instance_valid(f) and f.alive())

# ---------- カメラとロックオン
func cam_dir(mv: Vector2) -> Vector3:
	var f := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var r := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	return r * mv.x - f * mv.y

func target_for(_r: Node3D) -> Node3D:
	if lock and is_instance_valid(lock) and lock.alive():
		return lock
	var best: Foe = null
	var bd := 16.0
	var fwd := -ren.body.global_basis.z
	for f in alive_foes():
		var to: Vector3 = f.global_position - ren.global_position
		var dd: float = to.length() - fwd.dot(to.normalized()) * 2.0
		if dd < bd: bd = dd; best = f
	return best

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT:
		_mouse_drag = e.pressed
	if e is InputEventMouseMotion and _mouse_drag:
		cam_yaw -= e.relative.x * 0.006
		cam_pitch = clampf(cam_pitch - e.relative.y * 0.004, -0.9, 0.15)

func _process(delta: float) -> void:
	_t += delta
	# 確認用の撮影：撮る直前だけ描く（--fixed-fps と一緒に使う。GPUパーティクルを足したら外すこと）
	if _shot_mode:
		RenderingServer.render_loop_enabled = not _shots.is_empty() and _shots[0] - _t < 0.25
	if not _shots.is_empty() and _t >= _shots[0]:
		_shots.pop_front()
		var img := get_viewport().get_texture().get_image()
		img.save_jpg("/tmp/hand_shots/shot_%05.1f.jpg" % _t, 0.85)
	if autoplay: _bot(delta)
	# R3 = ロックオン。0.15秒以内に L3 も押されたら OVL
	if Input.is_action_just_pressed("r3"): _r3_t = _t
	if Input.is_action_just_pressed("l3"): _l3_t = _t
	if _r3_t > 0.0 and _t - _r3_t > 0.15:
		if absf(_l3_t - _r3_t) > 0.15 or ren.ovl < 1.0:
			_toggle_lock()
		_r3_t = -1.0
	var look := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	if lock and is_instance_valid(lock) and lock.alive():
		# ロックオン中：右スティックを倒すと対象を切り替え
		if absf(look.x) > 0.7 and _flick <= 0.0:
			_switch_lock(signf(look.x)); _flick = 0.35
		_flick -= delta
		var to := lock.global_position - ren.global_position
		var want := atan2(-to.x, -to.z)
		cam_yaw = lerp_angle(cam_yaw, want, minf(1.0, delta * 4.0))
		cam_pitch = lerp(cam_pitch, -0.26, delta * 3.0)
	else:
		if lock: lock = null
		cam_yaw -= look.x * delta * 2.6
		cam_pitch = clampf(cam_pitch - look.y * delta * 1.8, -0.9, 0.2)   # 右スティック前でカメラが上を向く
	var pivot := ren.global_position + Vector3(0, 1.3, 0)
	var dir := Vector3(sin(cam_yaw) * cos(cam_pitch), -sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch))
	# 敵が遠い・大きいほど少し引く(バベルで良かった 1.1〜2.6m)
	var ex := 0.0
	var tf = lock if lock and is_instance_valid(lock) else target_for(ren)
	if tf:
		ex = clampf(0.28 * (ren.global_position.distance_to(tf.global_position) - 2.0), 0.0, 2.0) + clampf((tf.size - 1.0) * 1.5, 0.0, 3.2)
	_cam_extra = lerpf(_cam_extra, ex, minf(1.0, delta * 2.0))
	var want_pos := pivot + dir * (cam_dist + _cam_extra)
	want_pos.y = maxf(want_pos.y, 0.4)
	# 柱の輪より外に出そうなら、内側に寄せて上から見下ろす
	var hz := Vector2(want_pos.x, want_pos.z)
	if hz.length() > 17.0:
		want_pos.y += (hz.length() - 17.0) * 0.7
		hz = hz.limit_length(17.0)
		want_pos.x = hz.x; want_pos.z = hz.y
	cam.global_position = cam.global_position.lerp(want_pos, minf(1.0, delta * 10.0)) if _t > 0.2 else want_pos
	var aim := pivot
	if lock and is_instance_valid(lock): aim = pivot.lerp(lock.center(), 0.3)
	cam.look_at(aim)
	if not ev_cam.is_empty():
		cam.global_position = ev_cam[0]; cam.look_at(ev_cam[1])
	cam.rotate_object_local(Vector3.FORWARD, HitFeel.roll)
	RenderingServer.global_shader_parameter_set("hero_pos", ren.global_position)
	hud.tick(delta)

func _toggle_lock() -> void:
	if lock:
		lock = null
	else:
		lock = target_for(ren) as Foe

func _switch_lock(side: float) -> void:
	var l := alive_foes()
	if l.size() < 2: return
	var right := cam.global_basis.x
	l.sort_custom(func(a, b): return right.dot(a.global_position - ren.global_position) < right.dot(b.global_position - ren.global_position))
	var i := l.find(lock)
	lock = l[clampi(i + int(side), 0, l.size() - 1)]

# ---------- レンの攻撃
func player_hit(r: Ren, s: Dictionary, idx: int, act: bool) -> void:
	var fwd := -r.body.global_basis.z
	var origin := r.global_position + Vector3(0, 1.1, 0)
	var col: Color = s.get("col", Color(1, 0.92, 0.7))
	if s.get("ovl", false): col = Color(1.0, 0.85, 0.35)
	var big: bool = s.get("big", false) or act
	match s.kind:
		"melee":
			var xf := Transform3D(r.body.global_basis, origin + fwd * 0.6)
			Fx.slash(xf.rotated_local(Vector3.FORWARD, [0.4, -0.5, 0.2, -0.3, 0.6][idx % 5]), col if Styles.parts(r.style).has("sword") or s.get("ovl", false) else Color(1, 0.95, 0.85), s.get("r", 2.0) * 0.85, 2.2, 0.0, 0.5, 0.18)
			for f in alive_foes():
				var to: Vector3 = f.global_position - r.global_position; to.y = 0
				var reach: float = s.get("r", 2.0) + f.size * 0.6
				if to.length() < reach and (to.length() < 1.2 or fwd.dot(to.normalized()) > 0.25):
					_deal(r, f, s, act, to.normalized())
		"ring":
			Fx.ring(r.global_position, col, s.get("r", 3.0) * 2.0, 0.35)
			for f in alive_foes():
				var to: Vector3 = f.global_position - r.global_position; to.y = 0
				if to.length() < s.get("r", 3.0) + f.size * 0.6:
					_deal(r, f, s, act, to.normalized())
		"bolt":
			var tg := target_for(r) as Foe
			if tg:
				Fx.bolt(tg.global_position, col, 14.0)
				_deal(r, tg, s, act, fwd)
				if act: _act_area(r, s, tg.global_position)
			else:
				Fx.bolt(r.global_position + fwd * 6.0, col, 14.0)
		_:
			_projectile(r, s, act, origin + fwd * 0.6, col, big)

func _projectile(r: Ren, s: Dictionary, act: bool, from: Vector3, col: Color, big: bool) -> void:
	var tg := target_for(r) as Foe
	var dir := -r.body.global_basis.z
	if tg: dir = (tg.center() - from).normalized()
	var p := MeshInstance3D.new()
	var spd := 26.0
	match s.kind:
		"wave":
			p.mesh = Fx._arc_mesh(1.1 * (1.5 if big else 1.0), 0.38, 2.3)
			spd = 22.0
		"orb":
			var sp := SphereMesh.new(); sp.radius = 0.32 * (1.6 if big else 1.0); sp.height = sp.radius * 2
			p.mesh = sp
			spd = 17.0
		_:
			var cy := CylinderMesh.new(); cy.top_radius = 0.06; cy.bottom_radius = 0.06; cy.height = 1.1
			p.mesh = cy
			spd = 48.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = 2.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = from
	p.look_at(from + dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT)
	if s.kind == "shot": p.rotate_object_local(Vector3.RIGHT, PI / 2)
	if s.kind == "wave": p.rotate_object_local(Vector3.FORWARD, randf_range(-0.35, 0.35))
	var life := 0.0
	var hit := {}
	var cb := func(dt: float) -> bool:
		life += dt
		p.global_position += dir * spd * dt
		for f in alive_foes():
			if hit.has(f): continue
			if p.global_position.distance_to(f.center()) < f.size * 0.9 + (0.9 if big else 0.4):
				hit[f] = true
				Fx.burst(p.global_position, col, 1.2 if big else 0.7)
				_deal(r, f, s, act, dir)
				if act: _act_area(r, s, f.global_position)
				if s.kind != "wave" or not big:
					return false
		return life < 1.1
	_moving.append([p, cb])

var _moving: Array = []
func _physics_process(delta: float) -> void:
	if frozen: return
	for i in range(_moving.size() - 1, -1, -1):
		var e: Array = _moving[i]
		if not is_instance_valid(e[0]) or not e[1].call(delta):
			if is_instance_valid(e[0]): e[0].queue_free()
			_moving.remove_at(i)

# スタイルアクションは当たった場所の周り（半径5m）の敵すべてに効く
func _act_area(r: Ren, s: Dictionary, at: Vector3) -> void:
	var stops := Styles.stops(r.style)
	var names := []
	for f in alive_foes():
		if f.global_position.distance_to(at) < 5.0 + f.size:
			for n in f.try_stop(stops):
				if not n in names: names.append(n)
	if names.size() > 0:
		print("[stop] %s by %s at %.1f" % [names, r.style, _t])
		var txt := "＋".join(names.map(func(n): return Foe.GNAME[n]))
		hud.big_word(("まとめて止めた！" if names.size() > 1 else {"barrier": "バリアブレイク！", "chant": "詠唱を止めた！", "charge": "突進を止めた！", "regen": "再生を止めた！"}[names[0]]), txt)
		HitFeel.hit("crit", [r.body])
		r.add_ovl(0.12 * names.size())

func _deal(r: Ren, f: Foe, s: Dictionary, act: bool, dir: Vector3) -> void:
	var p := Styles.passive(r.style)
	var v: float = s.dmg * (p.mag if s.get("mag", false) else p.phys) * randf_range(0.92, 1.08)
	if act and r.state == "act":
		# ろく当たり判定がないアクション（盾受けなど）もここで止める
		var stops := Styles.stops(r.style)
		var names: Array = f.try_stop(stops)
		if names.size() > 0:
			print("[stop2] %s by %s at %.1f" % [names, r.style, _t])
			hud.big_word("まとめて止めた！" if names.size() > 1 else {"barrier": "バリアブレイク！", "chant": "詠唱を止めた！", "charge": "突進を止めた！", "regen": "再生を止めた！"}[names[0]], "＋".join(names.map(func(n): return Foe.GNAME[n])))
			HitFeel.hit("crit", [r.body])
			r.add_ovl(0.12 * names.size())
	var got := f.hurt(v, dir, s.get("push", 0.0))
	if got < 0.0:
		Fx.number(f.center(), "はじかれた", Color(0.6, 0.9, 1.0), 56)
		Fx.sparks(f.center(), Color(0.6, 0.9, 1.0), 6)
		return
	Fx.number(f.center(), str(int(got)), Color(1, 0.86, 0.45) if got > 60 else Color(1, 0.97, 0.9), 72 if got > 60 else 60)
	Fx.sparks(f.center(), s.get("col", Color(1, 0.9, 0.6)), 8)
	HitFeel.hit("heavy" if s.get("big", false) or got > 60 else "light", [f, r.body])
	r.add_ovl(0.006)
	if s.has("heal"):
		r.heal(s.heal)
		Fx.number(r.global_position + Vector3(0, 2.0, 0), "+%d" % s.heal, Color(0.55, 1.0, 0.65), 44)
	if r.ovl_t > 0.0:
		r.add_mystic(0.02)

# ---------- 敵の攻撃
func telegraph(f: Foe, _t2: float) -> void:
	f.label.text = "！"
	f.label.modulate = Color(1, 0.3, 0.35)
	get_tree().create_timer(0.7).timeout.connect(func(): if is_instance_valid(f) and f.label.text == "！": f.label.text = "")

func check_just(r: Ren) -> void:
	for f in alive_foes():
		var dist: float = f.global_position.distance_to(r.global_position)
		var just := false
		if f.state == "windup" and dist < f.d.reach + 2.4 and 0.86 - f.st_t < r.just_t + 0.08: just = true
		if f.state == "strike" and dist < f.d.reach + 2.4 and f.st_t < 0.16: just = true
		if f.state == "charge" and dist < f.size + 3.0: just = true
		if f.state == "charge_wind" and f.st_t > 1.1 - r.just_t - 0.05 and dist < 8.0: just = true
		if just:
			r.on_just()
			hud.big_word("ジャスト！", "OVLゲージ＋")
			HitFeel.hit("perfect", [r.body])
			return

func foe_hits_player(f: Foe, dmg: float, mag: bool) -> void:
	ren.take_hit(dmg, f, mag)

var dmg_taken := 0.0
var hits_taken := 0
func on_player_damaged(r: Ren, dmg: float) -> void:
	dmg_taken += dmg; hits_taken += 1
	Fx.number(r.global_position + Vector3(0, 1.8, 0), str(int(dmg)), Color(1, 0.45, 0.45), 54)
	HitFeel.hit("heavy", [r.body])

func chant_blast(f: Foe) -> void:
	Fx.pillar(f.global_position, Foe.GCOL.chant, 7.0, 7.0, 0.8)
	Fx.ring(f.global_position, Foe.GCOL.chant, 14.0, 0.5)
	if ren.global_position.distance_to(f.global_position) < 7.5:
		ren.take_hit(110.0, f, true)
	hud.notify("特殊詠唱が完成した！", Foe.GCOL.chant)

func notify_gimmick(f: Foe, g: String) -> void:
	var tip: String = {"barrier": "剣の△で壊せる", "chant": "魔法の△で止められる", "charge": "盾の△で受け止められる", "regen": "銃の△で止められる"}[g]
	hud.gimmick(Foe.GNAME[g], tip, Foe.GCOL[g])

func auto_guard(r: Ren, who: String, from: Node3D) -> void:
	print("[guard] %s at %.1f" % [who, _t])
	var m: Dictionary = Styles.MATE[who]
	hud.cutin([[who, m.guard]], 0.8)
	var g := Body.new().setup(m.col, m.col, true)
	add_child(g)
	g.ghost_dress(who, m.col)
	var to := (from.global_position - r.global_position); to.y = 0
	to = to.normalized()
	g.global_position = r.global_position + to * 0.9
	g.rotation.y = atan2(-to.x, -to.z)
	g.play("block")
	Fx.burst(g.global_position + Vector3(0, 1.2, 0), m.col, 1.6)
	Fx.number(r.global_position + Vector3(0, 2.2, 0), "GUARD 0", Color(1, 0.75, 0.8), 64)
	hud.arte("オートガード", true)
	HitFeel.hit("parry", [r.body])
	var tw := g.create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(g.queue_free)

# ---------- スタイル・OVL・秘奥義の演出
func on_style(_k: String, ms: Array) -> void:
	hud.cutin(ms.map(func(m): return [m, Styles.MATE[m].line]), 0.9)
	Fx.burst(ren.global_position + Vector3(0, 1.1, 0), Color(0.95, 0.8, 0.4), 1.5)
	HitFeel.slow_mo(0.35, 0.25)

func on_ovl() -> void:
	print("[ovl] at %.1f" % _t)
	hud.cutin(["raiga", "lilica", "bram", "sierra"].map(func(m): return [m, ""]), 1.2)
	Fx.ring(ren.global_position, Color(1, 0.85, 0.4), 10.0, 0.5)
	Fx.pillar(ren.global_position, Color(1, 0.85, 0.4), 1.5, 6.0, 0.7)
	HitFeel.hit("crit", [ren.body])
	hud.ovl_start()

const MYSTIC := {
	"lilica": {"name": "インディグネイション", "chant": ["天光満る所に我等あり", "黄泉の門開く所に汝あり", "出でよ、神の雷！"], "col": Color(0.85, 0.65, 1.0), "line": ["いくわよ、レン！", "ああ、一緒に！"]},
	"raiga": {"name": "天翔蒼破斬", "chant": ["これが俺たちの", "全力だ！"], "col": Color(1.0, 0.4, 0.45), "line": ["合わせろ、レン！", "いくぞ、ライガ！"]},
	"bram": {"name": "獅吼滅龍閃", "chant": ["僕だって", "前に出る時くらいある！"], "col": Color(0.7, 0.95, 0.55), "line": ["レン君、今です！", "ああ！"]},
	"sierra": {"name": "ブレイジングバレット", "chant": ["狙いは外さないわ", "撃ち抜くわよ！"], "col": Color(0.5, 1.0, 0.9), "line": ["ちょっと本気出すわね", "頼む、シエラ！"]},
}
func start_mystic(r: Ren) -> void:
	r.state = "mystic"
	frozen = true
	print("[mystic] at %.1f" % _t)
	var who: String = ["raiga", "lilica", "bram", "sierra"].pick_random()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mystic="): who = a.split("=")[1]
	var my: Dictionary = MYSTIC[who]
	hud.mystic_title()
	await get_tree().create_timer(0.9).timeout
	hud.cutin([[who, my.line[0]], ["ren", my.line[1]]], 1.3)
	await get_tree().create_timer(1.4).timeout
	var tg := target_for(r) as Foe
	var at: Vector3 = tg.global_position if tg else r.global_position + Vector3(0, 0, -6)
	var circ := Fx.circle(at, my.col, 9.0, 4.0)
	hud.chant_lines(my.chant)
	await get_tree().create_timer(0.85 * my.chant.size() + 0.4).timeout
	hud.mystic_name(my.name, my.col)
	for i in 5:
		Fx.bolt(at + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)), my.col, 16.0)
		Fx.pillar(at, my.col, 3.5, 12.0, 0.6)
		HitFeel.add_trauma(0.6)
		await get_tree().create_timer(0.12).timeout
	Fx.flash_in(0.5, Color(0.95, 0.9, 1.0))
	frozen = false
	for f in alive_foes():
		if f.global_position.distance_to(at) < 9.0:
			var was_barrier: bool = f.barrier
			f.barrier = false
			var got: float = f.hurt(1600.0 if f.d.get("boss", false) else 999.0, Vector3.ZERO)
			if was_barrier: pass
			Fx.number(f.center() + Vector3(0, 0.6, 0), str(int(got)), Color(1, 0.86, 0.4), 120)
	HitFeel.hit("kill", [r.body])
	r.mystic = 0.0
	r.state = "move"
	r.ovl_t = 0.01

# ---------- 自動で遊ぶ（確認用）
var _bot_t := 0.0
var _bot_r1 := 0
func _bot(delta: float) -> void:
	_bot_t -= delta
	var b := {}
	var tg := target_for(ren) as Foe
	if tg:
		var to := tg.global_position - ren.global_position; to.y = 0
		var want := "sword+magic"
		if tg.barrier: want = "sword"
		elif tg.state == "chant": want = "magic"
		elif tg.state in ["charge_wind", "charge"]: want = "shield"
		elif tg.regen_on and "regen" in tg.d.gimmicks: want = "gun"
		if want != ren.style and ren.ovl_t <= 0.0 and _bot_r1 == 0 and _bot_t <= 0.0:
			_bot_r1 = 1; _bot_t = 0.5
			ren._pick.clear()
			for s in want.split("+"):
				if Styles.mate_of(s) in unlocked: ren._pick.append(Styles.mate_of(s))
			if not ren.double_ok and ren._pick.size() > 1: ren._pick = [ren._pick[-1]] if ren.style == "sword" else [ren._pick[0]]
			if not ren._pick.is_empty(): ren._commit()
		_bot_r1 = 0
		var dist := to.length()
		var want_d := 2.0 if not "magic" in ren.style and not "gun" in ren.style else 6.0
		if dist > want_d + 0.8:
			b.move = Vector2(to.x, to.z).normalized() * Vector2(1, 1)
			b.move = _world_to_stick(to.normalized())
		elif tg.state == "windup" and tg.st_t > 0.6 and tg.bot_roll < 0.45:
			b.dodge = true
		elif (tg.barrier or tg.state in ["chant", "charge_wind", "charge"] or (tg.regen_on and "regen" in tg.d.gimmicks)) and ren.style == want:
			b.action = true
		else:
			b.attack = randf() < 0.5
		if ren.ovl >= 1.0 and ren.ovl_t <= 0.0: b.ovl = true
	ren.bot_in = b

func _world_to_stick(d: Vector3) -> Vector2:
	var f := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var r := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	return Vector2(r.dot(d), -f.dot(d))

# ---------- イベント「折れた剣と手」
func _event_raiga() -> void:
	_join_event("raiga", "kneel", "hurt", [["？？？", "……くそ。こんなところで、折れやがって……"],
		["レン", "大丈夫！？ ひどい怪我だ……"],
		["？？？", "来るな。剣が折れた。俺はもう戦えねえ……お前だけでも逃げろ"],
		["レン", "置いていけないよ。俺は戦えないけど……手なら、貸せる"]],
		[["ライガ", "……なんだ、これ。俺の力が、お前の手に流れてく……"],
		["ライガ", "ハッ、面白え。使え、レン！ 俺の剣だ！"],
		["レン", "うん……！ 借りるよ、ライガ！"]], "sword", "剣スタイル解放　R1+↑")

# ---------- イベント「白紙の魔導書」
func _event_lilica() -> void:
	_join_event("lilica", "idle", "normal", [["？？？", "……読めない。何度めくっても、白紙のまま……"],
		["ライガ(霊)", "おい、そこの帽子。ぼーっとしてると食われるぞ"],
		["？？？", "わたしの魔導書、文字が消えちゃったの。これじゃ、何も唱えられない……"],
		["レン", "じゃあ、一緒に読もう。手を貸して"]],
		[["リリカ", "……文字が、戻ってくる。あなたの手を通ると、ちゃんと読める……！"],
		["リリカ", "わたしはリリカ。詠唱なら任せて。……あっちの魔導師の詠唱も、止めてみせる"],
		["レン", "ありがとう、リリカ。行こう！"]], "magic", "魔法スタイル解放　R1+→")

func _join_event(who: String, pose: String, face: String, pre: Array, post: Array, st: String, note: String) -> void:
	print("[event] %s at %.1f" % [who, _t])
	frozen = true
	ren.state = "move"; ren.velocity = Vector3.ZERO
	ren.global_position = Vector3(0, 0, 4.2)
	ren._face(Vector3.FORWARD); ren.body.play("idle")
	var rg := Humanoid.new(); add_child(rg); rg.setup(who)
	if rg.weapon_l: rg.weapon_l.visible = false
	if rg.weapon and who == "raiga": rg.weapon.scale = Vector3(1, 0.45, 1)   # 折れた剣
	elif rg.weapon: rg.weapon.visible = false
	rg.position = Vector3(0.25, 0, 2.5); rg.rotation.y = PI
	rg.play(pose); rg.expr = face
	hud.visible = false
	ev_cam = [Vector3(2.9, 1.2, 3.9), Vector3(0.1, 0.85, 3.2)]
	talk.talk(pre, func() -> void:
			rg.play("idle"); rg.expr = "surprise"
			ren.body.play("cast_hold")
			ev_cam = [Vector3(-2.2, 1.35, 3.4), Vector3(0.15, 1.1, 3.35)]
			var fl := ren.global_position - rg.global_position; fl.y = 0
			var th := _thread(ren.global_position + Vector3(0, 1.32, 0) - fl.normalized() * 0.62, rg.global_position + Vector3(0, 1.05, 0) + fl.normalized() * 0.35)
			var tw := create_tween()
			tw.tween_property(th, "scale:y", 1.0, 0.6)
			tw.tween_callback(func() -> void:
				HitFeel.add_trauma(0.5)
				Fx.flash_in(0.6, Color(1, 0.9, 0.6)))
			tw.tween_interval(0.6)
			tw.tween_callback(func() -> void:
				th.queue_free(); rg.queue_free()
				ren._apply_style(st, [who])   # 仲間の霊がレンの後ろに
				ren.body.play("idle")
				ev_cam = [Vector3(1.8, 1.5, 6.6), Vector3(0, 1.1, 3.6)]
				talk.talk(post, func() -> void:
						unlocked.append(who)
						hud.notify(note, Color(1, 0.85, 0.4))
						ev_cam = []; frozen = false; hud.visible = true
						_next_wave())))

# 金の糸(手と手をつなぐ光)。scale.y を 0→1 にすると伸びる
func _thread(a: Vector3, b: Vector3) -> MeshInstance3D:
	var th := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.022; cm.bottom_radius = 0.022
	cm.height = a.distance_to(b); th.mesh = cm
	var gm := StandardMaterial3D.new(); gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(1, 0.85, 0.4); gm.emission_enabled = true; gm.emission = Color(1, 0.75, 0.3); gm.emission_energy_multiplier = 3.0
	th.material_override = gm; add_child(th)
	th.global_transform = Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5)
	th.rotate_object_local(Vector3.RIGHT, -PI / 2)
	th.scale = Vector3(1, 0.01, 1)
	return th

# ---------- イベント「二人の手を同時に」(ダブルスタイル解放)
func _event_double() -> void:
	print("[event] double at %.1f" % _t)
	frozen = true
	ren.state = "move"; ren.velocity = Vector3.ZERO
	ren._apply_style("fist", [])
	ren.global_position = Vector3(0, 0, 4.2)
	ren._face(Vector3.FORWARD); ren.body.play("idle")
	var pals: Array = []
	for w in [["raiga", -1.5], ["lilica", 1.5]]:
		var h := Humanoid.new(); add_child(h); h.setup(w[0])
		if h.weapon_l: h.weapon_l.visible = false
		if h.weapon and w[0] != "raiga": h.weapon.visible = false
		h.position = Vector3(w[1], 0, 4.9); h.rotation.y = 0.0
		pals.append(h)
	hud.visible = false
	ev_cam = [Vector3(0.4, 1.45, 0.9), Vector3(0, 1.15, 4.5)]
	talk.talk([["レン", "(剣か、魔法か……片方の手を離したら、もう片方が届かない……)"],
		["ライガ", "迷うな、レン。手は二本あるだろうが"],
		["リリカ", "わたしの手も、離さないで。……両方、つかんで"],
		["レン", "……うん。二人とも、来て！"]], func() -> void:
			for h in pals: h.expr = "smile"
			var ths: Array = []
			for h in pals:
				var side: float = signf(h.position.x)
				ths.append(_thread(ren.global_position + Vector3(0.45 * side, 1.0, 0), h.global_position + Vector3(-0.4 * side, 1.0, 0)))
			ev_cam = [Vector3(0, 1.2, 1.7), Vector3(0, 1.05, 4.6)]
			var tw := create_tween().set_parallel(true)
			for th in ths: tw.tween_property(th, "scale:y", 1.0, 0.7)
			tw.chain().tween_callback(func() -> void:
				HitFeel.add_trauma(0.7)
				Fx.flash_in(0.8, Color(1, 0.9, 0.6)))
			tw.chain().tween_interval(0.7)
			tw.chain().tween_callback(func() -> void:
				for th in ths: th.queue_free()
				for h in pals: h.queue_free()
				ren._apply_style(Styles.key("sword", "magic"), ["raiga", "lilica"])
				ev_cam = [Vector3(2.2, 1.5, 6.8), Vector3(0, 1.1, 3.6)]
				talk.talk([["リリカ", "剣に、言葉が乗ってる……！ 二人分の力が、ひとつに"],
					["ライガ", "ハッ、まとめてぶった斬れ！"],
					["レン", "行くよ、二人とも！"]], func() -> void:
						ren.double_ok = true
						hud.notify("ダブルスタイル解放　R1を押したまま↑と→、離して発動", Color(1, 0.85, 0.4))
						ev_cam = []; frozen = false; hud.visible = true
						_next_wave())))
