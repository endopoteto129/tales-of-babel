# バトル体験版の本体：舞台、カメラ、敵の波、当たり判定、演出
extends Node3D

const WAVES := [
	{"foes": ["wolf", "wolf"], "title": "素手と、借りる力", "hint": "素手は弱いパンチだけ。十字キーを押すと、すぐ仲間の力に切り替わる"},
	{"foes": ["soldier", "wolf"], "title": "バリア", "hint": "赤いバリアには攻撃が通らない。剣スタイル(↑)の△で壊せる"},
	{"foes": ["mage", "wolf", "wolf"], "title": "特殊詠唱", "hint": "紫の魔法陣は特殊詠唱。完成すると避けられない。魔法スタイル(→)の△で止めよう"},
	{"foes": ["boar"], "title": "呪い", "hint": "緑の糸は魂を削る呪い。盾スタイル(↓)の△で断ち切れる。ギリギリで避けたら□で仲間と反撃"},
	{"foes": ["treant", "wolf"], "title": "リジェネ", "hint": "青緑の光はリジェネ。銃スタイル(←)の△で止める。銃は撃つたびにHPが回復"},
	{"foes": ["boss"], "title": "異界の守護獣", "hint": "HPバーの下の球の数だけ看破するとダウン。OVL(L3+R3)中の△は全部まとめて看破", "ovl": 0.6},
]
# 1章の試作：素手の戦い → 「折れた剣と手」(ライガ加入) → 剣で押し返す
const STORY_WAVES := [
	{"foes": ["wolf"], "title": "裂け目から来たもの", "hint": "今のレンは素手。□で殴り、×で避けよう", "hp_k": 0.14, "atk_k": 0.6},
	{"foes": ["soldier", "wolf"], "title": "剣で押し返す", "hint": "↑でライガの剣を借りる。剣の△でバリアを壊せ", "atk_k": 0.68},
	{"foes": ["wolf", "wolf", "wolf"], "title": "森の群れ", "hint": "囲まれる前に動こう。ジャスト回避の後の□で、ライガと同時に反撃できる", "hp_k": 0.95, "atk_k": 0.6},
	{"foes": ["mage", "wolf"], "title": "詠唱を止めろ", "hint": "紫の魔法陣は特殊詠唱。→でリリカの魔法を借り、△で止めよう", "hp_k": 0.85, "atk_k": 0.72},
	{"foes": ["soldier", "mage"], "title": "剣と魔法を切り替えろ", "hint": "バリアは剣(↑)の△、詠唱は魔法(→)の△。相手に合わせて借りる力を替えよう", "hp_k": 0.85, "atk_k": 0.58},
	{"foes": ["shadow"], "title": "砦の影", "hint": "HPバーの下の球の数だけ看破するとダウン。剣と魔法を切り替えて崩そう", "hp_k": 0.42, "atk_k": 0.5},
]
var story := false
signal to_forest(part: int)      # 1章: 村はずれの戦いの後(0)と、森の群れの後(1)に森を歩く
var _resumed := false            # 森から戻ってきた戦い(確認用の引数を見ない)
var enter := ""                  # "lilica" = 砦に着いた場面から始める
var unlocked: Array = ["raiga", "lilica", "bram", "sierra"]
var ev_cam: Array = []          # イベント中のカメラ [位置, 注視点]
var talk: TalkBox
var ren: Ren
var hud: Hud
var chat: ShortChat
var cam: Camera3D
var cam_yaw := 0.0
var cam_pitch := -0.17
var cam_dist := 3.7
const CAM_SIDE := 0.46      # 敵とレンが一直線に重ならないよう、少し斜め後ろから写す(ラジアン)
var _side := 1.0
var _lift := 0.0
var _edge := 0.0
var _idle := false
var _idle_t := 0.0
var _aim := Vector3.ZERO
var _cam_extra := 0.0
var _zoom := 0.0
var _zoom_to := 0.0
var _zoom_t := 0.0
func zoom(k: float, sec: float) -> void:
	_zoom_to = k; _zoom_t = sec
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
var _died := false
var _mouse_drag := false
var _shots: Array = []
var _t := 0.0
var _shot_mode := false
var _snap := {}          # --snap：出来事ごとに最初の2回だけ写真を撮る(確認用)
var _snap_on := false
var _snapping := 0
var _nostop := false     # --nostop：ボットが看破しない(確認用)

func _ready() -> void:
	Fx.root = self; process_priority = 10   # レンと敵が動いた後にカメラを合わせる
	_inputs()
	if "--story" in OS.get_cmdline_user_args(): story = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wave=") and enter == "" and not _resumed: wave = int(a.split("=")[1]) - 1
	for a in ["raiga", "lilica", "end"]:
		if "--event=" + a in OS.get_cmdline_user_args() and a != "raiga" and not _resumed: wave = 3
	_world()
	cam = Camera3D.new()
	cam.fov = 58.0
	add_child(cam)
	HitFeel.camera = cam
	HitFeel.base_fov = 58.0
	ren = Ren.new().setup(self)
	add_child(ren)
	for w in Ally.D:   # 作るのは重いので、戦いの前に作っておく
		if w in unlocked or not story: allies[w] = Ally.new().setup(self, w); add_child(allies[w])
	ren.style_changed.connect(func(_k, _m): _sync_allies())
	if not story or wave == 0 and not _resumed: Items.refill()
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	chat = ShortChat.new().setup(self)
	add_child(chat)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pitch="): cam_pitch = float(a.split("=")[1])
		if a == "--autoplay": autoplay = true
		if a == "--guard": force_guard = true
		if a == "--snap": _snap_on = true
		if a == "--nostop": _nostop = true
		if a.begins_with("--shots="): _shots = Array(a.split("=")[1].split(",")).map(func(s): return float(s)); _shot_mode = true
		if a.begins_with("--quit="):
			get_tree().create_timer(float(a.split("=")[1]), true, false, false).timeout.connect(get_tree().quit)
	ren.bot = autoplay
	for a in OS.get_cmdline_user_args():   # 確認用: 攻撃せずに立つ。--idle=raiga,lilica でつないだまま、1.5秒ごとに回避する
		if a.begins_with("--idle"):
			_idle = true
			if "--edge" in OS.get_cmdline_user_args(): get_tree().create_timer(2.0, false).timeout.connect(func() -> void: ren.global_position = Vector3(3, 0, 15))   # 舞台の端のカメラを見る
			var ms := Array(a.trim_prefix("--idle").trim_prefix("=").split(",", false))
			get_tree().create_timer(0.3, false).timeout.connect(func():
				if ms.size() > 0: ren._apply_style(Styles.key(Styles.MATE[ms[0]].style, Styles.MATE[ms[1]].style if ms.size() > 1 else ""), ms))
	talk = TalkBox.new(); talk.auto = autoplay; add_child(talk)
	if story:
		unlocked = [] if wave < 1 else (["raiga"] if wave < 3 and enter == "" or enter == "lilica" else ["raiga", "lilica"])   # 確認用に途中の波から始めた時
		ren.double_ok = false; ren.ovl_ok = false
	ren.global_position = Vector3(0, 0, 6)
	cam_yaw = CAM_SIDE
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--look="): _look(a.split("=")[1]); return
	if enter == "lilica":
		_event_lilica.call_deferred(); return
	if _resumed:
		_start_wave(); return
	if "--event=end" in OS.get_cmdline_user_args():   # 確認用：1章の結びから
		story = true; wave = 6
		_ending.call_deferred()
		return
	if "--event=lilica" in OS.get_cmdline_user_args():   # 確認用：リリカの場面から
		story = true; wave = 2; unlocked = ["raiga"]
		_event_lilica.call_deferred()
		return
	if "--event=raiga" in OS.get_cmdline_user_args():   # 確認用：ライガの場面から
		story = true; wave = 0
		_event_raiga.call_deferred()
		return
	if "--event=double" in OS.get_cmdline_user_args():   # 確認用：ダブル解放の場面から
		story = true; wave = 2; unlocked = ["raiga", "lilica"]
		_event_double.call_deferred()
		return
	_start_wave()

var _result := false   # 体験版の結果を出している

static func _inputs() -> void:
	var add := func(n: String, keys: Array, pads: Array, mouse := []):
		if InputMap.has_action(n): return
		InputMap.add_action(n, 0.2)
		for k in keys:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(n, e)
		for p in pads:
			var e := InputEventJoypadButton.new(); e.button_index = p; e.device = -1; InputMap.action_add_event(n, e)
		for m in mouse:
			var e := InputEventMouseButton.new(); e.button_index = m; InputMap.action_add_event(n, e)
	add.call("attack", [KEY_J], [JOY_BUTTON_X], [MOUSE_BUTTON_LEFT])
	add.call("action", [KEY_I], [JOY_BUTTON_Y])
	add.call("dodge", [KEY_K, KEY_SPACE], [JOY_BUTTON_A])
	add.call("item", [KEY_R], [JOY_BUTTON_B])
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
		var j := InputEventJoypadMotion.new(); j.axis = p[2]; j.axis_value = p[3]; j.device = -1; InputMap.action_add_event(p[0], j)

# ---------- 舞台：紺の夜空と金色の雲、崩れた石柱の輪
func _look(spec: String) -> void:   # 確認用：--look=x,y,z,見る先x,y,z;... の写真を撮って終わる
	set_process(false); hud.visible = false
	DirAccess.make_dir_recursive_absolute("/tmp/hand_shots")
	var i := 0
	for v in spec.split(";"):
		var f := v.split_floats(",")
		cam.look_at_from_position(Vector3(f[0], f[1], f[2]), Vector3(f[3], f[4], f[5]))
		for k in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/hand_shots/look_%d.jpg" % i, 0.9); i += 1
	get_tree().quit()

func _world() -> void:
	Fx.leafy = false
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
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 32.0
	add_child(sun)
	if story and wave < 3 and enter == "":
		_glade(env, sm, sun); return
	var g := MeshInstance3D.new()
	var pm := CylinderMesh.new(); pm.top_radius = 34.0; pm.bottom_radius = 34.0; pm.height = 0.02; pm.radial_segments = 64
	g.mesh = pm
	var gm := ShaderMaterial.new(); gm.shader = preload("res://shaders/hand_ground.gdshader")
	g.material_override = gm; g.position.y = -0.01
	add_child(g)
	# 神殿の跡(柱、アーチ、草花)と、台地の下の雲の海、紺の山なみ
	var t0 := Time.get_ticks_msec()
	var kit := preload("res://scripts/village_kit.gd").new()
	kit.ruins(self, story)
	if story:
		var ring := func(deg: float, r: float) -> Vector3: return Vector3(sin(deg_to_rad(deg)) * r, 0, -cos(deg_to_rad(deg)) * r)
		var fl := FortLife.new(); fl.name = "FortLife"; add_child(fl)
		fl.setup([[-30.0, 5.4], [0.0, 6.0], [58.0, 5.2], [120.0, 5.4], [182.0, 5.6], [240.0, 5.2], [298.0, 5.0]].map(func(q): return [ring.call(q[0], 18.6), -deg_to_rad(q[0]), q[1]]), [ring.call(-15.0, 17.6), ring.call(29.0, 17.6), ring.call(152.0, 17.6), ring.call(212.0, 17.6), ring.call(268.0, 17.6)])
	kit.hills(self, [[230.0, 14.0, 34.0, Color(0.30, 0.24, 0.44), 4.0], [180.0, 6.0, 26.0, Color(0.20, 0.17, 0.35), 5.0]], Color(0.70, 0.45, 0.48), -40.0)
	kit.cloud_sea(self, Vector3(-0.55, 0.12, -0.83))
	print("[stage] built in %d ms" % (Time.get_ticks_msec() - t0))
	# 台地のふち: 外は崖になって落ちる
	var rim := MeshInstance3D.new(); var rc := CylinderMesh.new(); rc.top_radius = 34.0; rc.bottom_radius = 30.0; rc.height = 30.0; rc.radial_segments = 40
	rim.mesh = rc; rim.material_override = _toon_mat(Color(0.33, 0.27, 0.33)); add_child(rim)
	rim.position.y = -15.02

# 1章の前半の舞台: 森の中の開けた場所。空は裂け目の後の赤紫のまま、木もれ日だけが金色
func _glade(env: Environment, sm: ShaderMaterial, sun: DirectionalLight3D) -> void:
	preload("res://scripts/forest.gd").mood(env, sm, sun)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(110, 110); g.mesh = pm
	var gm := ShaderMaterial.new(); gm.shader = preload("res://shaders/hand_ground.gdshader")
	gm.set_shader_parameter("plaza_r", -20.0); gm.set_shader_parameter("gold_k", 0.0); gm.set_shader_parameter("path_k", 1.0); gm.set_shader_parameter("path_w", 2.4)
	gm.set_shader_parameter("grass_a", Color(0.20, 0.28, 0.15)); gm.set_shader_parameter("grass_b", Color(0.38, 0.44, 0.20))
	g.material_override = gm; add_child(g)
	var t0 := Time.get_ticks_msec()
	preload("res://scripts/village_kit.gd").new().glade(self)
	_glade_life.call_deferred()
	print("[stage] glade built in %d ms" % (Time.get_ticks_msec() - t0))

# 空き地のはしの小鳥。近づくか、戦いの音がすると飛び立つ
func _glade_life() -> void:
	Fx.leafy = true
	for q in [Vector3(-6.5, 0, -8.5), Vector3(7.5, 0, -7.0), Vector3(5.0, 0, 9.0)]:
		var at := []
		for i in 5: at.append(q + Vector3(cos(i * 2.1) * (0.5 + 0.22 * i), 0, sin(i * 2.1) * (0.5 + 0.22 * i)))
		var b := Birds.new(); add_child(b); b.setup(at, ren); b.shy = 1.2 + randf() * 2.5; _birds.append(b)
var _birds: Array = []

var _locked_t := -9.0
func locked_note() -> void:   # まだ仲間になっていない方向を押した時
	if not story or frozen or _t - _locked_t < 2.5: return
	_locked_t = _t
	hud.notify("まだ、手を握っていない", Color(0.86, 0.86, 0.95))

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

# ---------- 波
var allies := {}          # 仲間 -> Ally。憑依していない間だけ戦場に出る
var _fight := false
func _sync_allies() -> void:
	for w in unlocked:
		if not allies.has(w): allies[w] = Ally.new().setup(self, w); add_child(allies[w])
		var a: Ally = allies[w]
		if w in ren.mates: a.go_in()
		elif _fight and not "--solo" in OS.get_cmdline_user_args(): a.go_out()
func _recall(quick: bool) -> void:   # 戦いの外では、全員レンの手へ戻る
	_fight = false
	for a: Ally in allies.values(): a.go_in(quick)

func _start_wave() -> void:
	Items.mark(); _recall(true)
	ren.cheer_off(); ev_cam = []
	_wave_clear = false
	lock = null
	for f in foes:
		if is_instance_valid(f): f.queue_free()
	foes.clear()
	var w: Dictionary = _waves()[wave]
	if w.foes[0] in ["shadow", "boss"]: sky_mood(0.0)   # やり直した時に赤い空のままにしない
	var n: int = w.foes.size()
	for i in n:
		var f := Foe.new()
		add_child(f)
		f.setup(self, w.foes[i])
		if w.has("hp_k"): f.max_hp *= w.hp_k; f.hp = f.max_hp
		if "--frail" in OS.get_cmdline_user_args(): f.max_hp *= 0.08; f.hp = f.max_hp   # 確認用: すぐ倒れる
		if story and f.d.has("stops"): f.chant_len = 9.0   # 1章は一人ずつしか憑依できない。△を二回使って両方止められる長さ
		if w.has("atk_k"): f.d = f.d.duplicate(); f.d.atk = f.d.atk * w.atk_k; f.power = w.atk_k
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
	for a in OS.get_cmdline_user_args(): if a.begins_with("--ovl="): ren.ovl = float(a.split("=")[1])   # 確認用
	for a in OS.get_cmdline_user_args(): if a.begins_with("--hp="): get_tree().create_timer(1.0, false).timeout.connect(func() -> void: ren.hp = Ren.MAX_HP * float(a.split("=")[1]))
	ren.hp = Ren.MAX_HP
	if w.foes[0] == "shadow" and not _intro_done:   # やり直しの時は見せない
		_intro_done = true
		Bgm.play("", 0.0, 0.6)
		await _shadow_intro(foes[0])
	Bgm.play("boss" if w.foes[0] in ["shadow", "boss"] else "battle")
	if story: hud.story_banner(w.title, w.hint)
	else: hud.wave_banner(wave + 1, _waves().size(), w.title, w.hint)
	hud.show_help()
	chat.wave_start()
	_fight = true; _sync_allies()

# 章ボスの登場：地面の影から立ち上がり、目が光る
var _intro_done := false
func _shadow_intro(f: Foe) -> void:
	frozen = true; hud.visible = false
	ren.state = "move"; ren.velocity = Vector3.ZERO
	ren.global_position = Vector3(0, 0, 4.0); ren._face(Vector3.FORWARD); ren.body.play("idle")
	var at := f.global_position
	f.rotation.y = PI
	f.body.position.y = -3.9
	f.body.play("idle")
	ev_cam = [at + Vector3(2.3, 0.7, 5.4), at + Vector3(0, 1.3, 0)]
	_log("[boss_in] at %.1f" % _t)
	Fx.circle(at, Foe.GCOL.barrier, 3.4, 2.2)
	HitFeel.add_trauma(0.35)
	var tw := create_tween()
	tw.tween_property(f.body, "position:y", 0.0, 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(k: float): ev_cam[1] = at + Vector3(0, k, 0), 1.0, 2.2, 1.3)
	await get_tree().create_timer(1.5, false).timeout
	ev_cam = [at + Vector3(-1.5, 2.3, 2.9), at + Vector3(0.1, 2.75, 0)]
	_log("[boss_face] at %.1f" % _t)
	Fx.ring(at, Foe.GCOL.barrier, 7.0, 0.6)
	HitFeel.add_trauma(0.6)
	await get_tree().create_timer(1.1, false).timeout
	ev_cam = []; frozen = false; hud.visible = true

# 後半戦の始まり: 膝をつきかけた影が、空ごと赤く染めて立ち上がる
func shadow_rage(f: Foe) -> void:
	frozen = true; hud.visible = false; HitFeel.end_slow()
	_log("[boss_rage] at %.1f" % _t)
	for e in _moving:
		if is_instance_valid(e[0]): e[0].queue_free()
	_moving.clear()
	ren.state = "move"; ren.velocity = Vector3.ZERO; ren.body.play("idle")
	var at := f.global_position; var fw: Vector3 = ren.global_position - at; fw.y = 0; fw = fw.normalized() if fw.length() > 0.2 else Vector3.BACK
	var side := fw.cross(Vector3.UP)
	if fw.length() > 0.0 and ren.global_position.distance_to(at) < 7.0: ren.global_position = (at + fw * 7.0).limit_length(16.0)
	f.look_at(at + fw); f.set_hitstop(false)
	var bz := 1.0 if f.body else 1.75   # 四つ足の大きな獣は、離れて写す
	if f.body: f.body.play("ual1/Crouch_Idle")
	else: f._play("hurt")
	Se.play("down", -4.0, 0.7)
	ev_cam = [at + (fw * 4.4 + side * 1.7) * bz + Vector3(0, 0.7, 0), at + Vector3(0, 1.4 * bz, 0)]
	Bgm.play("", 0.0, 0.5)
	await get_tree().create_timer(0.9, false).timeout
	if not is_instance_valid(f): return
	Se.play("hand_roar", -1.0, 0.8); Se.play("rift_crack", -4.0)
	f.rage_glow(); f._play("cast"); HitFeel.add_trauma(1.0)
	Fx.ring(at, Color(1.0, 0.25, 0.36), 12.0, 0.7); Fx.ring(at, Foe.GCOL.chant, 7.0, 0.5); Fx.dust(at, 2.0)
	create_tween().tween_method(sky_mood, 0.0, 1.0, 0.7)
	ev_cam = [at + (fw * 3.5 - side * 1.3) * bz + Vector3(0, 0.8, 0), at + Vector3(0, 2.3, 0)]
	create_tween().tween_method(func(k: float) -> void: if not ev_cam.is_empty(): ev_cam[0] = at + (fw * k - side * 1.3) * bz + Vector3(0, 0.8, 0), 3.5, 4.6, 1.2)
	await get_tree().create_timer(1.3, false).timeout
	if not is_instance_valid(f): return
	f._play("idle"); ev_cam = []; frozen = false; hud.visible = true
	Bgm.play("boss", -4.0, 0.3)
	chat.say("rage")

# 砦の空: 0=夕暮れ、1=赤黒い後半戦
func sky_mood(k: float) -> void:
	var env: Environment = (find_children("*", "WorldEnvironment", false, false)[0] as WorldEnvironment).environment
	var sm := env.sky.sky_material as ShaderMaterial
	sm.set_shader_parameter("cloud_lit", Color(0.98, 0.88, 0.70).lerp(Color(0.86, 0.34, 0.40), k))
	sm.set_shader_parameter("cloud_dark", Color(0.30, 0.22, 0.42).lerp(Color(0.24, 0.08, 0.22), k))
	sm.set_shader_parameter("hor_col", Color(0.95, 0.62, 0.36).lerp(Color(0.86, 0.22, 0.26), k))
	sm.set_shader_parameter("mid_col", Color(0.22, 0.17, 0.36).lerp(Color(0.24, 0.07, 0.20), k))
	env.fog_light_color = Color(0.30, 0.24, 0.38).lerp(Color(0.36, 0.14, 0.24), k)

func on_foe_dead(f: Foe) -> void:
	if lock == f:
		lock = _next_lock(f)
		if lock: _log("[lock] next %s at %.1f" % [lock.kind, _t])
	ren.add_ovl(0.08)
	if foes.all(func(x): return x == f or not is_instance_valid(x) or not x.alive()):
		_wave_clear = true; _recall(false)
		print("[wave] taken %d hits %d dmg" % [hits_taken, int(dmg_taken)]); print("[wave] clear %d at %.1f hp=%d" % [wave + 1, _t, ren.hp])
		HitFeel.hit("kill", [])
		var rest := 3.1
		if story and wave == _waves().size() - 1: rest = 2.9
		else: get_tree().create_timer(0.75).timeout.connect(_cheer)
		if story and wave == 0:
			get_tree().create_timer(rest - 0.4).timeout.connect(ren.cheer_off)   # 次の場面の前に手を下ろす
			get_tree().create_timer(rest).timeout.connect(_event_raiga)
		elif story and wave in [1, 2]:
			get_tree().create_timer(rest).timeout.connect(func() -> void: to_forest.emit(wave - 1))
		else:
			get_tree().create_timer(rest).timeout.connect(_next_wave)
		hud.notify("勝利" if story else "WAVE CLEAR", Color(1, 0.85, 0.4))
		chat.say("clear")

# 勝った時: レンがカメラへ向き直って笑い、つながっている仲間と並ぶ
func _cheer() -> void:
	if ren.state == "down" or not _wave_clear: return
	var last: bool = wave == _waves().size() - 1
	if last: ren.gather()
	ren.cheer()
	if last: hud.quiet(true)
	var from := cam.global_position; var at := ren.global_position
	var d := from - at; d.y = 0; d = d.normalized(); var side := d.cross(Vector3.UP)
	var off := -side * 0.34 * _side * (1.0 if ren.mates.size() == 1 else 0.0)
	var to := at + d * (3.3 if last else 2.0) + side * (0.0 if last else 0.32) + Vector3(0, 1.45, 0); var a0 := from - cam.global_basis.z * from.distance_to(at + Vector3(0, 1.3, 0)); var a1 := at + (side * -0.85 + Vector3(0, 1.18, 0) if last else off + Vector3(0, 1.26, 0))
	ren.spirits_home()   # 同時攻撃で敵のそばにいた仲間も、レンの隣へ戻す
	for g: Body in ren._spirits + _guards.values():   # 寄っていく途中に仲間が立っていたら、回りこまずに切り替える
		var q := Geometry3D.get_closest_point_to_segment(g.global_position + Vector3(0, 1.3, 0), from, to)
		if g.visible and q.distance_to(g.global_position + Vector3(0, 1.3, 0)) < 1.0:
			from = to + d * 1.1 + Vector3(0, 0.12, 0); a0 = a1; break
	create_tween().tween_method(func(k: float) -> void: if _wave_clear: ev_cam = [from.lerp(to, k) + d * -0.10 * k, a0.lerp(a1, k)], 0.0, 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func _waves() -> Array:
	return STORY_WAVES if story else WAVES

func _next_wave() -> void:
	wave += 1
	if wave >= _waves().size():
		if not story: Bgm.play("victory", -5.0, 0.3, true)
		if story:
			_ending()
		else:
			hud.finish(_t - _begun, hits_taken, stop_n)
			await get_tree().create_timer(1.0).timeout
			_result = true
		return
	_start_wave()

func on_player_down() -> void:
	Se.play("down", -4.0)
	print("[down] wave %d at %.1f" % [wave + 1, _t])
	chat.hush(); _fallen()

# 倒れたレンに、つながっている仲間が手を差し出す。手を取って、同じ戦いの始めから立ち直る
const FALLEN := {"raiga": "立て、レン。……ほら、手ぇ貸してやる", "lilica": "まだ終わってないわ。ほら、掴まって", "bram": "大丈夫。僕が引っぱり上げます！", "sierra": "脈はある。……立てるわね、レン君？", "ren": "まだ……だ。この手は、まだ伸ばせる"}
func _fallen() -> void:
	await get_tree().create_timer(0.9).timeout
	if ren.state != "down": return
	frozen = true; lock = null; _recall(true); Items.rewind()
	for e in _moving: if is_instance_valid(e[0]): e[0].queue_free()
	_moving.clear()
	for f in foes: if is_instance_valid(f): f.clear_marks(); f.visible = false   # 二人だけの場面にする
	var who: String = ren.mates[0] if ren.mates.size() > 0 else ("raiga" if "raiga" in unlocked else "ren")
	var at := ren.global_position; var fw := -ren.body.global_basis.z; var sd := fw.cross(Vector3.UP)
	for g: Body in ren._spirits: g.visible = false
	ren.put_away()
	var g: Body = null
	if who != "ren":
		g = Ren.make_spirit(who, Styles.MATE[who].col); add_child(g)
		g.global_position = at + sd * 0.78 - fw * 0.62; g.look_at(Vector3(at.x, 0, at.z) - fw * 0.75); g.set_fade(0.0)
		g.play("ual1/Crouch_Idle", 0.7, 0.0); g.hum.act("smile", null, 0.10, -0.42, -0.15); g.hum.gest("reach", g.global_position + Vector3(0, 0.72, 0) - g.global_basis.z * 0.62); g.hum._look.hands["Right"].palm = 0.7
		for q in g.hand_r.get_children(): if q is Node3D: q.visible = false   # 剣は置いて、空の手を出す
		create_tween().tween_method(g.set_fade, 0.0, 1.0, 0.5)
	ev_cam = [at - sd * 1.0 - fw * 2.35 + Vector3(0, 0.80, 0), at + sd * 0.38 - fw * 0.5 + Vector3(0, 0.42, 0)]
	var c0: Vector3 = ev_cam[0]
	create_tween().tween_method(func(k: float) -> void: if not ev_cam.is_empty(): ev_cam[0] = c0 + sd * 0.35 * k, 0.0, 1.0, 3.2)
	hud.quiet(true); hud.chat_show(who, FALLEN[who])
	await get_tree().create_timer(3.0).timeout
	Se.play("link", -4.0)
	var w := Fx.wipe_in(self)
	await get_tree().create_timer(0.5).timeout
	if g: g.queue_free()
	hud.chat_hide(); hud.quiet(false); frozen = false
	ren.take_out(); ren.state = "move"; ren.hp = Ren.MAX_HP; ren.global_position = Vector3(0, 0, 6); ren.body.play("idle", 1.0, 0.0)
	_start_wave(); Fx.wipe_out(w)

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
	if _result and e.is_action_pressed("ui_accept"):   # 体験版の結果: 決定でタイトルへ
		_result = false; get_viewport().set_input_as_handled(); Se.play("confirm", -7.0); finished.emit(); return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT:
		_mouse_drag = e.pressed
	if e is InputEventMouseMotion and _mouse_drag:
		cam_yaw -= e.relative.x * 0.006
		cam_pitch = clampf(cam_pitch - e.relative.y * 0.004, -0.9, 0.15)

func _process(delta: float) -> void:
	_t += delta
	var stp := maxi(1, ceili(minf(delta, 0.1) * 60.0 - 0.05))   # 重い時も、速い弾が敵をすり抜けないように細かく進める
	for i in stp: _tick(minf(delta, 0.1) / stp)
	# 確認用の撮影：撮る直前だけ描く（--fixed-fps と一緒に使う。GPUパーティクルを足したら外すこと）
	if _shot_mode or _snap_on:
		# 写真を撮る直前だけ描く(--fixed-fps での確認専用)
		RenderingServer.render_loop_enabled = _snapping > 0 or (not _shots.is_empty() and _shots[0] - _t < 0.25)
	if not _shots.is_empty() and _t >= _shots[0]:
		_shots.pop_front()
		var img := get_viewport().get_texture().get_image()
		img.save_jpg("/tmp/hand_shots/shot_%05.1f.jpg" % _t, 0.85)
	if autoplay and lock == null and "--lock" in OS.get_cmdline_user_args(): _toggle_lock()
	if _idle:
		if ren.state == "move": _idle_t += delta
		ren.bot_in = {"dodge": _idle_t > 1.5, "move": Vector2(1, 0) if _idle_t > 1.4 else Vector2.ZERO}
		if ren.state == "dodge" and _idle_t > 1.5: _idle_t = 0.0; var p := ren.global_position; get_tree().create_timer(0.45, false).timeout.connect(func(): _log("[dodge] %.2f m" % p.distance_to(ren.global_position)))
	elif autoplay: _bot(delta)
	if _t > 2.4 and "--die" in OS.get_cmdline_user_args() and not _died and not alive_foes().is_empty(): _died = true; ren.invuln = 0.0; ren.hp = 1.0; ren.take_hit(50.0, alive_foes()[0], false, true)   # 確認用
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
		var want := atan2(-to.x, -to.z) + ((CAM_SIDE + 0.40 * clampf((lock.size - 1.0) / 0.9, 0.0, 1.0)) if lock.d.model == "body" else CAM_SIDE) * _side * clampf(4.0 / maxf(to.length(), 0.1), 0.35, 1.0)   # 大きな人型とは、横に並ぶくらいまで回りこむ。獣は体が長く、回りこむとレンが隠れる
		cam_yaw = lerp_angle(cam_yaw, want, minf(1.0, delta * 6.0))
		cam_pitch = lerp(cam_pitch, -0.19, delta * 3.0)
	else:
		if lock: lock = null
		cam_yaw -= look.x * delta * 2.6
		cam_pitch = clampf(cam_pitch - look.y * delta * 1.8, -0.9, 0.2)   # 右スティック前でカメラが上を向く
	var pivot := ren.global_position + Vector3(0, 1.3, 0)
	# 敵がカメラとレンの間に入ったら、少し上から見下ろして引く(向きは変えない)
	var back := Vector3(sin(cam_yaw), 0, cos(cam_yaw)); var hide := 0.0
	for f in alive_foes():
		var o: Vector3 = f.global_position - ren.global_position; o.y = 0
		var near := o.dot(back)
		if near > 0.2 and near < cam_dist + 1.5:
			hide = maxf(hide, 1.0 - clampf(((o - back * near).length() - 0.7 * maxf(f.size, 1.0)) / 1.1, 0.0, 1.0))
	_lift = lerpf(_lift, hide, minf(1.0, delta * (4.0 if hide > _lift else 1.4)))
	var pit := clampf(cam_pitch - 0.36 * _lift, minf(cam_pitch, -0.75), 0.2)
	var dir := Vector3(sin(cam_yaw) * cos(pit), -sin(pit), cos(cam_yaw) * cos(pit))
	# 敵が遠い・大きいほど少し引く(バベルで良かった 1.1〜2.6m)
	var ex := 0.0
	var tf = lock if lock and is_instance_valid(lock) else target_for(ren)
	if tf:
		ex = clampf(0.28 * (ren.global_position.distance_to(tf.global_position) - 2.0), 0.0, 2.0) + clampf((tf.size - 1.0) * 1.5, 0.0, 3.2)
	_cam_extra = lerpf(_cam_extra, ex, minf(1.0, delta * 2.0))
	_zoom_t -= delta   # 大技の構えで少し寄り、当たる時に引く
	_zoom = lerpf(_zoom, _zoom_to if _zoom_t > 0.0 else 0.0, minf(1.0, delta * (7.0 if _zoom_t > 0.0 else 12.0)))
	pivot.y += ren.body.hum.position.y * 0.35
	var want_pos := pivot + dir * (cam_dist + _cam_extra + 1.1 * _lift - _zoom)
	want_pos.y = maxf(want_pos.y, 0.4)
	# 舞台の端でも、カメラの高さと向きは変えない。柱の輪の外に出た時は、手前の柱を写さない(near で切る)
	var hz := Vector2(want_pos.x, want_pos.z).limit_length(19.8)
	want_pos.x = hz.x; want_pos.z = hz.y
	cam.near = lerpf(0.05, maxf(0.05, cam.global_position.distance_to(ren.global_position) * 0.74), smoothstep(16.6, 17.4, Vector2(cam.global_position.x, cam.global_position.z).length())) if ev_cam.is_empty() else 0.05
	cam.global_position = cam.global_position.lerp(want_pos, minf(1.0, delta * 10.0)) if _t > 0.2 else want_pos
	var aim := pivot
	if lock and is_instance_valid(lock) and lock.alive():   # 狙う敵を画面の中心近くに置く。ただしレンが画面の端から出ない角度まで
		var lc := lock.center(); lc.y = clampf(lc.y, 0.9, 2.2)
		var a := pivot - cam.global_position; var b := lc - cam.global_position
		var ang := a.angle_to(b)
		aim = cam.global_position + a.normalized().slerp(b.normalized(), minf(0.85, 0.42 / maxf(ang, 0.01))) * a.length() if ang > 0.01 else pivot
	_aim = aim if _aim == Vector3.ZERO or _aim.distance_to(aim) > 9.0 else _aim.lerp(aim, minf(1.0, delta * 14.0))   # 狙いが替わる時も、なめらかに振る
	cam.look_at(_aim - Vector3(0, 0.75 * _lift, 0))   # 見下ろす時は、レンを画面のまん中寄りに置く
	if not ev_cam.is_empty():
		cam.global_position = ev_cam[0]; cam.look_at(ev_cam[1])
	cam.rotate_object_local(Vector3.FORWARD, HitFeel.roll)
	RenderingServer.global_shader_parameter_set("hero_pos", ren.global_position)
	var big := 0.0   # 大きくて暗い敵のそばでは、レンの輪郭を明るくして見失わないようにする
	if ev_cam.is_empty():
		for f in alive_foes():
			if f.size >= 1.4 and f.global_position.distance_to(ren.global_position) < 7.0: big = 1.0
	_edge = move_toward(_edge, big, delta * 4.0)
	((ren.body.hum._face_mi.material_override as ShaderMaterial).next_pass as ShaderMaterial).set_shader_parameter("edge", _edge)
	hud.tick(delta)
	if chat: chat.tick(delta)
	_tick_curse_view()

func _toggle_lock() -> void:
	if lock:
		lock = null
	else:
		lock = target_for(ren) as Foe
		if lock:   # いまカメラがいる側から写す
			var to := lock.global_position - ren.global_position
			_side = 1.0 if angle_difference(atan2(-to.x, -to.z), cam_yaw) >= 0.0 else -1.0

# 倒した敵の、画面でいちばん近い隣(右スティックで切り替わるはずだった敵)
func _next_lock(dead: Foe) -> Foe:
	var right := cam.global_basis.x; var x0 := right.dot(dead.global_position - ren.global_position)
	var best: Foe = null; var bd := INF
	for f: Foe in alive_foes():
		if f == dead: continue
		var d := absf(right.dot(f.global_position - ren.global_position) - x0)
		if d < bd: bd = d; best = f
	return best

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
	if s.kind == "duo": Duo.hit(self, r, s, idx, fwd); return
	if act and idx == 0:
		# OVLの△は場の全員を同時に看破。盾の△は、呪いをどこからでも断ち切る
		if s.stops.size() > 2: _stop(r, alive_foes(), s.stops)
		elif "curse" in s.stops: _stop(r, alive_foes(), ["curse"])
	Se.play({"bolt": "magic", "ring": "swing3"}.get(s.kind, ["swing1", "swing2", "swing3"][idx % 3]) if s.kind in ["melee", "ring", "bolt"] else {"wave": "slash", "orb": "fire", "disc": "swing2"}.get(s.kind, "shot"), -7.0, 0.85 if big else 1.0)
	match s.kind:
		"melee":
			var xf := Transform3D(r.body.global_basis, origin + fwd * 0.6)
			var sw: bool = Styles.parts(r.style).has("sword") or s.get("ovl", false)
			# 弧の面をカメラの側へ起こす。寝かせたままだと、低いカメラからは白い棒に見える
			var tilt: float = [0.75, -0.85, 0.25, -1.15, 1.2][idx % 5]
			var rad: float = s.get("r", 2.0) * 0.8
			xf.origin.y -= rad * 0.28
			var own := Blade.art(r, s, idx, fwd)
			if not own: Fx.slash(xf.rotated_local(Vector3.RIGHT, 0.55).rotated_local(Vector3.FORWARD, tilt), col if sw else Color(1, 0.95, 0.85), rad if sw else rad * 0.55, 2.5, 0.0, 0.75 if sw else 0.35, 0.2)
			for g: Body in r._spirits:   # 並んで技を出す仲間の軌跡
				if r.acting(g) and sw and r.mates[r._spirits.find(g)] == "raiga": Fx.slash(Transform3D(g.global_basis, g.global_position + Vector3(0, 0.7, 0) + fwd * 0.5).rotated_local(Vector3.RIGHT, 0.55).rotated_local(Vector3.FORWARD, -tilt), Styles.MATE[r.mates[r._spirits.find(g)]].col.lightened(0.15), rad * 0.85, 2.1, 0.0, 0.5, 0.2)
			for f in alive_foes():
				var to: Vector3 = f.global_position - r.global_position; to.y = 0
				var reach: float = s.get("r", 2.0) + maxf(f.size * 0.6, f.body_r() - 0.6)
				if to.length() < reach and (to.length() < 1.2 or fwd.dot(to.normalized()) > 0.25):
					_deal(r, f, s, act, to.normalized())
		"ring":
			Fx.ring(r.global_position, col, s.get("r", 3.0) * 2.0, 0.35)
			for f in alive_foes():
				var to: Vector3 = f.global_position - r.global_position; to.y = 0
				if to.length() < s.get("r", 3.0) + maxf(f.size * 0.6, f.body_r() - 0.6):
					_deal(r, f, s, act, to.normalized())
		"bolt":
			var tg := target_for(r) as Foe
			if tg:
				Spell.thunder(tg.global_position, col)
				_deal(r, tg, s, act, fwd)
				if act: _act_area(r, s, tg.global_position)
			else:
				Spell.thunder(r.global_position + fwd * 6.0, col)
		_:
			_projectile(r, s, act, origin + fwd * 0.6, col, big)

func _projectile(r: Ren, s: Dictionary, act: bool, from: Vector3, col: Color, big: bool) -> void:
	var tg := target_for(r) as Foe
	var dir := -r.body.global_basis.z
	if tg: dir = (tg.center() - from).normalized()
	if s.kind == "wave": dir = Vector3(dir.x, 0, dir.z).normalized()
	var p := MeshInstance3D.new()
	var spd := 26.0
	match s.kind:
		"wave":
			p.mesh = null; Blade.wave(p, col, big)
			spd = 22.0
		"orb":
			var sp := SphereMesh.new(); sp.radius = 0.32 * (1.6 if big else 1.0); sp.height = sp.radius * 2
			p.mesh = sp
			spd = 17.0
		"disc":
			var dc := CylinderMesh.new(); dc.top_radius = 0.55; dc.bottom_radius = 0.55; dc.height = 0.09
			p.mesh = dc
			spd = 24.0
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
	if s.kind == "wave": p.global_position.y = 0.03; p.rotation = Vector3(0, p.rotation.y, 0)   # 地面をはう
	var e := Spell.el(s)
	if e != "": p.mesh = null; Spell.dress(p, e, col)
	var life := 0.0
	var puff := [0.0]
	var hit := {}
	var cb := func(dt: float) -> bool:
		life += dt
		p.global_position += dir * spd * dt
		if e != "" and life - puff[0] > 0.035: puff[0] = life; Spell.trail(p, e, dir)
		if s.kind == "wave" and life - puff[0] > 0.045: puff[0] = life; Blade.wave_trail(p, dir, col)
		for f in alive_foes():
			if hit.has(f): continue
			var fc: Vector3 = f.center()
			if s.kind == "wave": fc.y = p.global_position.y
			if p.global_position.distance_to(fc) < f.size * 0.9 + (0.9 if big else 0.4):
				hit[f] = true
				Fx.burst(p.global_position, col, 1.2 if big else 0.7)
				if s.kind == "wave": Blade.wave_hit(f, f.center(), dir, col, big)
				if e != "": Spell.hit(f, e, p.global_position, dir, col)
				_deal(r, f, s, act, dir)
				if act: _act_area(r, s, f.global_position)
				if s.kind != "wave" or not big:
					return false
		return life < 1.1
	_moving.append([p, cb])

var _moving: Array = []
func _tick(delta: float) -> void:   # 弾、呪い、敵とレンの押し合い
	if frozen: return
	_tick_curse(delta)
	_push_out()
	for i in range(_moving.size() - 1, -1, -1):
		if i >= _moving.size(): continue   # 当たった拍子に後半戦が始まると、弾は全部消えている
		var e: Array = _moving[i]
		if not is_instance_valid(e[0]) or not e[1].call(delta):
			if is_instance_valid(e[0]): e[0].queue_free()
			_moving.erase(e)

# スタイルアクションは当たった場所の周り（半径5m）の敵すべてに効く
func _act_area(r: Ren, s: Dictionary, at: Vector3) -> void:
	_stop(r, alive_foes().filter(func(f): return f.global_position.distance_to(at) < 5.0 + f.size), s.stops)

const STOP_WORD := {"barrier": "バリアブレイク！", "chant": "詠唱を止めた！", "curse": "呪いを断ち切った！", "regen": "再生を止めた！"}
func _stop(r: Ren, list: Array, stops: Array) -> void:
	var names := []
	for f in list:
		for n in f.try_stop(stops):
			StopFx.play(f, n, f.center(), f.size, Foe.GCOL[n])
			if not n in names: names.append(n)
	if names.is_empty(): return
	_log("[stop] %s by %s at %.1f" % [names, "OVL" if r.ovl_t > 0.0 else r.style, _t])
	var many := names.size() > 1
	hud.big_word("まとめて止めた！" if many else STOP_WORD[names[0]], "＋".join(names.map(func(n): return Foe.GNAME[n])) if many else "", Color(1, 0.85, 0.4) if many else Foe.GCOL[names[0]].lightened(0.3))
	Se.play("shatter", -2.0)
	HitFeel.hit("crit", [r.body])
	r.add_ovl(0.12 * names.size()); stop_n += names.size()
	chat.say("stop_" + names[0])

var _rep_t := -9.0
var _chain := 0
var _chain_t := -9.0
func _deal(r: Ren, f: Foe, s: Dictionary, act: bool, dir: Vector3) -> void:
	var p := Styles.passive(r.style)
	var v: float = s.dmg * (p.mag if s.get("mag", false) else p.phys) * randf_range(0.92, 1.08)
	if act: _stop(r, [f], s.stops)
	var got := f.hurt(v, dir, s.get("push", 0.0))
	if got < 0.0:
		if _t - _rep_t > 0.9:   # 連続で当てても文字が重ならないように
			_rep_t = _t
			Fx.number(f.center() + Vector3(0, 0.5, 0), "はじかれた", Foe.GCOL.barrier.lightened(0.3), 50)
		Fx.sparks(f.center(), Foe.GCOL.barrier, 6)
		Se.play("guard", -8.0, 1.3)
		return
	for b in _birds: if is_instance_valid(b): b.startle()
	Fx.number(f.center(), str(int(got)), Color(1, 0.86, 0.45) if got > 60 else Color(1, 0.97, 0.9), 72 if got > 60 else 60)
	Fx.sparks(f.center(), s.get("col", Color(1, 0.9, 0.6)), 8)
	var hvy: bool = s.get("big", false) or s.get("hv", false) or got > 60   # hv: 威力は低くても重い手応えの技
	HitFeel.hit("heavy" if hvy else "light", [f, r.body])
	var hv := "_heavy" if hvy else ""
	_chain = _chain + 1 if _t - _chain_t < 1.3 else 0
	_chain_t = _t
	if _chain == 9 and chat: chat.say("combo")
	var top := 1.0 + 0.028 * mini(_chain, 9)   # 続けて当てるほど、音が少しずつ高くなる
	Se.play("explode" if s.get("mag", false) and hv != "" else ("hit_slash" if "sword" in Styles.parts(r.style) else "hit_punch") + hv, -3.0, top if hv == "" else 1.0, 0.02)
	if r.style == "fist": StopFx._star(f.center() + (r.global_position - f.global_position).normalized() * 0.4 * f.size, 0.26 if s.get("clip", "") != "hook" else 0.42)
	Fx.burst(f.center(), Color(1.0, 0.96, 0.84), 0.55 if hv == "" else 1.0, 0.12)
	if hv != "":
		Se.play("impact_big", -10.0, 1.15); Fx.streak(f.center(), s.get("col", Color(1, 0.9, 0.6)), dir)
	r.add_ovl(0.006)
	if s.has("heal"):
		r.heal(s.heal)
		Fx.number(r.global_position + Vector3(0, 2.0, 0), "+%d" % s.heal, Color(0.55, 1.0, 0.65), 44)
	if r.ovl_t > 0.0:
		r.add_mystic(0.02)

# ---------- 敵の攻撃
func telegraph(f: Foe, wind: float, nm := "") -> void:
	Se.play("warn", -14.0, 1.2)
	var tx := "！" if nm == "" else nm
	f.label.text = tx
	f.label.modulate = Color(1, 0.86, 0.3)
	var fid := f.get_instance_id()
	get_tree().create_timer(wind).timeout.connect(func() -> void:
		var g := instance_from_id(fid) as Foe
		if g and g.label.text == tx: g.label.text = "")

func check_just(r: Ren) -> void:
	for f in alive_foes():
		if f.time_to_hit() < r.just_t + 0.08 and f.threatens(r.global_position):
			r.on_just()
			hud.big_word("ジャスト！", "□で仲間と反撃" if r.mates.size() > 0 else "□で反撃")
			chat.say("just"); Se.play("just", 0.0)
			HitFeel.hit("perfect", [r.body])
			return

func foe_hits_player(f: Foe, dmg: float, mag: bool) -> void:
	ren.take_hit(dmg, f, mag)

var dmg_taken := 0.0
var hits_taken := 0
var stop_n := 0    # 看破した回数
var _begun := 0.0
func on_player_damaged(r: Ren, dmg: float) -> void:
	dmg_taken += dmg; hits_taken += 1
	Fx.number(r.global_position + Vector3(0, 1.8, 0), str(int(dmg)), Color(1, 0.45, 0.45), 54)
	HitFeel.hit("heavy", [r.body]); Se.play("hit_heavy", -3.0, 0.8)
	if dmg > Ren.MAX_HP * 0.06 and chat: chat.say("hurt")

# 特殊詠唱の完成：場の全体に降る。回避もオートガードもできない
const CHANT_DMG := 270.0
func chant_blast(f: Foe) -> void:
	_log("[blast] at %.1f" % _t); Se.play("hand_boom", 0.0)
	for i in 9:
		var a := TAU * i / 8.0
		var at := Vector3.ZERO if i == 8 else Vector3(cos(a), 0, sin(a)) * 9.0
		Fx.pillar(at, Foe.GCOL.chant, 3.0, 12.0, 0.8)
	Fx.ring(Vector3.ZERO, Foe.GCOL.chant, 34.0, 0.6)
	Fx.flash_in(0.4, Color(0.85, 0.7, 1.0))
	ren.take_hit(CHANT_DMG * f.power, f, true, true)
	for a: Ally in allies.values(): a.take_hit(f, true)
	hud.notify("特殊詠唱が完成した！", Foe.GCOL.chant)
	chat.say("blast")

func notify_gimmick(f: Foe, g: String) -> void:
	var tip: String = {"barrier": "剣の△で壊せる", "chant": "魔法の△で止められる", "curse": "盾の△で断ち切れる", "regen": "銃の△で止められる"}[g]
	hud.gimmick(Foe.GNAME[g], tip, Foe.GCOL[g]); Se.play("charge" if g == "chant" else "cast", -5.0, 0.8)
	chat.say(g)

func notify_pair(f: Foe, gs: Array) -> void:   # ボスが二つ以上を同時に始めた
	_log("[pair] %s field=%s at %.1f" % [gs, stops_on(), _t])
	var can := gs.map(func(g): return Styles.JP[Styles.STOPS.find_key(g)])
	hud.big_word("＋".join(gs.map(func(g): return Foe.GNAME[g])), "%sの△で同時に看破" % "・".join(can) if ren.double_ok else "先に詠唱を止めるか、壁を壊すか", Foe.GCOL[gs[1]].lightened(0.3))
	Se.play("charge", -5.0, 0.8); chat.say(gs[1])

# 十字キーの札に出す、いま看破できるもの。なければ空
func gimmick_now(g: String) -> String:
	for f in alive_foes():
		match g:
			"barrier": if f.barrier: return "バリア"
			"chant": if f.state == "chant": return "詠唱 %d%%" % int(f.st_t / f.chant_len * 100)
			"curse": if f.curse_on or f.state == "curse_cast": return "呪い"
			"regen": if f.regen_on: return "リジェネ"
	return ""

# ---------- 呪い：解くまで魂(HP)を削られ続ける。倒れはしない(残り1で止まる)
const CURSE_DPS := 11.0
var _curse_tick := 0.0
var _tether: MeshInstance3D
func curser() -> Foe:
	for f in alive_foes():
		if f.curse_on: return f
	return null

func stops_on() -> Array:   # いま場に出ている、看破の要る行動
	var on := []
	for f in alive_foes():
		if f.barrier: on.append("barrier")
		if f.state == "chant": on.append("chant")
		if f.curse_on or f.state == "curse_cast": on.append("curse")
		if f.regen_on: on.append("regen")
	return on

func cursed() -> bool:
	return curser() != null

func curse_begin(_f: Foe) -> void:
	_log("[curse] at %.1f" % _t)
	_curse_tick = 0.0
	Fx.burst(ren.global_position + Vector3(0, 1.1, 0), Foe.GCOL.curse, 1.6)

# レンが敵の体へめり込まないよう、足もとで押し出す
func _push_out() -> void:
	if ren.state in ["mystic", "down"]: return
	for f in alive_foes():
		var o: Vector3 = ren.global_position - f.global_position; o.y = 0
		var r: float = f.d.get("body_r", f.size * (0.52 if f.size < 1.6 else 0.80) + 0.3)
		if o.length() < r:
			var to: Vector3 = f.global_position + (o.normalized() if o.length() > 0.05 else Vector3.BACK) * r
			ren.global_position.x = to.x; ren.global_position.z = to.z

func _tick_curse(delta: float) -> void:
	if not cursed() or ren.state in ["down", "mystic"]: return
	ren.hp = maxf(1.0, ren.hp - CURSE_DPS * delta)
	_curse_tick += delta
	if _curse_tick >= 1.0:
		_curse_tick -= 1.0
		Fx.number(ren.global_position + Vector3(0, 1.9, 0), str(int(CURSE_DPS)), Foe.GCOL.curse, 40)
		Fx.rise_sparks(ren.global_position, Foe.GCOL.curse, 5)

# 敵とレンをつなぐ呪いの糸
func _tick_curse_view() -> void:
	var f := curser()
	if _tether == null:
		_tether = MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.035; cm.bottom_radius = 0.035; cm.height = 1.0
		_tether.mesh = cm
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(Foe.GCOL.curse, 0.8)
		_tether.material_override = m
		_tether.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_tether)
	_tether.visible = f != null
	if f:
		var a := ren.global_position + Vector3(0, 1.15, 0)
		var v := f.center() - a
		if v.length() < 0.1: return
		var b := Basis(Quaternion(Vector3.UP, v.normalized()))
		b.y *= v.length()
		_tether.global_transform = Transform3D(b, a + v * 0.5)

# ---------- ジャスト回避の後：リンク中の仲間が敵を囲んで同時に攻撃する
func link_attack(r: Ren, tg: Foe) -> void:
	if chat: chat.say("link")
	_log("[link] %s at %.1f" % [r.mates, _t])
	var tid := tg.get_instance_id()
	var base := r.global_position - tg.global_position; base.y = 0
	base = base.normalized() if base.length() > 0.1 else Vector3.BACK
	# 敵を囲む全員が入る角度へ、一瞬だけ回りこむ
	if ev_cam.is_empty() and not _wave_clear:
		var cd := base.rotated(Vector3.UP, 0.62 * _side)
		var c1 := tg.global_position + cd * (4.3 + tg.size * 1.4) + Vector3(0, 1.0 + tg.size * 0.35, 0); var a1 := tg.center()
		var hz := Vector2(c1.x, c1.z).limit_length(18.0); c1.x = hz.x; c1.z = hz.y
		var c0 := cam.global_position; var a0 := c0 - cam.global_basis.z * c0.distance_to(a1); var mine := [c1, a1]; ev_cam = mine
		var ct := create_tween(); ct.tween_method(func(k: float) -> void: mine[0] = c0.lerp(c1, k); mine[1] = a0.lerp(a1, k), 0.0, 1.0, 0.13).set_ease(Tween.EASE_OUT)
		ct.tween_interval(0.62); ct.tween_callback(func() -> void: if is_same(ev_cam, mine): ev_cam = [])
	Fx.ring(tg.global_position + Vector3(0, 0.06, 0), Color(1.0, 0.86, 0.45), 6.0 + tg.size * 2.0, 0.45)
	for i in r.mates.size():
		var who: String = r.mates[i]
		var j: Dictionary = Styles.JUST_MATE[who]
		var col: Color = Styles.MATE[who].col.lightened(0.25)
		var g: Body = r._spirits[i]
		var from := g.global_position
		var dir := base.rotated(Vector3.UP, [1.5, -1.5, 2.6, -2.6][i])
		g.top_level = true
		g.visible = true
		g.global_position = from
		g.rotation = Vector3(0, atan2(dir.x, dir.z), 0)
		g.play(j.clip, 1.3); g.set_fade(1.0)
		Blade.dash(from + Vector3(0, 1.0, 0), tg.global_position + dir * (tg.size + (3.0 if j.far else 1.0)) + Vector3(0, 1.0, 0), Styles.MATE[who].col)
		var tw := create_tween()
		tw.tween_property(g, "global_position", tg.global_position + dir * (tg.size + (3.0 if j.far else 1.0)), 0.12)
		tw.tween_interval(0.1 + 0.05 * i)
		tw.tween_callback(func() -> void:
			var f := instance_from_id(tid) as Foe
			if f == null or not f.alive(): return
			if j.far: Fx.streak(f.center(), col, -dir)
			Fx.burst(f.center(), col, 1.4)
			Blade.cross(f.center(), -dir, Styles.MATE[who].col, 1.5 + f.size * 0.5, i)
			if i == r.mates.size() - 1: StopFx._star(f.center(), minf(f.size, 1.3))
			var s := {"dmg": j.dmg, "col": col, "big": true, "mag": j.get("mag", false)}
			if j.has("heal"): s.heal = j.heal
			_deal(r, f, s, false, -dir))
	get_tree().create_timer(0.8, false).timeout.connect(r.spirits_home)

var _guards := {}
func auto_guard(r: Ren, who: String, from: Node3D) -> void:
	_log("[guard] %s at %.1f" % [who, _t])
	var m: Dictionary = Styles.MATE[who]
	var sec := 1.2 if not _guards.has(who) else 0.95
	hud.cutin([[who, m.guard]], sec, true); Se.play("guard", -1.0); Se.play("cutin", -4.0)
	var g: Body = _guards[who] if _guards.has(who) else Ren.make_spirit(who, m.col)   # 作るのは重いので使い回す
	if not _guards.has(who): _guards[who] = g; add_child(g)
	g.visible = true
	var to := (from.global_position - r.global_position); to.y = 0
	to = to.normalized()
	var fo := from as Foe   # 大きな敵の体に、庇う仲間とカメラが埋まらないよう、盾の前まで押し戻す
	if fo and fo.alive():
		var gap: float = fo.body_r() + 2.1
		if fo.global_position.distance_to(r.global_position) < gap:
			var fp := (r.global_position + to * gap).limit_length(15.5); fp.y = 0
			fo.global_position = fp
	g.global_position = r.global_position + to * 0.9
	g.rotation.y = atan2(-to.x, -to.z)
	g.play("block")
	g.set_fade(1.0)
	r.guarded = 0.72
	for q: Body in r._spirits: if not q.top_level: q.visible = false; q.set_fade(0.0)   # 同じ姿が二人並ばないように、寄りそう霊は隠す
	for n in get_tree().get_nodes_in_group("pillar"):   # 当たるはずだった光の柱は、庇う姿を隠すので消す
		if n.global_position.distance_to(r.global_position + Vector3(0, n.global_position.y, 0)) < 4.0: n.queue_free()
	GuardPlate.show(self, g.global_position + to * 0.62 + Vector3(0, 1.05, 0), to, m.col, 0.62)
	Fx.number(r.global_position + Vector3(0, 2.2, 0), "GUARD", m.col.lightened(0.55), 60)
	# 横から見た一枚絵: 庇う仲間の背に、守られるレン
	var sd := to.cross(Vector3.UP); if sd.dot(cam.global_position - r.global_position) < 0.0: sd = -sd
	var mid := r.global_position + to * 0.75
	_hold(sec, [mid + sd * 3.3 - to * 0.9 + Vector3(0, 1.0, 0), mid + Vector3(0, 1.05, 0)] if ev_cam.is_empty() else [])
	hud.arte("オートガード", m.col)
	HitFeel.hit("parry", [r.body])
	var tw := g.create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(func() -> void:
		g.hide())

# カットインの間、画面を止める。庇う姿が見えてから止めるため、ごく短く待つ
func _hold(sec: float, shot := []) -> void:
	if shot.size() > 0: ev_cam = shot.duplicate()
	await get_tree().create_timer(0.08, true, false, true).timeout
	get_tree().paused = true
	# 止まっている間に押したボタンは覚えておき、動き出したらすぐ効かせる
	var tm := get_tree().create_timer(sec, true, false, true)
	while tm.time_left > 0.0:
		await get_tree().process_frame
		if shot.size() > 0: cam.global_position = shot[0].lerp(shot[1], 0.12 * (1.0 - tm.time_left / sec)); cam.look_at(shot[1])   # じわりと寄る
		for a in ["dpad_up", "dpad_right", "dpad_down", "dpad_left", "attack", "action", "dodge"]:
			if Input.is_action_just_pressed(a): ren.buf[a] = 0.3
	get_tree().paused = false
	if shot.size() > 0: ev_cam = []

func _log(m: String) -> void:
	print(m)
	if not _snap_on: return
	var tag := m.get_slice("]", 0).trim_prefix("[")
	if tag == "stop": tag += "_" + m.get_slice('"', 1) + ("_ovl" if "by OVL" in m else "")
	_snap[tag] = _snap.get(tag, 0) + 1
	if _snap[tag] > 2: return
	var n: int = _snap[tag]
	for d in [["0.15", 0.05], ["0.45", 0.2], ["0.90", 0.35]]:
		await get_tree().create_timer(d[1], true, false, true).timeout
		_snapping += 1
		await get_tree().create_timer(0.1, true, false, true).timeout
		get_viewport().get_texture().get_image().save_jpg("/tmp/hand_shots/%s%d_%s.jpg" % [tag, n, d[0]], 0.85)
		_snapping -= 1

# ---------- スタイル・OVL・秘奥義の演出
func on_style(m: String) -> void:
	_log("[style] %s at %.1f" % [ren.mates, _t])
	hud.cutin([[m, Styles.MATE[m].line]], 0.55, true); Se.play("link", -7.0, 1.1)
	Fx.burst(ren.global_position + Vector3(0, 1.1, 0), Color(0.95, 0.8, 0.4), 1.5)
	HitFeel.slow_mo(0.35, 0.25)

func on_ovl() -> void:
	_log("[ovl] at %.1f" % _t)
	var sc := OvlScene.new().setup(self); add_child(sc); sc.run()
	await sc.done
	Se.play("levelup", -5.0, 0.8); Se.play("impact_big", -2.0); Fx.flash_in(0.45, Color(1.0, 0.90, 0.62))
	ren.invuln = maxf(ren.invuln, 0.8)   # 演出から戻った瞬間に殴られないように
	for q in [[10.0, 0.5], [16.0, 0.8]]: Fx.ring(ren.global_position, Color(1, 0.85, 0.4), q[0], q[1])
	Fx.rise_sparks(ren.global_position, Color(1.0, 0.85, 0.45), 18); HitFeel.add_trauma(0.4)
	Fx.pillar(ren.global_position, Color(1, 0.85, 0.4), 1.5, 6.0, 0.7)
	HitFeel.hit("crit", [ren.body])
	hud.ovl_start()
	chat.say("ovl")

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
	hud.mystic_title(); Se.play("cutin", 0.0)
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
		HitFeel.add_trauma(0.6); Se.play("hand_boom" if i == 4 else "explode", -1.0)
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
func _bot(delta: float) -> void:
	_bot_t -= delta
	var b := {}
	var tg := target_for(ren) as Foe
	for f in alive_foes():
		if f.state == "chant": tg = f; lock = f
	if tg:
		var to := tg.global_position - ren.global_position; to.y = 0
		var need := ""
		if tg.state == "chant": need = "magic"
		elif cursed(): need = "shield"
		elif tg.barrier: need = "sword"
		elif tg.regen_on: need = "gun"
		if _nostop or need != "" and Styles.mate_of(need) not in unlocked: need = ""
		var has := Styles.parts(ren.style)
		for a in OS.get_cmdline_user_args(): if a.begins_with("--duo="):   # 確認用: 二人の組み合わせを決めて戦う
			need = ""
			for s in a.trim_prefix("--duo=").split("+"): if s not in has: ren.link(Styles.mate_of(s))
			_bot_t = 1.0
		if _bot_t <= 0.0:
			var want: Array = [need] if need != "" else ["magic"] if "--magic" in OS.get_cmdline_user_args() else ["sword"] if "--sword" in OS.get_cmdline_user_args() else ["sword", "magic"].slice(0, 2 if ren.double_ok else 1)
			want = want.filter(func(s): return Styles.mate_of(s) in unlocked)
			for s in want:
				if s not in has:
					ren.link(Styles.mate_of(s)); _bot_t = 0.5
					break
		var ready: bool = need != "" and need in Styles.parts(ren.style) or (ren.ovl_t > 0.0 and need != "")
		var dist := to.length()
		var want_d := 10.0 if "--far" in OS.get_cmdline_user_args() else 6.0 if "magic" in has or "gun" in has else 2.0 + tg.size * 0.6
		if ren.just_atk_t > 0.0:
			b.attack = true
		elif ready and need == "shield":
			b.action = true
		elif "--far" in OS.get_cmdline_user_args() and dist < 8.0:
			b.move = _world_to_stick(-to.normalized())
		elif dist > want_d + 0.8:
			b.move = _world_to_stick(to.normalized())
		elif tg.time_to_hit() < 0.26 and tg.bot_roll < 0.45:
			b.dodge = true
		elif ready:
			b.action = true
		else:
			b.attack = randf() < 0.5
		if ren.ovl >= 1.0 and ren.ovl_t <= 0.0: b.ovl = true
	if ren.hp < Ren.MAX_HP * 0.4 and randf() < delta * 1.5: ren.use_item()
	ren.bot_in = b

func _world_to_stick(d: Vector3) -> Vector2:
	var f := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var r := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	return Vector2(r.dot(d), -f.dot(d))

# ---------- 1章の結び
signal finished
func _ending() -> void:
	frozen = true
	var w := Fx.wipe_in(self)
	await get_tree().create_timer(0.4, true, false, true).timeout
	w.get_parent().queue_free()   # 幕はこの後 EndScene が開ける
	hud.visible = false; ren.visible = false; chat.queue_free(); chat = null
	for f in foes: if is_instance_valid(f): f.queue_free()
	foes.clear()
	var sc := EndScene.new(); add_child(sc); sc.begin(self); sc.run()

# ---------- イベント「折れた剣と手」
func _event_raiga() -> void:
	_join_event("raiga", "kneel", "hurt", [["？？？", "……くそ。こんなところで、折れやがって……"],
		["レン", "大丈夫！？ ひどい怪我だ……"],
		["？？？", "来るな。剣が折れた。俺はもう戦えねえ……お前だけでも逃げろ"],
		["レン", "置いていけないよ。俺は戦えないけど……手なら、貸せる"]],
		[["ライガ", "……なんだ、これ。俺の力が、お前の手に流れてく……"],
		["ライガ", "ハッ、面白え。使え、レン！ 俺の剣だ！"],
		["レン", "うん……！ 借りるよ、ライガ！"]], "sword", "剣スタイル解放　↑")

# ---------- イベント「白紙の魔導書」
func _event_lilica() -> void:
	_join_event("lilica", "idle", "normal", [["？？？", "……読めない。何度めくっても、白紙のまま……"],
		["ライガ", "おい、そこの帽子。ぼーっとしてると食われるぞ"],
		["？？？", "わたしの魔導書、文字が消えちゃったの。これじゃ、何も唱えられない……"],
		["レン", "じゃあ、一緒に読もう。手を貸して"]],
		[["リリカ", "……文字が、戻ってくる。あなたの手を通ると、ちゃんと読める……！"],
		["リリカ", "わたしはリリカ。詠唱なら任せて。……あっちの魔導師の詠唱も、止めてみせる"],
		["レン", "ありがとう、リリカ。行こう！"]], "magic", "魔法スタイル解放　→")

func _join_event(who: String, pose: String, face: String, pre: Array, post: Array, st: String, note: String) -> void:
	ren.cheer_off(); ev_cam = []
	print("[event] %s at %.1f" % [who, _t])
	frozen = true; Bgm.play("ev_hope", -7.0)
	ren.state = "move"; ren.velocity = Vector3.ZERO
	ren._apply_style("fist", [])
	hud.visible = false
	var sc := LinkScene.new(); add_child(sc); sc.setup(self, who, pose, face)
	talk.on_line = sc.on_line
	await talk.say(pre)
	await sc.join()
	await talk.say(post.slice(0, 2))
	await sc.merge(st, who)
	talk.on_line = sc.after_line
	await talk.say(post.slice(2))
	talk.on_line = Callable()
	sc.finish()
	unlocked.append(who)
	hud.notify(note, Color(1, 0.85, 0.4))
	frozen = false; hud.visible = true
	_next_wave()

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

# ---------- イベント「二人の手を同時に」(ダブルスタイル解放)。ユキさんの指示で1章からは外した(4人揃って、レンが自分のトリガーを自覚してから)。後の章で使う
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
						hud.notify("ダブルスタイル解放　↑と→を続けて押すと2人分", Color(1, 0.85, 0.4))
						ev_cam = []; frozen = false; hud.visible = true
						_next_wave())))
