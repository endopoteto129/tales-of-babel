# バトルサンプルの進行役：カメラ、仲間の入れ替え、ブースト攻撃、連携フィニッシュ、当たり判定のまとめ
extends Node3D

const D := preload("res://data/battle_data.gd")

var arena_radius := 21.0
var party: Array = []
var enemies: Array = []
var projectiles: Array = []
var ctrl: Fighter
var target: Node3D          # 操作キャラのロック対象
var hud: Node
var cam: Camera3D
var cam_yaw := 0.0
const OPEN_YAW := 0.24   # 始まりは少し斜めから。正面の敵が操作キャラの背中に隠れない
var cam_pitch := -0.22
var cam_occ := 0.0   # 大きな敵が操作キャラを隠している度合い（0〜1）。隠れている間は引いて上から見る
var cam_far := 2.0   # ボス戦で足す距離
var cam_dist := 4.4   # 12-25 キャラを大きく見せるため 4.8→4.4
var cam_focus := Vector3.ZERO
var cam_manual_t := 0.0
var post: ShaderMaterial      # PC版の画面仕上げ
var post_pulse := 0.0
var paused_for_cut := false
var wave := -1
var wave_clear_t := -1.0
var show_cam := preload("res://scripts/battle/show_cam.gd").new()
var combo := 0
var combo_t := 0.0
var combo_dmg := 0
var max_combo := 0
var elapsed := 0.0
var finished := false
var strike_ready: Node3D
var strike_partner: Fighter
var chat_cd := 0.0
var spectators: Array = []
var auto := false            # テスト：操作キャラもAIで動かす
var force_attack := ""       # テスト：--bossatk=技id で敵がその技を優先する
var wave_list: Array = D.WAVES   # フィールドから来た戦闘では、触れた群れの編成だけ
var boss_wave := false
var tut: Node = null   # フィールド最初の2戦の操作ガイド
var tut_solo := false  # ガイドの途中は仲間が見守る（レンだけで練習）
var stats := {"strikes": 0, "boosts": 0, "counters": 0, "perfect": 0, "chains": 0, "switches": 0, "links": 0, "follows": 0, "breaks": 0}
var chain_max := 3           # AG の段数＝つなげる術技の数（第1層は2、以降3。体験版は3）
var link_t := 0.0            # 連携交代の受付（術技チェーンを撃ち切った直後に R1）
var lock_flick := 0.0
var assist_word := "援護"     # 交代攻撃の名前の前につく言葉        # ロック中に右スティックで対象を切り替えたあとの間
var switch_cd := 0.0
var cam_lock := false        # R3 でロック中だけカメラが敵へ向く

var cam_pull := 0.0
var calls: CallMode          # 仲間コール（バトル体験版）。null なら AG と交代の従来のバトル（第1層の物語）

func _ready() -> void:
	Fx.root = self
	show_cam.battle = self
	add_child(show_cam)
	auto = Game.test_mode != "" and Game.test_mode != "play"
	force_attack = _arg("bossatk")
	if not Game.encounter.is_empty():
		wave_list = Game.encounter.waves
		chain_max = 2 if Game.floor_no <= 1 else 3
	Arena.height = Callable()   # フィールドの起伏を戦闘場に持ち込まない
	Arena.steep = Callable()
	Arena.solid_ok = Callable()
	Arena.trail = Callable()
	Arena.trail_tex = null
	Arena.grass_h = Callable()
	Arena.battle_ring = true
	_build_arena(_theme_for(int(_arg("wave", "0")) if Game.encounter.is_empty() else 0))
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.1
	cam.far = 1400.0   # 光の柱の上まで
	add_child(cam)
	cam.current = true
	if Look.is_pc():
		cam.attributes = Look.camera_attrs()
		post = Look.attach_post(cam)
	HitFeel.camera = cam
	HitFeel.base_fov = 62.0
	# 単体のバトルサンプルは4人。フィールドから来た戦闘は、加入している仲間だけ
	var roster: Array = D.PARTY if Game.encounter.is_empty() else Game.party()
	var story_call := _arg("storycall") != ""   # 試作：レン1人の物語のバトルで、ポッツを呼べる
	var solo_test := _arg("solo") != ""   # テスト用：第1層と同じ、レン1人の戦闘（AGと術技）
	if story_call or solo_test:
		roster = ["ren"]
	hud = preload("res://scripts/battle/hud.gd").new()
	hud.roster = roster
	add_child(hud)
	hud.battle = self
	if (Game.encounter.is_empty() and _arg("oldbattle") == "" and not solo_test) or story_call:
		calls = CallMode.new().setup(self)
		add_child(calls)
	# 仲間
	var starts := [Vector3(0, 0, 6), Vector3(-2.2, 0, 7.5), Vector3(2.2, 0, 7.5), Vector3(0.5, 0, 9)]
	for i in roster.size():
		var f := Fighter.new().setup(roster[i], self)
		add_child(f)
		f.position = starts[i]
		f.died.connect(_on_party_died)
		party.append(f)
	_set_controlled(party[0], false)
	# 応援のナインとポッツ（戦闘には加わらない）
	var nine := Humanoid.new().setup("nine")
	add_child(nine)
	nine.position = Vector3(-6, 0, 17.5)
	nine.rotation.y = PI * 0.85
	nine.play("cheer")
	spectators.append(nine)
	var pots := Creature.new().setup("pots")
	add_child(pots)
	pots.position = Vector3(-5.0, 0, 17.0)
	spectators.append(pots)
	if calls and roster.size() == 1:
		calls.set_solo(pots)
	cam_focus = ctrl.global_position
	cam_yaw = OPEN_YAW
	if _arg("camdist") != "":
		cam_dist = float(_arg("camdist"))
	Game.bgm("battle", -10)
	_start_wave(int(_arg("wave", "0")) if Game.encounter.is_empty() else 0)
	Fx.wipe_open(self)   # 体験版でも幕から始める。カメラが決まる前の1コマ目を見せない
	if not Game.encounter.is_empty() and int(Game.encounter.get("tutorial", 0)) > 0:
		# 操作ガイドつきの戦闘：開始のかけ合いの代わりにガイドの台詞を出す
		tut = preload("res://scripts/battle/tutorial.gd").new().setup(self, int(Game.encounter.tutorial) + (10 if calls else 0))
		add_child(tut)
	elif not boss_wave:   # 巨獣戦は _start_wave で専用の掛け合いを出している
		chat_event("start")

func _arg(key: String, def := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.split("=", true, 1)[1]
		if a == "--" + key:
			return "1"
	return def

# ---------------- ウェーブ
# 戦う場所の景色：フィールドの群れの居場所に合わせる。体験版は wave ごとに場所が変わる
const THEMES := {"g_tut1": "meadow", "g_wolves": "wood", "g_path": "rocks", "g_ramp": "meadow", "g_golem": "court", "g_west": "wood", "g_boss": "lair"}
func _theme_for(i: int) -> String:
	if _arg("theme") != "":
		return _arg("theme")
	if Game.encounter.is_empty():
		return ["meadow", "court", "lair"][clampi(i, 0, 2)]
	return THEMES.get(Game.encounter.get("id", ""), "meadow")

var arena_root: Node3D
func _build_arena(theme: String) -> void:
	if arena_root:
		arena_root.free()
	Arena.theme = theme
	arena_root = Node3D.new()
	add_child(arena_root)
	Arena.build(arena_root)

func _next_wave() -> void:
	var th := _theme_for(wave + 1)
	if th == Arena.theme:
		_start_wave(wave + 1)
		return
	# 場所が変わるときは、紺の幕が斜めに走って画面を覆っている間に建て替える
	var veil := Fx.wipe_in(self, 0.32, 40)
	await get_tree().create_timer(0.34).timeout
	await get_tree().process_frame   # 覆いきった絵が出てから、重い建て替えに入る
	_build_arena(th)
	# 全員を中央の手前へ並べ直す
	var k := 0
	for f in party:
		f.global_position = Vector3((k - (party.size() - 1) * 0.5) * 2.0, 0, 5.0 + (0.0 if f == ctrl else 1.0))
		k += 1
	cam_yaw = OPEN_YAW
	_start_wave(wave + 1)
	await get_tree().process_frame
	await get_tree().process_frame
	Fx.wipe_out(veil)

func _start_wave(i: int) -> void:
	wave = i
	var w: Dictionary = wave_list[i]
	boss_wave = w.label == "BOSS"
	var n: int = w.enemies.size()
	for j in n:
		var e := Enemy.new().setup(w.enemies[j], self)
		add_child(e)
		var ang := -PI * 0.5 + (float(j) - (n - 1) * 0.5) * (0.55 if boss_wave else 0.75)
		var r := 7.0 if w.enemies[j] != "beast" else 9.0   # 始まった瞬間に、何と戦うのかが見える近さ
		e.position = Vector3(cos(ang) * r * 0.9, 0, sin(ang) * r - 1.0)
		e.rotation.y = 0.0
		if _arg("weak") != "":
			e.hp = int(e.max_hp * 0.12)
		# 仲間が少ないうちは敵を弱める（第1層はレン1人）
		var n_party: int = clamp(party.size(), 1, 4)
		var hp_k: float = [0.42, 0.68, 0.85, 1.0][n_party - 1]
		var atk_k: float = [0.72, 0.85, 0.95, 1.0][n_party - 1]
		# 1人で挑む巨獣は、通常攻撃の弱体化（v3）のぶん長引くので体力を控えめに（目安2分）
		if n_party == 1 and e.data.get("boss", false):
			hp_k *= 0.52
		e.max_hp = int(e.max_hp * hp_k); e.hp = e.max_hp
		e.atk = int(e.atk * atk_k)
		e.armor_max *= hp_k
		if calls:
			e.max_hp = int(e.max_hp * 1.7); e.hp = e.max_hp   # 術技を出し放題にしたぶんと、技を止めた後の稼ぎのぶん
			e.armor_max = 0.0   # 仲間コールではブレイクゲージを使わない（技を止めた回数で倒れる）
		e.armor = e.armor_max
		if "--weak" in OS.get_cmdline_user_args():
			e.max_hp = maxi(1, int(e.max_hp * 0.06)); e.hp = e.max_hp   # 確認用：すぐ倒れる
		if int(Game.encounter.get("tutorial", 0)) > 0:
			# 練習の相手は少し柔らかく、痛くない
			e.max_hp = int(e.max_hp * 0.8); e.hp = e.max_hp
			e.atk = int(e.atk * 0.6)
		e.died.connect(_on_enemy_died)
		enemies.append(e)
	hud.wave_banner(w.label)
	if i + 1 < wave_list.size():
		Creature.read_ahead(wave_list[i + 1].enemies.map(func(k): return D.ENEMIES[k].model))
	print("WAVE %d start t=%.1f" % [i, elapsed])
	if i == 1: chat_event("wave2")
	if boss_wave:
		chat_event("boss" if calls == null else "boss_call")
		Game.bgm("boss", -9)
		HitFeel.add_trauma(0.8)
	target = null

func _on_enemy_died(e) -> void:
	if target == e:
		target = null
	for f in party:
		f.boost = min(100.0, f.boost + 12.0)
	if _alive_enemies().is_empty():
		wave_clear_t = 1.6
		if wave + 1 >= wave_list.size():
			wave_clear_t = 1.15
			show_cam.finish(e)

func _on_party_died(f) -> void:
	if f == ctrl:
		var nx := _next_alive(ctrl)
		if nx:
			_set_controlled(nx, true)
	if _alive_party().is_empty():
		finished = true
		print("GAMEOVER t=%.1f wave=%d" % [elapsed, wave])
		hud.game_over()

func _alive_enemies() -> Array:
	return enemies.filter(func(e): return is_instance_valid(e) and not e.dead)

func _alive_party() -> Array:
	return party.filter(func(f): return not f.dead)

# ---------------- 操作キャラ
func _set_controlled(f: Fighter, say := true) -> void:
	if ctrl:
		ctrl.controlled = false
	ctrl = f
	f.controlled = true
	f.buffer = ""
	if say:
		tut_note("switch")
		chat_char("switch", f.cid)
		Fx.ring(f.global_position, f.data.color, 2.4, 0.4)
		Game.sfx("select", -6)
		hud.switch_flash(f)

func _next_alive(from: Fighter) -> Fighter:
	var i := party.find(from)
	for k in range(1, party.size() + 1):
		var c: Fighter = party[(i + k) % party.size()]
		if not c.dead:
			return c
	return null

func leader() -> Fighter:
	return ctrl

func cam_relative(v: Vector2) -> Vector3:
	var fwd := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	return right * v.x - fwd * v.y

# ---------------- 毎フレーム
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not finished:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cam_yaw -= ev.relative.x * 0.004
		cam_pitch = clamp(cam_pitch - ev.relative.y * 0.003, -1.0, 0.15)
		cam_lock = false
		cam_manual_t = 1.5
	elif ev.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

var _broke_test := false
func _process(delta: float) -> void:
	var real: float = delta / max(Engine.time_scale, 0.001)
	elapsed += real
	chat_cd -= real
	_camera(real)
	hud.refresh()
	if finished:
		if Input.is_action_just_pressed("restart") or Input.is_action_just_pressed("confirm"):
			Engine.time_scale = 1.0
			if not Game.encounter.is_empty():
				_back_to_field()
			else:
				get_tree().reload_current_scene()
		return
	enemies = enemies.filter(func(e): return is_instance_valid(e))
	if paused_for_cut:
		return
	combo_t -= delta
	if combo_t <= 0.0:
		combo = 0
		combo_dmg = 0
	if wave_clear_t > 0.0:
		wave_clear_t -= delta
		if wave_clear_t <= 0.0:
			wave_clear_t = -1.0
			for e in enemies:
				if is_instance_valid(e): e.queue_free()
			enemies.clear()
			if wave + 1 < wave_list.size():
				_next_wave()
			else:
				_victory()
				return
	if auto and "--dbg" in OS.get_cmdline_user_args() and int(elapsed) % 10 == 0 and int(elapsed) != int(elapsed - real):
		for e in _alive_enemies():
			print("DBG t=%d %s hp=%d/%d armor=%.1f ren hp=%d state=%s dist=%.1f" % [elapsed, e.kind if "kind" in e else "?", e.hp, e.max_hp, e.armor, ctrl.hp, ctrl.state, ctrl.global_position.distance_to(e.global_position)])
	# テスト：--winat=秒 でその時刻に勝利画面を出す（勝利画面の見た目の確認用）
	if auto and not finished and _arg("winat") != "" and elapsed >= float(_arg("winat")):
		_victory()
	# テスト：--breakat=秒 で装甲のある敵をその時刻にブレイクさせる（演出の確認用）
	if auto and not _broke_test and _arg("breakat") != "" and elapsed >= float(_arg("breakat")):
		_broke_test = true
		for e in _alive_enemies():
			if e.armor_max > 0.0 or (calls and e.kind in ["golem", "beast"]):
				e.break_armor(calls != null)
				if calls:
					calls._gather(e)
				break
	if auto:
		ctrl.controlled = false
		ctrl._ai(delta)
		ctrl.controlled = true
		_chain_test(delta)
	else:
		_player_commands()
	if calls:
		calls.step(real)
	else:
		_check_strike()
	_strike_marker()
	if strike_ready and (Input.is_action_just_pressed("strike") or (auto and _arg("strike") != "")):
		_do_strike()

func _player_commands() -> void:
	switch_cd -= get_process_delta_time()
	if calls == null and Input.is_action_just_pressed("switch") and switch_cd <= 0.0:
		switch_next()
	link_t -= get_process_delta_time()
	if link_t <= 0.0 and hud.link_on:
		hud.link_prompt(null)
	# R3：ロックオンの入り切り。ロック中は右スティックを倒した向きの敵へ切り替える
	if Input.is_action_just_pressed("lock"):
		if cam_lock:
			cam_lock = false
			Game.sfx("select", -14, 0.8)
		else:
			if target == null or not is_instance_valid(target) or target.dead:
				_cycle_target()
			cam_lock = true
			tut_note("lock")
			Game.sfx("select", -12, 1.3)
	if Input.is_action_pressed("cam_left"):
		cam_yaw += 2.0 * get_process_delta_time() / max(Engine.time_scale, 0.001); cam_manual_t = 1.5
	if Input.is_action_pressed("cam_right"):
		cam_yaw -= 2.0 * get_process_delta_time() / max(Engine.time_scale, 0.001); cam_manual_t = 1.5
	var rs := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	var dt: float = get_process_delta_time() / max(Engine.time_scale, 0.001)
	lock_flick -= dt
	if cam_lock:
		# ロック中：右スティックを倒すと、その向き（画面の左右）の敵へロックを移す
		if rs.length() > 0.6 and lock_flick <= 0.0:
			_flick_target(rs)
			lock_flick = 0.35
		elif rs.length() < 0.3:
			lock_flick = min(lock_flick, 0.0)
	elif rs.length() > 0.15:
		# 右スティック：自由にカメラ。前に倒すと見上げる
		cam_yaw -= rs.x * 3.0 * dt
		cam_pitch = clamp(cam_pitch - rs.y * 1.6 * dt, -1.0, 0.15)
		cam_manual_t = 1.5

# 交代（ゼンレスゾーンゼロ風）：次の仲間が敵の前へ飛び込み、交代攻撃を出してそのまま操作キャラになる
# 交代攻撃は各自のブースト技（突進止め・詠唱止め・撃ち落とし・装甲割り）。ゲージがたまっていれば出る
func switch_next() -> void:
	var nx := _next_alive(ctrl)
	if nx == null or nx == ctrl or nx.state == "boost":
		return
	var prev := ctrl
	switch_cd = 0.35
	stats.switches += 1
	var tg: Node3D = target if target and is_instance_valid(target) and not target.dead else pick_target(prev)
	# 回避の直後に交代すると「援護」：入ってくる仲間の交代攻撃が強くなる
	var assist: bool = prev.state == "dodge" or prev.counter_bonus > 0.0
	# 術技チェーンを撃ち切った直後なら「連携交代」：ゲージがなくても交代攻撃が出て、AG も1段もらえる
	var link := link_t > 0.0
	link_t = 0.0
	hud.link_prompt(null)
	_set_controlled(nx)
	if auto: print("SWITCH %s->%s boost=%d link=%s t=%.1f" % [prev.cid, nx.cid, nx.boost, link, elapsed])
	if link:
		stats.links += 1
		tut_note("link")
		nx.gain_ag(1.0)
	if tg and (nx.boost >= 100.0 or link) and tg.global_position.distance_to(nx.global_position) < 30.0:
		assist_word = "連携交代" if link else "援護"
		_assist_attack(nx, tg, false, assist or link)
	# 抜けた仲間は少し下がって構え直す
	prev.state = "free" if prev.state != "dodge" else prev.state

# テスト：--chaintest で「□でAGをためる→△で術技チェーン→連携交代」を繰り返す
var _ct := 0.0
func _chain_test(delta: float) -> void:
	if not "--chaintest" in OS.get_cmdline_user_args() or _alive_enemies().is_empty():
		return
	var prev := _ct
	_ct += delta
	var ph := fmod(_ct, 5.0)
	var pp := fmod(prev, 5.0)
	for at in [0.1, 0.45, 0.8, 1.15, 1.5]:
		if pp < at and ph >= at:
			ctrl.press("attack")
	for at in [2.0, 2.6, 3.2]:
		if pp < at and ph >= at:
			ctrl.press("arte")
	if pp < 4.2 and ph >= 4.2 and link_t > 0.0:
		switch_next()

func _auto_boost_for_tests() -> void:
	if not auto:
		return
	for f in party:
		if f != ctrl and f.boost >= 100.0 and randf() < 0.01:
			try_boost(f)

func _cycle_target() -> void:
	var list := _alive_enemies()
	if list.is_empty():
		return
	tut_note("lock")
	list.sort_custom(func(a, b): return a.global_position.distance_to(ctrl.global_position) < b.global_position.distance_to(ctrl.global_position))
	var i := list.find(target)
	target = list[(i + 1) % list.size()]
	Game.sfx("select", -12, 1.3)

# ロック中の切り替え：画面上でスティックを倒した向きにいちばん近い敵
func _flick_target(rs: Vector2) -> void:
	var best: Node3D = null
	var bs := -1e9
	var cur_sp: Vector2 = cam.unproject_position(target.center()) if target and is_instance_valid(target) else Vector2(640, 360)
	for e in _alive_enemies():
		if e == target or cam.is_position_behind(e.center()):
			continue
		var d: Vector2 = cam.unproject_position(e.center()) - cur_sp
		if d.length() < 1.0:
			continue
		var score: float = d.normalized().dot(rs.normalized()) * 2.0 - d.length() / 900.0
		if score > bs and d.normalized().dot(rs.normalized()) > 0.2:
			bs = score; best = e
	if best:
		target = best
		Game.sfx("select", -12, 1.5)

func pick_target(f: Fighter) -> Node3D:
	if f == ctrl and target and is_instance_valid(target) and not target.dead:
		return target
	var best: Node3D = null
	var bd := 1e9
	for e in _alive_enemies():
		var d := f.global_position.distance_to(e.global_position)
		# 前方の敵を優先
		var to: Vector3 = e.global_position - f.global_position
		to.y = 0
		if f.move_in.length() > 0.2 and to.length() > 0.1:
			d *= 1.0 + 0.6 * (1.0 - f.move_in.normalized().dot(to.normalized()))
		if d < bd:
			bd = d; best = e
	if f == ctrl:
		target = best
	return best

func ai_target(f: Fighter) -> Node3D:
	if tut_solo and f != ctrl:
		return null
	var list := _alive_enemies()
	if list.is_empty():
		return null
	# ブレイクした敵がいれば、みんなで畳みかける
	for e in list:
		if e.armor_broken > 0.0:
			return e
	if f.target and is_instance_valid(f.target) and not f.target.dead and randf() > 0.01:
		return f.target
	if target and is_instance_valid(target) and not target.dead and randf() < 0.5:
		return target
	return list[randi() % list.size()]

func enemy_pick_target(e: Enemy) -> Node3D:
	if tut_solo and not ctrl.dead:
		return ctrl
	var best: Node3D = null
	var bd := 1e9
	for f in _alive_party():
		var d: float = e.global_position.distance_to(f.global_position) * randf_range(0.7, 1.3)
		if f == ctrl: d *= 0.75
		if d < bd:
			bd = d; best = f
	return best

func enemy_can_attack(e: Enemy) -> bool:
	var n := 0
	for o in _alive_enemies():
		if o != e and o.state in ["windup", "active"]:
			n += 1
	return n < (2 if wave < 2 else 1)

func danger_escape(f: Fighter) -> Vector3:
	var out := Vector3.ZERO
	for e in _alive_enemies():
		if e.danger_for(f.global_position):
			var c: Vector3 = e.atk_origin + e.atk_dir * float(e.atk_cur.get("offset", 0.0))
			var away := f.global_position - c
			away.y = 0
			if e.atk_cur.shape == "line":
				away = e.atk_dir.cross(Vector3.UP) * sign(away.dot(e.atk_dir.cross(Vector3.UP)) + 0.001)
			out += away.normalized()
	return out.normalized() if out.length() > 0.01 else Vector3.ZERO

func danger_soon(f: Fighter) -> bool:
	for e in _alive_enemies():
		if e.danger_for(f.global_position) and e.time_to_hit() < 0.35:
			return true
	return false

func party_needs_heal() -> bool:
	for f in _alive_party():
		if f.hp < f.max_hp * 0.45:
			return true
	return false

# ---------------- 当たりの解決（すべての手応えはここから出す：impact-hit-feedback の「ひとつの審判」）
func resolve_hit(att: Fighter, e: Enemy, power: float, cls: String, kb: Vector3, launch: float, col: Color, from_proj := false) -> void:
	if e.dead:
		return
	var mult := 1.0
	if e.is_flying() and not from_proj and att.data.role in ["melee", "brawler"] and launch <= 0.0:
		mult *= 0.45
	if att.counter_bonus > 0.0:
		cls = "crit"
		mult *= 1.6
	if e.armor > 0.0 and e.armor_broken <= 0.0:
		mult *= 0.55
	# 通常攻撃は AG をためるためのもの：ダメージは控えめ（術技の 1/3 程度）で、ブレイクゲージは削れない
	var normal: bool = not att.cur_is_arte and att.state != "boost"
	if normal:
		mult *= 0.34 if calls == null else 0.5
		att.gain_ag(0.25 if att == ctrl else 0.12)
	# ブレイク中はチャンス：ダメージ 1.5 倍。仲間コールでは、技を止めた直後と総攻撃を大きな稼ぎどころにする
	if e.armor_broken > 0.0:
		mult *= 1.5 if calls == null else 2.4
	elif calls and calls.is_open(e):
		mult *= 1.7
	var dmg := int(att.atk * power * 1.5 * mult * randf_range(0.92, 1.08))
	if cls == "heavy": dmg = int(dmg * 1.15)
	var brk := 0.0 if normal else ((4.0 if cls in ["heavy", "crit"] else 1.2) / 3.0)
	e.on_hit(dmg, kb, launch, cls, brk)
	if att == ctrl:
		tut_note("hit")
	combo += 1
	combo_t = 2.2
	combo_dmg += dmg
	max_combo = max(max_combo, combo)
	att.boost = min(100.0, att.boost + 1.6)
	for f in party:
		if f != att: f.boost = min(100.0, f.boost + 0.35)
	var hp_pos := e.center() + Vector3(0, 0.4, 0)
	var big := cls in ["heavy", "crit"]
	var nsize := (70 if big else 54) if att == ctrl else (46 if big else 34)
	# ダメージ数字は操作キャラの分だけ（仲間の分まで出すと誰の攻撃か分からなくなる）
	if att == ctrl or att.state == "boost":
		Fx.number(hp_pos, str(dmg) if not big else str(dmg) + "!!", Color(1, 0.96, 0.88) if not big else Color(1, 0.84, 0.36), nsize, 0.8)
	Fx.sparks(e.center(), col.lerp(Color.WHITE, 0.4), 6 if not big else 12, 7.0)
	Fx.burst(e.center(), col, 0.6 if not big else 1.1, 0.12)
	var kind := cls
	if e.dead:
		kind = "kill" if _alive_enemies().is_empty() else "heavy"
	# ヒットストップはしない（敵の予兆の時間がずれて、ジャスト回避の手応えが狂うため）。揺れと振動だけ
	if kind == "kill":
		HitFeel.hit("kill", [e], combo)
	elif att == ctrl:
		HitFeel.impact(kind if kind in HitFeel.BUDGET else "light")
		if big: post_pulse = 1.0
	elif big:
		HitFeel.add_trauma(0.2)
	# 打撃音は武器で分ける（剣＝斬撃、拳＝打撃、弾と術は従来の音）
	var snd := "hit_heavy" if big else "hit"
	if not from_proj and att.data.role in ["melee", "caster"]:
		snd = "hit_slash_heavy" if big else "hit_slash"
	elif not from_proj and att.data.role == "brawler":
		snd = "hit_punch_heavy" if big else "hit_punch"
	Game.sfx(snd, -6 if att == ctrl else -12, 1.0 + min(combo, 20) * 0.012)
	if cls == "crit":
		Game.sfx("crit", -8 if att == ctrl else -14)
	# 飛ぶ敵に剣や拳が効きにくいときだけ。ソナがいない編成では出さない
	var has_sona := party.any(func(f): return f.cid == "sona" and f.alive())
	if e.is_flying() and not from_proj and att == ctrl and att.data.role in ["melee", "brawler"] and has_sona and calls == null and randf() < 0.15:
		hud.hint("飛ぶ敵には R1 でソナに交代", Color(1.0, 0.94, 0.8))

# AG が1段たまった（満タンなら強く光る）
func on_ag_step(f: Fighter, n: int, full: bool) -> void:
	if f != ctrl or calls:
		return
	var col: Color = f.data.color.lerp(Color.WHITE, 0.3)
	Fx.ring(f.global_position, col, 1.4 + n * 0.4, 0.22)
	Game.sfx("charge", -12 if not full else -7, 0.9 + n * 0.15)
	hud.charge_pulse(n, full)
	tut_note("ag")

# 術技チェーンの n 発目（last=AG を使い切った）
func on_chain(f: Fighter, n: int, last: bool) -> void:
	if auto: print("CHAIN %s %d%s t=%.1f" % [f.cid, n, " last" if last else "", elapsed])
	if n == 1:
		if f == ctrl:
			stats.chains += 1
			tut_note("arte")
		# 共闘：操作キャラが術技を出すと、AG の残っている仲間が同じ敵へ追撃する
		if f == ctrl:
			_ally_follow(f)
	if n >= 2 and f == ctrl:
		tut_note("chain")
	if last and n >= 2 and f == ctrl:
		Fx.number(f.center() + Vector3(0, 1.4, 0), "フィニッシュ！", Color(1.0, 0.85, 0.4), 44, 0.8)
		HitFeel.add_trauma(0.3)

# 術技チェーンを撃ち切った：すぐ R1 で「連携交代」（次の仲間が強化された交代攻撃で入る）
func on_chain_end(f: Fighter, n: int) -> void:
	if calls or f != ctrl or f.ag >= 1.0 or n < 1 or _next_alive(f) == null or _next_alive(f) == f:
		return
	link_t = 1.6
	hud.link_prompt(_next_alive(f))
	if auto: print("LINK window %s n=%d t=%.1f" % [f.cid, n, elapsed])

# 共闘の追撃：仲間の1人が、操作キャラの狙う敵へ術技を重ねる
func _ally_follow(f: Fighter) -> void:
	var tg: Node3D = target if target and is_instance_valid(target) and not target.dead else pick_target(f)
	if tg == null:
		return
	var best: Fighter = null
	for a in _alive_party():
		if a == f or a.state != "free" or a.ag < 1.0 or tut_solo:
			continue
		if best == null or a.global_position.distance_to(tg.global_position) < best.global_position.distance_to(tg.global_position):
			best = a
	if best == null:
		return
	var who := best
	get_tree().create_timer(0.35).timeout.connect(func():
		if who.dead or who.state != "free" or tg == null or not is_instance_valid(tg) or tg.dead:
			return
		who.target = tg
		var idx: int = randi() % who.data.artes.size()
		if who.cid == "sona" and idx == 1:
			idx = 0
		if who._try_action("arte%d" % (idx + 1)):
			stats.follows += 1
			popup("%s 追撃！" % who.disp_name, who.data.color.lerp(Color.WHITE, 0.3), who.center() + Vector3(0, 1.2, 0))
			if randf() < 0.3: chat_char("boost", who.cid))

# ブレイク：大きなチャンス。画面全体で知らせ、仲間も集まって畳みかける
func on_break(e: Enemy) -> void:
	stats.breaks += 1
	if auto: print("BREAK %s t=%.1f" % [e.kind, elapsed])
	HitFeel.slow_mo(0.25, 0.5)
	HitFeel.add_trauma(0.8)
	post_pulse = 1.0
	Fx.ring(e.global_position, Color(1.0, 0.85, 0.3), 9.0, 0.5)
	Fx.burst(e.center(), Color(1.0, 0.95, 0.6), 3.0, 0.35)
	Fx.sparks(e.center(), Color(1.0, 0.85, 0.3), 30, 10.0)
	Game.sfx("shatter", -2)
	Game.sfx("link", -6, 1.2)
	hud.break_banner(e)
	for a in _alive_party():
		if a != ctrl:
			a.target = e
	chat_event("counter")

func tut_note(key: String) -> void:
	if tut:
		tut.note(key)

func enemy_hits(e: Enemy, f: Fighter, power: float) -> void:
	if f.dead:
		return
	if f.invuln > 0.0:
		if f.perfect_window > 0.0 and f == ctrl:
			f.perfect_window = 0.0
			f.counter_bonus = 1.6
			f.fill_ag()
			stats.perfect += 1
			tut_note("just_dodge")
			if calls:
				calls.on_just(e)
			popup("ジャスト回避！" if calls else "ジャスト回避！ AG MAX", Color(0.6, 0.95, 1.0), f.center() + Vector3(0, 0.6, 0))
			HitFeel.hit("perfect", [e], 0)
			Game.sfx("just", -2)
		return
	var dmg := int(e.atk * power * randf_range(0.9, 1.1))
	var kb := f.global_position - e.global_position
	kb.y = 0
	f.on_hit(dmg, kb.normalized() * (1.6 if power > 1.2 else 0.8), "heavy" if power >= 1.3 else "light")
	Fx.number(f.center() + Vector3(0, 0.5, 0), str(dmg), Color(1.0, 0.45, 0.4), 56)
	Fx.sparks(f.center(), Color(1, 0.5, 0.4), 6, 5.0)
	if f == ctrl:
		HitFeel.impact("heavy" if power >= 1.3 else "light")
		HitFeel.add_trauma(0.7)
	Game.sfx("hit_heavy" if power >= 1.3 else "hit", -8, 0.85)

func on_enemy_windup(e: Enemy, a: Dictionary) -> void:
	if calls:
		calls.on_windup(e, a)
	elif a.get("counterable", false):
		var ren: Fighter = party[0]
		if not ren.dead and ren.boost >= 100.0 and ren != ctrl:
			hud.hint("突進はレンの交代攻撃(蒼破刃)で止められる！", ren.data.color)

# ---------------- 飛び道具・範囲術
func spawn_projectile(att: Fighter, from: Vector3, dir: Vector3, pj: Dictionary, power: float, cls: String, col: Color, tg: Node3D) -> void:
	var p := Projectile.new()
	p.add_to_group("projectile")
	p.setup(att, from, dir, pj, power, cls, col, tg)
	add_child(p)
	projectiles.append(p)

func area_attack(att: Fighter, pos: Vector3, at: Dictionary, power: float, cls: String, col: Color) -> void:
	var r: float = at.radius
	match at.shape:
		"ice":
			for k in 6:
				var o := Vector3(randf_range(-r, r), 0, randf_range(-r, r)) * 0.6
				_spike(pos + o, col)
			Game.sfx("shatter", -8, 1.3)
		"bolt":
			Fx.bolt(pos, col, 14.0)
			Fx.pillar(pos, col, 0.6, 14.0, 0.35)
			Fx.ring(pos, col, r * 2.5, 0.3)
			Game.sfx("explode", -8, 1.5)
			HitFeel.add_trauma(0.35)
		_:
			Fx.ring(pos, col, r * 2.0, 0.3)
	Fx.ring(pos, col, r * 2.0, 0.3)
	for e in _alive_enemies():
		var d := Vector2(e.global_position.x - pos.x, e.global_position.z - pos.z).length()
		if d <= r + e.radius:
			var kb: Vector3 = (e.global_position - pos)
			kb.y = 0
			resolve_hit(att, e, power, cls, kb.normalized() * 0.6, 0.0, col, true)

static var _ice_mesh: ArrayMesh
static var _ice_mat: StandardMaterial3D

# 氷の結晶：面ごとに明・中・影の3色で塗り分けた、六角の柱（高さ1、半径1の比で作り、使う所で伸ばす）
static func _ice() -> ArrayMesh:
	if _ice_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tone := [Color(0.93, 0.98, 1.0), Color(0.62, 0.86, 0.97), Color(0.30, 0.55, 0.82), Color(0.18, 0.33, 0.62), Color(0.40, 0.68, 0.90), Color(0.78, 0.94, 1.0)]
		var tri := func(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
			for v: Vector3 in [a, b, c]:
				st.set_color(col)
				st.add_vertex(v)
		for k in 6:
			var a0 := TAU * k / 6.0
			var a1 := TAU * (k + 1) / 6.0
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var hi := Vector3(0, 0.44 if k % 2 == 0 else 0.30, 0)
			tri.call(d0 * 0.45, d0 + hi, d1 + hi, tone[k])
			tri.call(d0 * 0.45, d1 + hi, d1 * 0.45, tone[k])
			tri.call(d0 + hi, Vector3(0.2, 1.0, 0.1), d1 + hi, tone[(k + 5) % 6])
		_ice_mesh = st.commit()
		_ice_mat = StandardMaterial3D.new()
		_ice_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ice_mat.vertex_color_use_as_albedo = true
		_ice_mat.vertex_color_is_srgb = true
		_ice_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _ice_mesh

func _spike(p: Vector3, _col: Color) -> void:
	var root := Node3D.new()
	root.add_to_group("battle_fx")
	add_child(root)
	root.global_position = p
	root.rotation.y = randf() * TAU
	for k in 4:   # 真ん中に高い1本、周りに外へ傾いた低い3本
		var mi := MeshInstance3D.new()
		mi.mesh = _ice()
		mi.material_override = _ice_mat
		root.add_child(mi)
		var a := TAU * k / 3.0
		var hgt := randf_range(1.6, 2.2) if k == 0 else randf_range(0.8, 1.5)
		var w := 0.25 if k == 0 else 0.17
		mi.position = Vector3.ZERO if k == 0 else Vector3(cos(a), 0, sin(a)) * 0.10
		mi.basis = Basis(Vector3(sin(a), 0, -cos(a)), randf_range(-0.2, 0.2) if k == 0 else randf_range(0.45, 0.8)) * Basis.from_scale(Vector3(w, hgt, w))
	root.scale = Vector3(1.0, 0.01, 1.0)
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.4)
	tw.tween_property(root, "scale", Vector3(0.6, 0.01, 0.6), 0.2)
	tw.tween_callback(root.queue_free)

# ---------------- ブースト攻撃（仲間を呼んで弱点を突く）
func try_boost(f: Fighter) -> void:
	if f == ctrl or f.dead or f.boost < 100.0 or f.state == "boost":
		if f != ctrl and not f.dead and f.boost < 100.0:
			hud.hint("%sのブーストゲージがまだ溜まっていない" % f.disp_name, Color(0.8, 0.8, 0.8))
		return
	var tg: Node3D = target if target and is_instance_valid(target) and not target.dead else pick_target(ctrl)
	if tg == null:
		return
	_assist_attack(f, tg, true, false)

func _assist_attack(f: Fighter, tg: Node3D, cut: bool, assist: bool) -> void:
	f.boost = 0.0
	stats.boosts += 1
	tut_note("boost")
	var b: Dictionary = f.data.boost
	if cut:
		hud.cutin(f, b.name)
		Game.sfx("cutin", -4)
	else:
		hud.arte_name(f, ((assist_word + "・") if assist else "") + b.name, b.color)
		Game.sfx("cutin", -8, 1.2)
	if assist:
		HitFeel.add_trauma(0.35)
	assist_word = "援護"
	f.assist_mul = 1.6 if assist else 1.0
	chat_char("boost", f.cid)
	f.state = "boost"
	f.st_t = 0.0
	var side := (tg.global_position - ctrl.global_position).normalized().cross(Vector3.UP)
	var p: Vector3 = tg.global_position + side * (tg.radius + 2.0) * (1 if randf() < 0.5 else -1)
	if f.data.role in ["caster", "gunner"]:
		p = tg.global_position + (ctrl.global_position - tg.global_position).normalized() * (tg.radius + 6.0) + side * 2.0
	Fx.burst(f.center(), b.color, 1.2, 0.2)
	# 戦闘の輪の外（背の高い草むら）へは飛び込まない
	var flat := Vector2(p.x, p.z)
	if flat.length() > arena_radius - 5.0:
		flat = flat.normalized() * (arena_radius - 5.0)
		p = Vector3(flat.x, 0, flat.y)
	f.global_position = Vector3(p.x, 0, p.z)
	f.face_dir(f.flat_dir_to(tg.global_position), 1.0)
	Fx.burst(f.center(), b.color, 1.4, 0.25)
	var tw := create_tween()
	match f.cid:
		"ren":
			f.body.play("atk3", 0.5, 0.14)
			f.vel = f.forward() * 14.0
			tw.tween_interval(0.14)
			tw.tween_callback(func():
				var tr: ArrayMesh = f.body.trail_mesh()
				if tr: Fx.blade(f.body.global_transform, tr, b.color)
				_boost_hit(f, tg, 2.2, "charger"))
		"angie":
			f.body.play("release", 0.6)
			tw.tween_interval(0.2)
			tw.tween_callback(func():
				Fx.fire_pillar(tg.global_position, 2.4, 5.5, 0.9)
				Fx.ring(tg.global_position, b.color, 6.0, 0.35)
				Game.sfx("explode", -4)
				for e in _alive_enemies():
					if e.global_position.distance_to(tg.global_position) < 4.5 + e.radius:
						_boost_hit(f, e, 1.4, "windup"))
		"sona":
			f.body.play("shoot", 0.7)
			for k in 4:
				tw.tween_interval(0.08)
				tw.tween_callback(func():
					Fx.burst(f.body.muzzle(k % 2 == 1), b.color, 0.5, 0.1)
					Fx.sparks(tg.center(), b.color, 5, 6.0)
					Game.sfx("shot", -6))
			tw.tween_callback(func(): _boost_hit(f, tg, 1.8, "flier"))
		"john":
			f.body.play("burst", 0.6)
			f.vel = f.forward() * 10.0
			tw.tween_interval(0.18)
			tw.tween_callback(func():
				Fx.ring(tg.center(), b.color, 4.0, 0.3, false)
				_boost_hit(f, tg, 2.0, "armor"))
	tw.tween_interval(0.5)
	tw.tween_callback(func(): if f.state == "boost": f.state = "free")

func _boost_hit(f: Fighter, e: Enemy, power: float, counter: String) -> void:
	if e == null or not is_instance_valid(e) or e.dead:
		return
	var hit_counter := false
	match counter:
		"charger":
			if e.counter_ok:
				hit_counter = true
				e.down = 3.0
				e._cancel_attack()
		"windup":
			if e.state == "windup":
				hit_counter = true
				e._cancel_attack()
				e.stun = 2.2
		"flier":
			if e.is_flying():
				hit_counter = true
				e.shoot_down()
		"armor":
			if e.armor > 0.0 and e.armor_broken <= 0.0:
				hit_counter = true
				e.break_armor(true)
	var kb := (e.global_position - f.global_position)
	kb.y = 0
	power *= f.assist_mul
	resolve_hit(f, e, power * (1.5 if hit_counter else 1.0), "crit" if hit_counter else "heavy", kb.normalized() * 2.0, 0.0, f.data.boost.color, true)
	HitFeel.impact("crit" if hit_counter else "heavy")
	if hit_counter:
		stats.counters += 1
		var word: String = {"charger": "突進つぶし！", "windup": "詠唱つぶし！", "flier": "撃墜！", "armor": "装甲破壊！"}[counter]
		if calls == null: popup(word, f.data.boost.color, e.center() + Vector3(0, 1.0, 0))
		if randf() < 0.6:
			chat_event("counter")

# ---------------- 連携フィニッシュ
func _check_strike() -> void:
	strike_ready = null
	strike_cd -= get_physics_process_delta_time()
	if ctrl.dead or strike_cd > 0.0:
		return
	var best: Fighter = null
	for f in _alive_party():
		if f != ctrl and (best == null or f.boost > best.boost):
			best = f
	if best == null:
		return
	for e in _alive_enemies():
		if e.strike_done and not e.data.get("boss", false):
			continue
		var ok := false
		if e.armor_broken > 0.0 and e.down > 0.0:
			ok = true
		elif not e.data.get("boss", false):
			ok = e.hp <= e.max_hp * 0.3 and e.combo_taken >= 10
		if ok and e.global_position.distance_to(ctrl.global_position) < 14.0:
			strike_ready = e
			strike_partner = best
			return

func strike_name(a: String, b: String) -> String:
	if D.STRIKES.has(a + "+" + b): return D.STRIKES[a + "+" + b]
	if D.STRIKES.has(b + "+" + a): return D.STRIKES[b + "+" + a]
	return "連携フィニッシュ"

# short：二人技。戦いの流れを止めないよう短く、とどめではなく大ダメージ
func _do_strike(short := false) -> void:
	var e: Enemy = strike_ready
	var p := strike_partner
	var a := ctrl
	strike_ready = null
	strike_cd = 12.0
	e.strike_done = e.strike_done or not short
	stats.strikes += 1
	tut_note("strike")
	paused_for_cut = true
	Engine.time_scale = 1.0
	var nm := strike_name(a.cid, p.cid)
	hud.strike_cut(a, p, nm)
	Game.sfx("link", -2)
	var c := e.global_position
	var dir := (a.global_position - c)
	dir.y = 0
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.BACK
	var side := dir.cross(Vector3.UP)
	var reach := e.radius + (3.4 if short and e.kind == "beast" else 1.8)   # 巨獣は頭が前へ出ているぶん離れる
	a.global_position = c + dir * reach + side * 1.2
	p.global_position = c + dir * reach - side * 1.2
	if p.data.role in ["caster", "gunner"]:
		p.global_position = c + dir * (reach + (1.2 if short else 3.0)) - side * 2.0
	a.face_dir(a.flat_dir_to(c), 1.0)
	p.face_dir(p.flat_dir_to(c), 1.0)
	# 二人と敵が必ず入るよう、間の点を真横に近い角度から見る
	var mid: Vector3 = e.center().lerp((a.global_position + p.global_position) * 0.5 + Vector3(0, 1.0, 0), 0.45)
	cut_cam = {"center": mid if short else e.center(), "yaw": atan2(dir.x, dir.z) + (1.15 if short else 0.9), "dist": 6.5 + e.radius, "t": 0.0}
	if short:
		cut_cam["cast"] = [a, p]
		hud.chat_t = 0.0
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_IDLE)
	tw.tween_interval(0.38 if short else 0.55)
	for k in (4 if short else 6):
		var who: Fighter = a if k % 2 == 0 else p
		tw.tween_callback(func():
			who.body.play(_strike_anim(who, k), 0.4, 0.1))
		tw.tween_interval(0.1)   # 振りかぶって、武器が届いた瞬間に当たりの絵を出す
		tw.tween_callback(func():
			var col: Color = who.data.color
			var xf := Transform3D(who.global_basis, who.global_position + Vector3(0, 1.1, 0))
			var tr: ArrayMesh = who.body.trail_mesh()
			if tr:
				Fx.blade(who.body.global_transform, tr, col)
			elif who.data.role in ["melee", "brawler"]:
				Fx.slash(xf, col, 2.4, 2.6, randf_range(-1.0, 2.5), 0.8, 0.2)
			else:
				Fx.pillar(e.global_position, col, 1.2, 8.0, 0.4)
			Fx.sparks(e.center(), col, 10, 8.0)
			Fx.burst(e.center(), col, 1.4, 0.15)
			e.body.hit_flash()
			Game.sfx("hit_heavy" if k % 2 == 0 else "crit", -4, 1.0 + k * 0.05)
			HitFeel.add_trauma(0.45))
		tw.tween_interval(0.12)
	tw.tween_interval(0.08 if short else 0.25)
	tw.tween_callback(func():
		a.body.play("rise", 0.7, 0.35)
		p.body.play("release" if p.data.role != "brawler" else "upper", 0.6))
	tw.tween_interval(0.35)
	tw.tween_callback(func():
		Fx.pillar(e.global_position, Color(1, 0.95, 0.7), e.radius + 1.0, 16.0, 0.9)
		Fx.ring(e.global_position, Color(1, 0.85, 0.5), 12.0, 0.6)
		Fx.burst(e.center(), Color(1, 1, 0.9), 4.0, 0.4)
		Game.sfx("explode", 0)
		var dmg: int
		if e.data.get("boss", false):
			dmg = int(e.max_hp * (0.05 if short else 0.1))
		elif short:
			dmg = int(e.max_hp * 0.4)
		else:
			dmg = e.hp + 1
		e.on_hit(dmg, Vector3.ZERO, 0.0, "heavy")
		Fx.number(e.center() + Vector3(0, 1.2, 0), str(dmg), Color(1, 0.8, 0.3), 110, 1.4)
		combo += 1
		combo_dmg += dmg
		max_combo = max(max_combo, combo)
		combo_t = 3.0
		paused_for_cut = false
		HitFeel.hit("kill" if e.dead or not short else "perfect", [e], 0)
		hud.strike_end()
		cut_cam = {}
		if randf() < 0.8: chat_event("strike"))

var cut_cam := {}
var strike_cd := 0.0
var strike_mark: Label3D

func _strike_anim(f: Fighter, k: int) -> String:
	match f.data.role:
		"melee": return ["atk1", "atk2", "atk3"][k % 3]
		"brawler": return ["atk1", "atk2", "atk4"][k % 3]
		"gunner": return "shoot"
	return "release"

# ---------------- 勝利
func _victory() -> void:
	finished = true
	tut_note("win")
	if calls: print("CALLS ", calls.stats)
	print("VICTORY t=%.1f stats=%s maxcombo=%d hp=%s" % [elapsed, stats, max_combo, party.map(func(f): return f.hp)])
	Game.bgm("victory", -6)
	for f in _alive_party():
		f.state = "free"
		f.move_in = Vector3.ZERO
		f.body.stance = false
		f.set_physics_process(false)
	show_cam.win(_alive_party())
	get_tree().call_group("battle_fx", "queue_free")   # 勝利の画に、出しかけの術が残らないように
	hud.victory()
	if not Game.encounter.is_empty():
		# フィールドから来た戦闘：勝ったら少し余韻を見せて元の場所へ戻る
		Game.defeated[Game.encounter.id] = true
		get_tree().create_timer(5.5, true, false, true).timeout.connect(_back_to_field)
	var lines: Array = _present(D.CHATS.victory + D.CHATS.victory_few)
	var tw := create_tween()
	for l in lines:
		tw.tween_callback(func(): hud.chat(l[0], l[1]))
		tw.tween_interval(1.8)

func _back_to_field() -> void:
	if not is_inside_tree() or get_meta("leaving", false):
		return
	set_meta("leaving", true)
	Engine.time_scale = 1.0
	Fx.wipe_in(self, 0.32)
	await get_tree().create_timer(0.36).timeout
	Game.encounter = {}
	get_tree().change_scene_to_file(Game.field_scene())

# ---------------- 掛け合い
func chat_event(key: String) -> void:
	if not D.CHATS.has(key):
		return
	var lines := _present(D.CHATS[key] + D.CHATS.get(key + "_few", []))
	if not lines.is_empty():
		_play_chat(lines)

# まだ仲間になっていないキャラの声は出さない。全員がその場にいる掛け合いを優先し、無ければ少人数用から選ぶ
func _present(sets: Array) -> Array:
	var here := ["pots"]   # ポッツは最初からついてくる
	for f in party:
		here.append(f.cid)
	var full := []
	var few := []
	for v in sets:
		var ls: Array = v if v[0] is Array else [v]
		if ls.all(func(l): return l[0] in here):
			(few if ls.any(func(l): return l[0] == "pots") else full).append(ls)
	var pool: Array = few if party.size() < 3 and not few.is_empty() else full
	return pool[randi() % pool.size()] if not pool.is_empty() else []

func chat_char(key: String, cid: String) -> void:
	var v: Dictionary = D.CHATS[key]
	if v.has(cid):
		_play_chat(v[cid])

func _play_chat(lines: Array) -> void:
	if chat_cd > 0.0 and lines.size() == 1:
		return
	chat_cd = 3.0
	var tw := create_tween()
	for l in lines:
		tw.tween_callback(func(): hud.chat(l[0], l[1]))
		tw.tween_interval(1.6)

# ---------------- HUD への窓口
func arte_name(f: Fighter, nm: String, col: Color) -> void:
	hud.arte_name(f, nm, col)
	# 術技を出した瞬間、操作キャラならカメラを少し寄せる（ばねで0.6秒ほどで戻る）
	if f == ctrl:
		HitFeel.fov_kick(-4.5)

func banner(text: String, col: Color) -> void:
	hud.hint(text, col)

func popup(text: String, col: Color, at: Vector3) -> void:
	Fx.number(at, text, col, 80, 1.0)

func toast_small(f: Fighter, text: String) -> void:
	if f == ctrl:
		hud.hint(text, Color(0.8, 0.8, 0.85))

# ---------------- カメラ（三人称。ロック対象が画面に入るよう少しずつ回る）
func _camera(dt: float) -> void:
	if show_cam.step(dt, cam):
		return
	if not cut_cam.is_empty():
		cut_cam.t += dt
		var yaw: float = cut_cam.yaw + cut_cam.t * 0.5
		var c: Vector3 = cut_cam.center
		var pos: Vector3 = c + Vector3(sin(yaw), 0, cos(yaw)) * cut_cam.dist + Vector3(0, 1.6, 0)
		cam.global_position = cam.global_position.lerp(pos, 1.0 - exp(-dt * 8.0))
		cam.look_at(c, Vector3.UP)
		cam.rotation.z += HitFeel.roll
		for pf in party:
			pf.body.visible = not cut_cam.has("cast") or pf in cut_cam.cast   # 直前に隠れていた仲間も必ず見せる。二人技はその二人だけ
		return
	cam_manual_t -= dt
	var f: Vector3 = ctrl.global_position
	var tg: Node3D = target if target and is_instance_valid(target) and not target.dead else null
	if tg == null and not auto:
		tg = pick_target(ctrl) if not _alive_enemies().is_empty() else null
	var focus := f + Vector3(0, 1.3, 0)
	if tg:
		var mid: Vector3 = tg.global_position
		var d := f.distance_to(mid)
		focus = focus.lerp(Vector3(mid.x, 1.3, mid.z), clamp(0.35 - d * 0.01, 0.1, 0.35))
		if cam_lock and cam_manual_t <= 0.0:
			var to := mid - f
			to.y = 0
			if to.length() > 1.0:
				var want := atan2(-to.x, -to.z)
				cam_yaw = lerp_angle(cam_yaw, want, 1.0 - exp(-dt * 0.9))
	# 仲間コール：呼んだ仲間と敵が入るように、短い間だけ敵の方へ向き直って少し引く
	var pull := 0.0
	if calls and calls.cam_t > 0.0 and cam_manual_t <= 0.0 and is_instance_valid(calls.cam_e):
		var ce: Vector3 = calls.cam_e.global_position
		pull = 1.6
		focus = (f + Vector3(0, 1.3, 0)).lerp(Vector3(ce.x, 1.3, ce.z), 0.5)
		var cto := ce - f
		if Vector2(cto.x, cto.z).length() > 0.8:
			var cy := atan2(-cto.x, -cto.z) + 0.42 * calls.cam_side
			if calls.rush_dir != Vector3.ZERO:
				# 総攻撃：4人の並びの正面から、広めに見る
				cy = atan2(calls.rush_dir.x, calls.rush_dir.z)
				pull = 2.4 if boss_wave else 3.4
			cam_yaw = lerp_angle(cam_yaw, cy, 1.0 - exp(-dt * 4.5))
	cam_pull = lerpf(cam_pull, pull, 1.0 - exp(-dt * 6.0))
	if finished and not _alive_party().is_empty():
		cam_yaw += dt * 0.25
	cam_focus = cam_focus.lerp(focus, 1.0 - exp(-dt * 7.0))
	var back := Vector3(sin(cam_yaw), 0, cos(cam_yaw))
	# 巨体の相手は少し引く。レン1人の時は近めにして、離れたぶんだけ引く
	var far := 3.0
	if party.size() == 1 and tg:
		var td: float = f.distance_to(tg.global_position)
		far = clampf(1.1 + (td - 4.5) * 0.3, 1.1, 2.6) + clampf((3.4 - td) * 0.7, 0.0, 1.4) + 1.2 * cam_occ   # のしかかられた時は引く
	cam_far = lerpf(cam_far, far if boss_wave else 0.0, 1.0 - exp(-dt * 2.5))
	var dist := cam_dist + cam_far + (0.4 if party.size() >= 3 else 0.0) + 1.4 * cam_occ + cam_pull
	var pos := cam_focus + back * dist * cos(cam_pitch) + Vector3(0, -sin(cam_pitch) * dist + 1.6 * cam_occ, 0)
	cam.global_position = pos
	cam.look_at(cam_focus, Vector3.UP)
	cam.rotation.z += HitFeel.roll
	if post:
		var ca := cam.attributes as CameraAttributesPractical
		var fd := cam.global_position.distance_to(cam_focus)
		ca.dof_blur_far_distance = fd + (24.0 if boss_wave else 18.0)
		post_pulse = max(0.0, post_pulse - dt * 6.0)
		post.set_shader_parameter("pulse", post_pulse)
	# 大きな敵がカメラと操作キャラの間に入ったら、手前の体を網目状に透かして操作キャラを見せる
	var occ := false
	for e in _alive_enemies():
		if e.kind == "beast" or e.kind == "golem":
			var cd := cam.global_position.distance_to(ctrl.global_position)
			var ct: Vector3 = (ctrl.global_position + Vector3(0, 1.0, 0) - cam.global_position).normalized()
			# 体の長い敵は中心だけでなく、頭から尾までの5か所で「間にいるか」を見る
			var ax: Vector3 = e.body.global_basis.z.normalized() * e.radius
			var block := false
			for k in 5:
				var ed: Vector3 = e.center() + ax * (k - 2) * 0.8 - cam.global_position
				var along := ed.dot(ct)
				if along > 0.0 and along < cd and (ed - ct * along).length() < e.radius * 0.75:
					block = true
			occ = occ or block
			e.body.see_through(ctrl.global_position + Vector3(0, 0.95, 0), true, dt)   # 抜くのは手前の面だけなので常に効かせる（脚の陰にも隠れない）
			if block and cam_manual_t <= 0.0:
				# 透かすのは一瞬にして、大きな敵が操作キャラの向こう側へ来るまでカメラを回り込ませる
				var tb: Vector3 = e.global_position - ctrl.global_position
				if Vector2(tb.x, tb.z).length() > 0.5:
					cam_yaw = lerp_angle(cam_yaw, atan2(-tb.x, -tb.z), 1.0 - exp(-dt * 4.5))
	RenderingServer.global_shader_parameter_set("hero_pos", ctrl.global_position + Vector3(0, 1.0, 0))
	cam_occ = lerpf(cam_occ, 1.0 if occ else 0.0, 1.0 - exp(-dt * (4.0 if occ else 1.2)))
	# カメラの目の前にいる仲間は消して視界をふさがない（消えている間に交代で操作キャラになったら、必ず戻す）
	ctrl.body.visible = true
	for pf in party:
		if pf != ctrl:
			# カメラと操作キャラの間（画面の手前）にいる仲間も消す
			var near_cam: bool = pf.global_position.distance_to(cam.global_position - Vector3(0, 1.0, 0)) < 2.6
			var to_c: Vector3 = (cam.global_position - ctrl.global_position) * Vector3(1, 0, 1)
			var to_p: Vector3 = (pf.global_position - ctrl.global_position) * Vector3(1, 0, 1)
			var between: bool = to_p.length() < to_c.length() and to_c.length() > 0.1 and to_p.normalized().dot(to_c.normalized()) > 0.85
			pf.body.visible = not (near_cam or between)

func _physics_process(delta: float) -> void:
	if paused_for_cut:
		return
	for p in projectiles.duplicate():
		if not is_instance_valid(p):
			projectiles.erase(p)
			continue
		p.step(delta, self)
		if p.done:
			projectiles.erase(p)
			p.queue_free()
	# 仲間同士の押し合い
	for i in party.size():
		for j in range(i + 1, party.size()):
			var a: Fighter = party[i]
			var b: Fighter = party[j]
			# 足元の原点ではなく、踏み込みで前へ出た体どうしの間を見る
			var off: Vector3 = a.body.body_at() - b.body.body_at()
			off.y = 0
			# 寄ったカメラで体が重なって見えないよう、仲間同士は1.3m離す。操作中の1人は動かさず、相手がよける
			if off.length() < 1.3 and off.length() > 0.01:
				var push := off.normalized() * (1.3 - off.length())
				var wa := 0.0 if a == ctrl else (1.0 if b == ctrl else 0.5)
				a.position += push * wa * 0.6
				b.position -= push * (1.0 - wa) * 0.6
	# カメラから見て操作中の1人と一直線に並んだ仲間は、横へずれる（2人の体が溶け合って見えないように）
	if cam and ctrl and not paused_for_cut:
		var rt := cam.global_basis.x
		for f in party:
			if f == ctrl or f.dead or f.state == "dodge":
				continue
			var rel: Vector3 = f.body.body_at() - ctrl.body.body_at()
			var side := rel.dot(rt)
			if rel.length() < 3.5 and absf(side) < 1.0:
				f.position += Vector3(rt.x, 0, rt.z) * (1.0 if side >= 0.0 else -1.0) * (1.0 - absf(side)) * minf(1.0, delta * 7.0)
	# 敵同士も押し分ける（同じ場所に重なって1体に見えないように）
	var en := _alive_enemies()
	for i in en.size():
		for j in range(i + 1, en.size()):
			var a: Enemy = en[i]
			var b: Enemy = en[j]
			var off := a.global_position - b.global_position
			off.y = 0
			var md: float = (a.radius + b.radius) * 0.95 + (0.8 if a.data.get("fly", false) or b.data.get("fly", false) else 0.0)   # 羽の分だけ広く
			if off.length() < md:
				if off.length() < 0.01:
					off = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
				var push: Vector3 = off.normalized() * (md - min(off.length(), md)) * 0.5
				a.position += push
				b.position -= push
	# 仲間と敵が重ならない
	for f in party:
		for e in _alive_enemies():
			var off: Vector3 = f.global_position - e.global_position
			off.y = 0
			var md: float = f.radius + e.radius
			if off.length() < md and off.length() > 0.01:
				f.position += off.normalized() * (md - off.length())
			f.position += e.spine_push(f.global_position, f.radius)   # 狼の胴と尻尾
	for a in en:
		for b in en:
			if a != b:
				a.position += b.spine_push(a.global_position, 0.4) * 0.5

func _strike_marker() -> void:
	if strike_mark == null:
		strike_mark = Label3D.new()
		# 案内は画面下の帯に任せ、敵の上には小さな目印だけ
		strike_mark.text = "▼"
		strike_mark.font = load("res://assets/fonts/NotoSansJP-Bold.ttf")
		strike_mark.font_size = 64
		strike_mark.outline_size = 24
		strike_mark.modulate = Color(1.0, 0.85, 0.35)
		strike_mark.outline_modulate = Color(0.3, 0.1, 0.05)
		strike_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		strike_mark.no_depth_test = true
		strike_mark.pixel_size = 0.005
		add_child(strike_mark)
	strike_mark.visible = strike_ready != null and not paused_for_cut
	if strike_mark.visible:
		strike_mark.global_position = strike_ready.center() + Vector3(0, 1.4 + (strike_ready.radius * 0.8), 0)
		strike_mark.scale = Vector3.ONE * (1.0 + 0.15 * sin(elapsed * 10.0))
