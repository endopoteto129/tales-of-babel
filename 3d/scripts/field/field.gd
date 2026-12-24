# 第1層「塔の草原」のフィールド試作：レンを歩かせ、仲間が後ろをついてくる。
# 敵の群れ（シンボル）に触れると戦闘へ切り替わり、勝つと元の場所へ戻る。焚き火でスキット。
extends Node3D

const D := preload("res://data/battle_data.gd")

const LIMIT := 44.0
const START := Vector3(0, 0, 17)
const CAMP := Vector3(-12, 0, 9)
# 群れ：位置・編成（戦闘側の wave と同じ形）・見張りの半径
const GROUPS := {
	"g_wolves": {"pos": Vector3(3, 0, -3), "waves": [{"label": "ENCOUNTER", "enemies": ["wolf", "wolf", "bat", "bat"]}], "aggro": 8.0},
	"g_golem": {"pos": Vector3(24, 0, -17), "waves": [{"label": "ENCOUNTER", "enemies": ["golem", "wolf", "bat"]}], "aggro": 8.0},
	"g_boss": {"pos": Vector3(-5, 0, -35), "waves": [{"label": "BOSS", "enemies": ["beast"]}], "aggro": 11.0},
}
const SKIT := {
	"title": "塔の中の空",
	"lines": [
		["angie", "ねえ、ここって塔の中なんだよね？　なんで空があるの？"],
		["pots", "当機の観測では、天井までおよそ四百メートル。あの青は光の層です"],
		["sona", "つまり作り物の空ってこと。きれいなぶん、余計に気味が悪いわね"],
		["john", "作り物でも風は気持ちいいぞ。休めるうちに休んでおけ"],
		["angie", "レンはどう思う？"],
		["ren", "……空が本物かどうかは、どうでもいい。上に行けば分かる"],
		["angie", "もー、そういうとこ！"],
		["pots", "補足。上層へ続く光の柱は、北にいる巨獣の縄張りの先です"],
		["ren", "なら、そいつを片付けるまでだ"],
	],
}

var cam: Camera3D
var post: ShaderMaterial
var cam_yaw := 0.0
var cam_pitch := -0.3
var cam_dist := 6.2
var cam_focus := Vector3.ZERO
var party: Array = []          # Humanoid（先頭がレン）
var pots: Creature
var trail: Array = []          # レンの足跡（ついてくる仲間用）
var symbols := {}              # id -> {node, home, members:[Creature]}
var state := "walk"            # walk / skit / leaving
var ui: CanvasLayer
var prompt: Label
var skit_box: Panel
var skit_name: Label
var skit_text: Label
var skit_face: TextureRect
var skit_i := -1
var skit_wait := 0.0
var fire_light: OmniLight3D
var t := 0.0
var auto := false
var auto_goal := ""            # テスト：camp → g_wolves の順に歩く
var font_b: Font = preload("res://assets/fonts/NotoSansJP-Bold.ttf")

func _ready() -> void:
	Fx.root = self
	auto = Game.test_mode != "" and Game.test_mode != "play"
	Arena.clear_zones = [[Vector2(START.x, START.z), 6.0], [Vector2(CAMP.x, CAMP.z), 6.5]]
	for id in GROUPS:
		var gp: Vector3 = GROUPS[id].pos
		Arena.clear_zones.append([Vector2(gp.x, gp.z), 9.0 if id == "g_boss" else 6.0])
	Arena.build(self)
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.1
	cam.far = 600.0
	add_child(cam)
	cam.current = true
	if Look.is_pc():
		cam.attributes = Look.camera_attrs()
		post = Look.attach_post(cam)
	HitFeel.camera = cam
	HitFeel.base_fov = 62.0
	# 仲間
	var start := START
	if Game.has_field_pos:
		start = Game.field_pos
		cam_yaw = Game.field_yaw
	for i in D.PARTY.size():
		var h := Humanoid.new().setup(D.PARTY[i])
		add_child(h)
		h.position = start + Vector3(0, 0, 1.4 * i).rotated(Vector3.UP, cam_yaw)
		h.rotation.y = cam_yaw
		party.append(h)
	pots = Creature.new().setup("pots")
	add_child(pots)
	pots.position = start + Vector3(1.0, 0, 2.0).rotated(Vector3.UP, cam_yaw)
	for i in 30:
		trail.append(start + Vector3(0, 0, 0.25 * i).rotated(Vector3.UP, cam_yaw))
	_camp()
	_symbols()
	_ui()
	cam_focus = party[0].global_position + Vector3(0, 1.4, 0)
	Game.bgm("field1", -10)
	if Game.has_field_pos:
		Fx.flash_in(0.5)
		_toast("戦闘に勝利した")
		if Game.defeated.get("g_boss", false):
			_banner("巨獣を倒した　第1層クリア")
			(ui.get_child(0).get_node("goal") as Label).text = "目的：達成（光の柱から上層へ… は次の試作で）"
	else:
		_banner("第1層　塔の草原")
	if auto:
		var g := ""
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--fieldgo="):
				g = a.substr(10)
		auto_goal = g if g != "" else ("camp" if not Game.camped else "g_wolves")

# ---------------- 舞台
func _camp() -> void:
	var root := Node3D.new()
	root.position = CAMP
	add_child(root)
	var wood := Toon.mat(Color(0.42, 0.28, 0.18), 0.01)
	for k in 4:
		var log := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.09; cm.bottom_radius = 0.1; cm.height = 0.9
		log.mesh = cm
		log.material_override = wood
		log.rotation = Vector3(PI * 0.5 - 0.35, k * PI * 0.5, 0)
		log.position = Vector3(0, 0.18, 0)
		root.add_child(log)
	# 座る丸太
	for k in 3:
		var seat := MeshInstance3D.new()
		var sm := CylinderMesh.new(); sm.top_radius = 0.22; sm.bottom_radius = 0.24; sm.height = 1.6
		seat.mesh = sm
		seat.material_override = wood
		var a := PI * 0.15 + k * PI * 0.62
		seat.position = Vector3(cos(a) * 2.3, 0.2, sin(a) * 2.3)
		# 丸太は火を囲む円の接線方向に寝かせる（円柱の軸Yを接線へ）
		var tang := Vector3(-sin(a), 0, cos(a))
		seat.basis = Basis.looking_at(tang) * Basis(Vector3.RIGHT, PI * 0.5)
		root.add_child(seat)
	# 炎：加算の板を重ねてゆらす
	for k in 3:
		var f := MeshInstance3D.new()
		var q := QuadMesh.new(); q.size = Vector2(0.7 - k * 0.15, 1.1 - k * 0.25)
		f.mesh = q
		var m := Toon.add_mat(Color(1.0, 0.55 + k * 0.15, 0.2), 1, 0.9)
		m.set_shader_parameter("alpha", 0.9)
		f.material_override = m
		f.position = Vector3(0, 0.55 - k * 0.08, 0)
		f.set_meta("flame", k)
		root.add_child(f)
	var em := CPUParticles3D.new()
	em.amount = 24
	em.lifetime = 1.6
	em.direction = Vector3.UP
	em.spread = 15.0
	em.initial_velocity_min = 0.6
	em.initial_velocity_max = 1.2
	em.gravity = Vector3(0, 0.2, 0)
	em.scale_amount_min = 0.5
	var eq := QuadMesh.new(); eq.size = Vector2(0.05, 0.05)
	var emm := StandardMaterial3D.new()
	emm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	emm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	emm.albedo_color = Color(2.0, 0.9, 0.3)
	eq.material = emm
	em.mesh = eq
	em.position = Vector3(0, 0.5, 0)
	root.add_child(em)
	fire_light = OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.6, 0.3)
	fire_light.light_energy = 2.2
	fire_light.omni_range = 7.0
	fire_light.light_volumetric_fog_energy = 0.0  # 体積フォグに入れると粗い四角が地面に出る
	fire_light.position = Vector3(0, 0.8, 0)
	root.add_child(fire_light)

func _symbols() -> void:
	for id in GROUPS:
		if Game.defeated.get(id, false):
			continue
		var g: Dictionary = GROUPS[id]
		var node := Node3D.new()
		node.position = g.pos
		add_child(node)
		var members: Array = []
		var kinds: Array = g.waves[0].enemies
		for j in kinds.size():
			var c := Creature.new().setup(kinds[j])
			node.add_child(c)
			var a := j * TAU / kinds.size()
			c.position = Vector3(cos(a), 0, sin(a)) * (0.0 if kinds.size() == 1 else 1.6)
			if kinds[j] == "bat":
				c.position.y = 0.0
			c.rotation.y = randf() * TAU
			members.append(c)
		symbols[id] = {"node": node, "home": g.pos, "members": members, "wander": randf() * TAU, "aggro": g.aggro}

# ---------------- UI
func _lbl(text: String, size: int, col := Color.WHITE, outline := 8) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_b)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.1, 0.95))
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _plate(col: Color, a := 0.66) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.04, 0.03, 0.08, a)
	s.set_corner_radius_all(10)
	s.border_color = col
	s.border_width_top = 2; s.border_width_bottom = 2
	s.content_margin_left = 16; s.content_margin_right = 16; s.content_margin_top = 6; s.content_margin_bottom = 8
	return s

func _ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	var area := _lbl("第1層　塔の草原", 26, Color(1, 0.95, 0.85))
	area.position = Vector2(28, 22)
	root.add_child(area)
	var goal := _lbl("目的：草原の北にいる巨獣を倒す", 18, Color(0.85, 0.9, 1.0), 6)
	goal.position = Vector2(30, 58)
	goal.name = "goal"
	root.add_child(goal)
	var help := _lbl("移動 WASD　カメラ Q・E　調べる・休む Enter", 15, Color(1, 1, 1, 0.75), 5)
	help.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	help.position = Vector2(-220, -34)
	help.name = "help"
	root.add_child(help)
	prompt = _lbl("", 26, Color(1.0, 0.88, 0.45))
	prompt.anchor_left = 0.5; prompt.anchor_right = 0.5; prompt.anchor_top = 1.0; prompt.anchor_bottom = 1.0
	prompt.position = Vector2(-220, -140)
	prompt.custom_minimum_size = Vector2(440, 0)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_stylebox_override("normal", _plate(Color(1.0, 0.85, 0.4, 0.5)))
	prompt.visible = false
	root.add_child(prompt)
	# スキットの会話枠（画面下）
	skit_box = Panel.new()
	skit_box.anchor_left = 0.5; skit_box.anchor_right = 0.5; skit_box.anchor_top = 1.0; skit_box.anchor_bottom = 1.0
	skit_box.position = Vector2(-520, -190)
	skit_box.size = Vector2(1040, 150)
	skit_box.add_theme_stylebox_override("panel", _plate(Color(1, 1, 1, 0.4), 0.72))
	skit_box.visible = false
	root.add_child(skit_box)
	skit_face = TextureRect.new()
	skit_face.position = Vector2(18, 14)
	skit_face.size = Vector2(120, 120)
	skit_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	skit_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	skit_box.add_child(skit_face)
	skit_name = _lbl("", 24, Color.WHITE, 6)
	skit_name.position = Vector2(160, 14)
	skit_box.add_child(skit_name)
	skit_text = _lbl("", 28, Color.WHITE, 6)
	skit_text.position = Vector2(160, 54)
	skit_text.size = Vector2(850, 80)
	skit_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skit_box.add_child(skit_text)

func _banner(text: String) -> void:
	var l := _lbl(text, 44, Color(1, 0.95, 0.82), 10)
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.position = Vector2(-300, 150)
	l.custom_minimum_size = Vector2(600, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	ui.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.5)
	tw.tween_interval(2.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)

func _toast(text: String) -> void:
	var l := _lbl(text, 26, Color(0.9, 1.0, 0.9), 8)
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.position = Vector2(-200, 110)
	l.custom_minimum_size = Vector2(400, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)

# ---------------- 毎フレーム
func _process(delta: float) -> void:
	t += delta
	_fire(delta)
	_symbols_step(delta)
	match state:
		"walk":
			_walk(delta)
			_followers(delta)
			_check_camp()
			_check_encounter()
			_camera(delta)
		"skit":
			_skit_step(delta)

func _fire(_delta: float) -> void:
	if fire_light:
		fire_light.light_energy = 2.0 + sin(t * 13.0) * 0.25 + sin(t * 7.3) * 0.3
	for c in get_children():
		pass

func _input_vec() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")

func _walk(delta: float) -> void:
	var ren: Humanoid = party[0]
	var mv := Vector3.ZERO
	if auto and auto_goal != "":
		var goal: Vector3 = CAMP if auto_goal == "camp" else (symbols[auto_goal].node.global_position if symbols.has(auto_goal) else ren.global_position)
		var to := goal - ren.global_position
		to.y = 0
		if to.length() > 0.3:
			mv = to.normalized()
	else:
		var v := _input_vec()
		var fwd := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
		var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
		mv = right * v.x - fwd * v.y
		if mv.length() > 1.0: mv = mv.normalized()
	if Input.is_action_pressed("cam_left"): cam_yaw += delta * 2.0
	if Input.is_action_pressed("cam_right"): cam_yaw -= delta * 2.0
	var speed := 6.5
	ren.position += mv * speed * delta
	_push_out(ren)
	ren.run = move_toward(ren.run, mv.length() * 0.6 if mv.length() > 0.05 else 0.0, delta * 4.0)
	if mv.length() > 0.05:
		ren.rotation.y = lerp_angle(ren.rotation.y, atan2(-mv.x, -mv.z), 1.0 - exp(-delta * 12.0))
		# カメラは歩く向きへゆっくり回り込む
		if not (Input.is_action_pressed("cam_left") or Input.is_action_pressed("cam_right")):
			cam_yaw = lerp_angle(cam_yaw, atan2(-mv.x, -mv.z), 1.0 - exp(-delta * 0.8 * mv.length()))
		if trail.is_empty() or trail[0].distance_to(ren.position) > 0.25:
			trail.push_front(ren.position)
			if trail.size() > 60:
				trail.pop_back()

func _push_out(n: Node3D) -> void:
	var p := Vector2(n.position.x, n.position.z)
	for o in Arena.obstacles:
		var d: Vector2 = p - o[0]
		var r: float = o[1] + 0.35
		if d.length() < r and d.length() > 0.001:
			p = o[0] + d.normalized() * r
	var cd := p - Vector2(CAMP.x, CAMP.z)
	if cd.length() < 0.9:
		p = Vector2(CAMP.x, CAMP.z) + cd.normalized() * 0.9
	if p.length() > LIMIT:
		p = p.normalized() * LIMIT
	n.position.x = p.x; n.position.z = p.y

func _followers(delta: float) -> void:
	var list: Array = party.slice(1)
	list.append(pots)
	for i in list.size():
		var f: Node3D = list[i]
		var idx: int = min((i + 1) * 6, trail.size() - 1)
		var goal: Vector3 = trail[idx]
		if f == pots:
			goal += Vector3(0.6, 0, 0)
		var to := goal - f.position
		to.y = 0
		var d := to.length()
		var sp: float = clamp(d * 3.0, 0.0, 7.5)
		if d > 0.15:
			f.position += to.normalized() * min(sp * delta, d)
			f.rotation.y = lerp_angle(f.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-delta * 10.0))
		_push_out(f)
		if f is Humanoid:
			(f as Humanoid).run = move_toward((f as Humanoid).run, clamp(sp / 11.0, 0.0, 0.65) if d > 0.3 else 0.0, delta * 4.0)
		elif f is Creature:
			(f as Creature).moving = clamp(sp / 6.0, 0.0, 1.0) if d > 0.3 else 0.0

func _symbols_step(delta: float) -> void:
	var ren: Node3D = party[0]
	for id in symbols:
		var s: Dictionary = symbols[id]
		var node: Node3D = s.node
		var to_ren := ren.global_position - node.global_position
		to_ren.y = 0
		var mv := Vector3.ZERO
		if state == "walk" and to_ren.length() < s.aggro and id != "g_boss":
			mv = to_ren.normalized() * 2.6   # 気づいて寄ってくる
		else:
			s.wander += delta * 0.3
			var goal: Vector3 = s.home + Vector3(cos(s.wander), 0, sin(s.wander * 0.7)) * (0.0 if id == "g_boss" else 2.5)
			var to := goal - node.global_position
			to.y = 0
			if to.length() > 0.2:
				mv = to.normalized() * 1.2
		node.position += mv * delta
		for c in s.members:
			var cr: Creature = c
			cr.moving = clamp(mv.length() / 2.0, 0.0, 1.0)
			if mv.length() > 0.05:
				cr.rotation.y = lerp_angle(cr.rotation.y, atan2(mv.x, mv.z), 1.0 - exp(-delta * 6.0))
			elif id == "g_boss":
				cr.rotation.y = lerp_angle(cr.rotation.y, atan2(to_ren.x, to_ren.z), 1.0 - exp(-delta * 1.5))

func _camera(delta: float) -> void:
	var ren: Node3D = party[0]
	cam_focus = cam_focus.lerp(ren.global_position + Vector3(0, 1.4, 0), 1.0 - exp(-delta * 6.0))
	var back := Vector3(sin(cam_yaw), 0, cos(cam_yaw))
	cam.global_position = cam_focus + back * cam_dist * cos(cam_pitch) + Vector3(0, -sin(cam_pitch) * cam_dist, 0)
	cam.look_at(cam_focus, Vector3.UP)
	if post:
		(cam.attributes as CameraAttributesPractical).dof_blur_far_distance = cam_dist + 26.0

# ---------------- 戦闘への切り替え
func _check_encounter() -> void:
	var ren: Node3D = party[0]
	for id in symbols:
		var s: Dictionary = symbols[id]
		var r := 3.2 if id == "g_boss" else 2.0
		if ren.global_position.distance_to(s.node.global_position) < r:
			_encounter(id)
			return

func _encounter(id: String) -> void:
	state = "leaving"
	var ren: Node3D = party[0]
	Game.encounter = {"id": id, "waves": GROUPS[id].waves}
	Game.field_pos = ren.global_position
	Game.field_yaw = cam_yaw
	Game.has_field_pos = true
	Game.sfx("warn", -6, 0.8)
	HitFeel.add_trauma(0.5)
	# 画面が白く弾けて戦闘へ（アライズ風の割れる演出の代わりに、寄りと閃光）
	var cl := CanvasLayer.new()
	cl.layer = 50
	var r := ColorRect.new()
	r.color = Color(1, 0.98, 0.92, 0.0)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(r)
	add_child(cl)
	var tw := create_tween()
	tw.tween_property(cam, "fov", 38.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(r, "color:a", 1.0, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/battle.tscn"))
	print("ENCOUNTER ", id, " t=%.1f" % t)

# ---------------- 焚き火とスキット
func _check_camp() -> void:
	var near: bool = (party[0] as Node3D).global_position.distance_to(CAMP) < 3.6
	prompt.visible = near
	if near:
		prompt.text = "Enter：焚き火で休む"
		var go := Input.is_action_just_pressed("confirm")
		if auto and auto_goal == "camp" and (party[0] as Node3D).global_position.distance_to(CAMP) < 2.4:
			go = true
		if go:
			_start_skit()

func _start_skit() -> void:
	state = "skit"
	prompt.visible = false
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.35)
	tw.tween_callback(_seat_party)
	tw.tween_property(fade, "color:a", 0.0, 0.45)
	tw.tween_callback(fade.queue_free)
	tw.tween_callback(func(): skit_i = -1; _skit_next())

func _seat_party() -> void:
	ui.get_child(0).get_node("help").visible = false
	# 丸太に2人ずつ、焚き火を囲んで座る。ポッツは火のそばに浮く
	var seats := [PI * 0.15 - 0.22, PI * 0.15 + 0.22, PI * 0.15 + PI * 0.62, PI * 0.15 + PI * 1.24]
	for i in party.size():
		var h: Humanoid = party[i]
		var a: float = seats[i]
		h.position = CAMP + Vector3(cos(a) * 2.3, 0.0, sin(a) * 2.3)
		var to := CAMP - h.position
		h.rotation.y = atan2(-to.x, -to.z)
		h.run = 0.0
		h.play("sit")
	pots.position = CAMP + Vector3(cos(PI * 1.85) * 1.7, 0, sin(PI * 1.85) * 1.7)
	pots.moving = 0.0
	# 固定のカメラ：焚き火を手前に、仲間の輪を見下ろす
	var a2 := PI * 0.15 + PI * 1.55
	cam.global_position = CAMP + Vector3(cos(a2) * 5.2, 2.1, sin(a2) * 5.2)
	cam.look_at(CAMP + Vector3(0, 0.7, 0), Vector3.UP)
	if post:
		(cam.attributes as CameraAttributesPractical).dof_blur_far_distance = 12.0
	Game.bgm("camp", -12)

func _skit_next() -> void:
	skit_i += 1
	var lines: Array = SKIT.lines
	for h in party:
		if (h as Humanoid).anim == "sit_talk":
			(h as Humanoid).play("sit")
	if skit_i >= lines.size():
		_end_skit()
		return
	var cid: String = lines[skit_i][0]
	var c: Dictionary = D.CHARS.get(cid, {"name": "ポッツ" if cid == "pots" else cid, "color": Color(0.45, 0.75, 0.9)})
	skit_box.visible = true
	skit_name.text = c.name
	skit_name.add_theme_color_override("font_color", c.color.lerp(Color.WHITE, 0.3))
	skit_text.text = lines[skit_i][1]
	skit_face.texture = Game.portrait(cid, "normal")
	(skit_box.get_theme_stylebox("panel") as StyleBoxFlat).border_color = c.color
	var idx := D.PARTY.find(cid)
	if idx >= 0:
		(party[idx] as Humanoid).play("sit_talk")
	skit_wait = 0.0
	Game.sfx("chat", -14)

func _skit_step(delta: float) -> void:
	if skit_i < 0:
		return
	skit_wait += delta
	if Input.is_action_just_pressed("confirm") or (auto and skit_wait > 1.7):
		_skit_next()

func _end_skit() -> void:
	skit_box.visible = false
	skit_i = -1
	Game.camped = true
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.35)
	tw.tween_callback(func():
		for h in party:
			(h as Humanoid).play("idle")
		var ren: Humanoid = party[0]
		ren.position = CAMP + Vector3(0, 0, 3.0)
		ren.rotation.y = 0.0
		trail.clear()
		for i in 30:
			trail.append(ren.position + Vector3(0, 0, 0.25 * i))
		for i in range(1, party.size()):
			party[i].position = ren.position + Vector3(0, 0, 1.4 * i)
		pots.position = ren.position + Vector3(1.0, 0, 2.0)
		cam_yaw = 0.0
		cam_focus = ren.position + Vector3(0, 1.4, 0)
		Game.bgm("field1", -10)
		ui.get_child(0).get_node("help").visible = true
		state = "walk"
		if auto:
			auto_goal = "g_wolves")
	tw.tween_property(fade, "color:a", 0.0, 0.45)
	tw.tween_callback(fade.queue_free)
	tw.tween_callback(func(): _toast("体力が回復した"))
