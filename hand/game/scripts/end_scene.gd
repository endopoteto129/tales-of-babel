# イベントシーン「1章の結び」(約50秒)
# 砦の影が崩れる → 空の裂け目の奥に、名前のない王の影 → 三人は手をつなぎ、夕日へ歩き出す → 章の題
class_name EndScene
extends RiftScene

const SHADOW_AT := Vector3(0, 0, -3.4)
const REN_AT2 := Vector3(0, 0, 1.6)
const WEST := Vector3(-0.55, 0, -0.83)      # 夕日の方角
var battle: Node
var raiga: Body
var lilica: Body
var foe: Foe
var _sun: DirectionalLight3D
var king: Node3D
var king_m: ShaderMaterial
var halo_m: StandardMaterial3D
var _box: Control
var _nm: Label
var _tx: Label
var _grip := {}        # [人, 側] -> {bone, want, at}
var _follow: Array = []   # 歩く人
var _fill: OmniLight3D
var _wrist: MeshInstance3D

func begin(b: Node) -> void:
	battle = b; cam = b.cam; process_priority = 20   # battle.gd(10) がカメラを置いた後に、この場面のカメラで上書きする
	b.ev_cam = [Vector3(0, 2, 9), Vector3.ZERO]
	r_at = Vector3(0.0, 18.0, -40.0); r_n = Vector3(0, -0.28, 0.96).normalized(); root_at = r_at + Vector3(-5.0, -1.0, -14.0)
	_stage()
	b.sky_mood(0.0)
	_sun = b.find_children("*", "DirectionalLight3D", false, false)[0]
	hand.scale = Vector3.ONE * 5.2
	_red.position = Vector3(0, 12, -18)
	ren = Body.new().setup_model("ren"); raiga = Body.new().setup_model("raiga"); lilica = Body.new().setup_model("lilica")
	var i := 0
	for p in [ren, raiga, lilica]:
		add_child(p); p.position = REN_AT2 + [Vector3.ZERO, Vector3(-1.05, 0, 0.25), Vector3(1.0, 0, 0.35)][i]; i += 1
		_look(p, SHADOW_AT)
	foe = Foe.new(); add_child(foe); foe.setup(battle, "shadow"); foe.set_process(false); foe.set_physics_process(false)
	foe.position = SHADOW_AT; foe.rotation.y = PI; foe.label.visible = false
	foe._dome.visible = false; foe._aura.visible = false
	_king()
	_fill = OmniLight3D.new(); _fill.light_color = Color(1, 0.90, 0.80); _fill.light_energy = 0.16; _fill.omni_range = 6.0; add_child(_fill)   # 逆光で顔が沈まないように
	# 字幕
	var cl := CanvasLayer.new(); cl.layer = 5; add_child(cl)
	_box = Control.new(); _box.set_anchors_preset(Control.PRESET_FULL_RECT); _box.mouse_filter = Control.MOUSE_FILTER_IGNORE; _box.visible = false; cl.add_child(_box)
	var band := TextureRect.new(); band.texture = UiKit.fade_band(Color(0.03, 0.04, 0.12, 0.85)); band.position = Vector2(0, 560); band.size = Vector2(1280, 160); band.stretch_mode = TextureRect.STRETCH_SCALE; _box.add_child(band)
	_nm = Label.new(); _nm.position = Vector2(220, 582); _nm.add_theme_font_size_override("font_size", 24); _nm.add_theme_color_override("font_color", Color(0.95, 0.78, 0.38)); _box.add_child(_nm)
	_tx = Label.new(); _tx.position = Vector2(220, 620); _tx.size = Vector2(840, 80); _tx.add_theme_font_size_override("font_size", 28); _box.add_child(_tx)

# 王の影：裂け目の奥に立つ、冠と外套の黒い形。下は闇に溶ける
func _king() -> void:
	king = Node3D.new(); add_child(king); king.look_at_from_position(r_at + r_n * 0.5 + Vector3(0, -2.6, 0), r_at + Vector3(0, -2.6, 0) - r_n, Vector3.UP)
	king.scale = Vector3.ONE * 4.3; king.visible = false
	var half := [Vector2(0, 1.66), Vector2(0.045, 1.40), Vector2(0.12, 1.53), Vector2(0.135, 1.36), Vector2(0.23, 1.43), Vector2(0.185, 1.22), Vector2(0.175, 1.06), Vector2(0.14, 0.94), Vector2(0.17, 0.93), Vector2(0.31, 1.06), Vector2(0.30, 0.80),
		Vector2(0.50, 0.74), Vector2(0.66, 0.78), Vector2(0.98, 0.98), Vector2(0.88, 0.70), Vector2(1.12, 0.66), Vector2(0.92, 0.46), Vector2(0.98, 0.10), Vector2(1.18, -0.6)]
	var poly := PackedVector2Array(half)
	for i in range(half.size() - 1, 0, -1): poly.append(Vector2(-half[i].x, half[i].y))
	var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled; uniform vec3 col : source_color; uniform float a = 0.0; uniform vec2 lo; varying vec2 q;\nvoid vertex() { q = VERTEX.xy; VERTEX.x += sin(TIME * 1.3 + q.y * 3.0) * 0.02 * smoothstep(0.7, -0.4, q.y) * sign(q.x); }\nvoid fragment() { ALBEDO = col; ALPHA = a * smoothstep(lo.x, lo.y, q.y); }"
	for layer in 2:   # 0=紫の縁、1=黒い体
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts := poly if layer == 1 else Geometry2D.offset_polygon(poly, 0.022)[0]
		for k in Geometry2D.triangulate_polygon(pts): st.add_vertex(Vector3(pts[k].x, pts[k].y, 0.02 * layer))
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); var m := ShaderMaterial.new(); m.shader = sh; m.render_priority = layer + 2
		m.set_shader_parameter("col", Color(0.62, 0.22, 0.86) if layer == 0 else Color(0.030, 0.018, 0.055)); mi.material_override = m
		m.set_shader_parameter("lo", Vector2(0.15, 0.65) if layer == 0 else Vector2(-0.55, 0.15)); mi.set_meta("m", m); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; king.add_child(mi)
	for x in [-1.0, 1.0]:   # 目
		var e := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(0.115, 0.038, 0.004); e.mesh = pm
		var em := StandardMaterial3D.new(); em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; em.disable_fog = true; em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; em.render_priority = 5; em.albedo_color = Color(1.0, 0.30, 0.42, 0.0)
		e.material_override = em; e.set_meta("eye", em); e.position = Vector3(0.072 * x, 1.12, 0.05); e.rotation.z = 0.22 * x; king.add_child(e)
	var h := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(3.6, 2.4); h.mesh = q; halo_m = StandardMaterial3D.new()   # 後ろの紫の光
	halo_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; halo_m.disable_fog = true; halo_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; halo_m.albedo_texture = VoidHand._soft(); halo_m.albedo_color = Color(0.52, 0.16, 0.72, 0.0); halo_m.render_priority = 1
	h.material_override = halo_m; h.position = Vector3(0, 1.12, -0.05); king.add_child(h)

func _king_a(a: float) -> void:
	king.visible = a > 0.001
	for c in king.get_children():
		if c.has_meta("m"): (c.get_meta("m") as ShaderMaterial).set_shader_parameter("a", a)
	halo_m.albedo_color.a = a * 0.85

func _eyes(a: float) -> void:
	for c in king.get_children():
		if c.has_meta("eye"): (c.get_meta("eye") as StandardMaterial3D).albedo_color.a = a

func cut(p: Vector3, a: Vector3, fov: float, v := Vector3.ZERO, av := Vector3.ZERO, track = null, _well := false) -> void:
	_cp = p; _ca = a; _cam_v = v; _at_v = av; _track = track
	cam.fov = fov; HitFeel.base_fov = fov

func say(who: String, text: String, loud := 1.0) -> void:
	_nm.text = who; _tx.text = text; _tx.visible_ratio = 0.0; _box.visible = true
	create_tween().tween_property(_tx, "visible_ratio", 1.0, 0.03 * text.length())
	var cast := [["レン", ren], ["ライガ", raiga], ["リリカ", lilica]]
	for e in cast: (e[1] as Body).hum.speaking = loud if e[0] == who else 0.0
	get_tree().create_timer(0.055 * text.length() + 0.25, false).timeout.connect(func() -> void:
		for e in cast:
			if is_instance_valid(e[1]) and _tx.text == text: e[1].hum.speaking = 0.0)

func hush() -> void: _box.visible = false

# 手を実際の位置を見ながら寄せる(LinkScene と同じ考え。左右どちらの手も使える)
func grab(b: Body, side: String, want: Vector3) -> void:
	var k := [b, side]
	if not _grip.has(k): _grip[k] = {"at": want}
	_grip[k].want = want

func _process(delta: float) -> void:
	for k in _grip:
		var g: Dictionary = _grip[k]; var b: Body = k[0]
		var now: Vector3 = (b.hand_r if k[1] == "Right" else b.hand_l).global_position
		g.at = g.want + ((g.at + (g.want - now) * minf(1.0, delta * 5.0)) - g.want).limit_length(0.35)
		b.hum._look.hands[k[1]] = {"at": g.at, "reach": 0.99, "el": Vector3(0.5, -1.0, 0.1), "palm": 0.0}
	if _wrist:   # リリカの袖口と手のすき間を埋める手首
		var hd := lilica.hand_r.global_position; var fa := (lilica.sk.global_transform * lilica.sk.get_bone_global_pose(lilica.sk.find_bone("RightLowerArm"))).origin
		var ax := (fa - hd).normalized(); _wrist.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, ax)), hd + ax * 0.055)
	for b in _follow: b.position += WEST.normalized() * 1.35 * delta
	_fill.position = cam.position + Vector3(0, 0.3, 0)
	super(delta)

func sweep(par: String, a: float, b: float, dur: float) -> void:
	create_tween().tween_method(func(v: float) -> void: rm.set_shader_parameter(par, v), a, b, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# 裂け目が開いている間、空と光を赤黒く沈める
func gloom(k0: float, k1: float, dur: float) -> void:
	var env: Environment = (battle.find_children("*", "WorldEnvironment", false, false)[0] as WorldEnvironment).environment
	var sm := env.sky.sky_material as ShaderMaterial
	create_tween().tween_method(func(k: float) -> void:
		sm.set_shader_parameter("cloud_lit", Color(0.98, 0.88, 0.70).lerp(Color(0.46, 0.20, 0.38), k))
		sm.set_shader_parameter("cloud_dark", Color(0.30, 0.22, 0.42).lerp(Color(0.17, 0.10, 0.28), k))
		sm.set_shader_parameter("hor_col", Color(0.95, 0.62, 0.36).lerp(Color(0.58, 0.20, 0.30), k))
		sm.set_shader_parameter("mid_col", Color(0.22, 0.17, 0.36).lerp(Color(0.17, 0.07, 0.25), k))
		_sun.light_energy = lerpf(0.95, 0.42, k), k0, k1, dur)

func trio(e: String, at) -> void:
	for b in [ren, raiga, lilica]: b.hum.act(e, at)

# ---------- 本編
func run() -> void:
	Bgm.play("", 0.0, 0.8); Se.loop("rift_drone", -14.0)
	Fx.wipe_open(battle)
	# 1 ひざをつく影と、向き合う三人
	foe.body.play("ual1/Crouch_Idle"); foe.body.ap.speed_scale = 0.4
	trio("angry", foe.body.attach("Head"))
	raiga.play("ual1/Sword_Idle"); ren.play("idle"); lilica.play("idle")
	var smoke := motes(SHADOW_AT + Vector3(0, 1.2, 0), Color(0.16, 0.06, 0.26), 60, 0.8, 1.6, 1.8, 0.05)
	cut(Vector3(4.6, 0.9, -5.6), Vector3(0.1, 1.45, -1.9), 44.0, Vector3(-0.22, 0.02, 0.05))
	if not await wait(0.7): return
	say("砦の影", "……その手……。なぜ、まだ……")
	if not await wait(2.4): return
	# 2 影が、自分の影へ沈んで消える
	hush(); Se.play("hand_roar", -5.0, 0.7); shake(0.4)
	cut(Vector3(-1.5, 0.75, 1.0), SHADOW_AT + Vector3(0, 1.7, 0), 44.0, Vector3(0.12, 0, -0.10), Vector3(0, -0.45, 0))
	Fx.circle(SHADOW_AT, Color(0.45, 0.16, 0.70), 4.0, 2.0)
	create_tween().tween_property(foe.body, "position:y", -4.4, 1.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var up := motes(SHADOW_AT + Vector3(0, 0.3, 0), Color(0.10, 0.04, 0.18), 130, 1.0, 3.2, 1.7, 0.07)
	if not await wait(1.75): return
	foe.visible = false; smoke.emitting = false; up.emitting = false
	# 3 終わった、と思う三人
	ren.hum.act("normal", raiga.hum); raiga.hum.act("smirk", ren.hum); lilica.hum.act("smile", ren.hum); raiga.play("idle")
	cut(Vector3(1.0, 1.35, -1.9), Vector3(0, 1.22, 1.8), 42.0, Vector3(-0.12, 0, 0.05))
	say("ライガ", "消えた……。勝った、のか？")
	if not await wait(1.5): return
	# 4 空が割れる
	hush(); Se.play("rift_crack", -1.0); shake(0.6); sweep("crack", 0.0, 0.7, 0.6)
	create_tween().tween_property(_red, "light_energy", 0.40, 0.5)
	trio("surprise", r_at)
	if not await wait(0.55): return
	for b in [ren, raiga, lilica]: _look(b, Vector3(0, 0, -40))
	cut(Vector3(0.9, 0.75, 6.2), Vector3(0, 7.8, -30), 56.0, Vector3(0, 0, -0.35))
	sweep("crack", 0.7, 1.0, 0.4); sweep("open", 0.0, 1.0, 1.0); gloom(0.0, 1.0, 1.0); shards(70); Se.play("shatter", 0.0, 0.6); Se.play("hand_boom", -2.0); shake(1.2)
	if not await wait(1.0): return
	create_tween().tween_method(_king_a, 0.0, 1.0, 1.2)
	Se.play("void_pull", -4.0, 0.7)
	if not await wait(1.5): return
	# 5 王の影：目が光り、黒い手のひらがこちらを向く
	var kh := r_at + Vector3(0, 2.0, 0)
	cut(Vector3(1.5, 9.0, -14.0), kh + Vector3(-0.6, -2.0, 0), 34.0, Vector3(-0.15, 0.1, -0.6))
	create_tween().tween_method(_eyes, 0.0, 1.0, 0.25).set_delay(0.3); Se.play("charge", -4.0, 0.5)
	hand.visible = true; hand.pose([0.25, 0.22, 0.26, 0.32, 0.3], 0.4, 0.01); hand.light_core(0.0, 0.01)
	_w = {"p": r_at + Vector3(-5.4, -5.0, 0.2), "f": Vector3(0.1, 0.7, 0.6), "n": Vector3(0.1, -0.5, 1)}
	to_hand(r_at + Vector3(-5.2, -3.2, 5.0), Vector3(0.10, 1.0, 0.10), Vector3(0.25, -0.12, 1.0), 1.6)
	if not await wait(0.8): return
	say("？？？", "……まだ、残っていたか。手をつなぐ者が")
	hand.light_core(0.8, 1.0)
	if not await wait(2.7): return
	# 6 レン
	hush()
	var h := ren.hum.head_at()
	ren.hum.act("surprise", r_at)
	cut(h + Vector3(0.45, -0.12, -1.05), h + Vector3(0, 0, 0), 34.0, Vector3(0, 0, 0.10))
	if not await wait(0.3): return
	say("レン", "あの手……。君は、誰……？")
	if not await wait(2.0): return
	# 7 手を握りしめ、裂け目が閉じる
	cut(Vector3(-1.8, 7.0, -12.0), kh + Vector3(-1.0, -2.2, 0), 38.0, Vector3(0.05, 0, 0.8))
	say("？？？", "来るな。すべて、拒んでやる")
	if not await wait(1.5): return
	hand.pose([0.95, 0.95, 0.95, 0.95, 0.85], 0.0, 0.35, Tween.TRANS_BACK); hand.light_core(0.0, 0.3); Se.play("hand_boom", 0.0, 1.1); shake(1.0)
	if not await wait(0.8): return
	hush()
	to_hand(r_at + Vector3(-4.0, -1.5, -14.0), Vector3(0.1, 1.0, 0.1), Vector3(0.25, -0.1, 1), 0.6, Tween.TRANS_CUBIC, Tween.EASE_IN)
	create_tween().tween_method(_king_a, 1.0, 0.0, 0.5); create_tween().tween_method(_eyes, 1.0, 0.0, 0.7)
	cut(Vector3(-1.0, 0.8, 6.4), Vector3(0, 7.8, -30), 56.0, Vector3(0, 0, 0.2))
	if not await wait(0.45): return
	hand.visible = false
	sweep("open", 1.0, 0.0, 0.45); Se.play("shatter", -3.0, 0.8); Se.play("hand_boom", -2.0, 0.8); shake(0.9)
	create_tween().tween_property(_red, "light_energy", 0.0, 1.0)
	if not await wait(0.4): return
	sweep("crack", 1.0, 0.0, 1.2); gloom(1.0, 0.0, 1.8); Se.loop("", 0.0)
	if not await wait(1.3): return
	# 8 静けさ。三人の会話
	Bgm.play("ev_hope", -7.0, 2.0)
	_look(raiga, ren.position); _look(lilica, ren.position); _look(ren, Vector3(0, 0, -40))
	raiga.hum.act("normal", ren.hum); lilica.hum.act("normal", ren.hum); ren.hum.act("normal", r_at)
	cut(Vector3(0.7, 1.3, -1.7), Vector3(-0.35, 1.22, 1.7), 40.0, Vector3(-0.08, 0, 0))
	say("ライガ", "なんだ、今の……。レン、知り合いか？")
	if not await wait(2.1): return
	var hp := ren.position + Vector3(0.16, 1.24, -0.38)
	ren.hum._look.hands["Right"] = {"at": hp, "reach": 0.8, "el": Vector3(0.7, -1.0, 0.1), "palm": 0.8}
	ren.hum.act("hurt", hp + Vector3(0, 0.05, 0), 0.05, 0.10)
	h = ren.hum.head_at()
	cut(h + Vector3(0.80, 0.0, -1.15), h + Vector3(0.04, -0.13, -0.08), 34.0, Vector3(-0.05, 0, 0.04))
	say("レン", "ううん。でも……さみしそうな手、だった")
	if not await wait(2.8): return
	ren.hum.gest("")
	h = lilica.hum.head_at()
	lilica.hum.act("smirk", ren.hum, 0.08); lilica.hum.gest("back"); ren.hum.act("normal", lilica.hum)
	cut(h + Vector3(-0.85, 0.0, -1.0), h + Vector3(0.0, -0.08, 0), 36.0, Vector3(0.04, 0, 0))
	say("リリカ", "……追いかける気でしょ。顔に書いてある")
	if not await wait(2.4): return
	h = raiga.hum.head_at()
	raiga.hum.act("smile", ren.hum); ren.hum.act("smile", raiga.hum); lilica.hum.gest("")
	cut(h + Vector3(0.95, -0.06, -0.95), h + Vector3(0.0, -0.08, 0), 36.0, Vector3(-0.04, 0, 0))
	say("ライガ", "ま、付き合ってやるよ。まず飯だけどな！")
	if not await wait(2.4): return
	# 9 レンが手を差し出し、二人がその上に手を重ねる
	hush()
	var c := REN_AT2 + Vector3(0, 1.06, -0.40)
	var dirs := {ren: Vector3(0, 0, 1), raiga: Vector3(-0.90, 0, -0.44), lilica: Vector3(0.90, 0, -0.44)}
	ren.position = REN_AT2 + Vector3(0, 0, -0.09)
	for b in [raiga, lilica]: b.position = Vector3(c.x, 0, c.z) + dirs[b] * (0.43 if b == raiga else 0.30)
	for b in [ren, raiga, lilica]: _look(b, Vector3(c.x, 0, c.z))
	_wrist = MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.026; cy.bottom_radius = 0.021; cy.height = 0.15; _wrist.mesh = cy; add_child(_wrist)
	_wrist.material_override = battle._toon_mat(Color(1.0, 0.84, 0.74)); (_wrist.material_override.next_pass as StandardMaterial3D).grow_amount = 0.002
	grab(ren, "Right", c + dirs[ren] * 0.065)
	ren.hum.act("smile", lilica.hum, 0.0, 0.0, 0.06); raiga.hum.act("surprise", c); lilica.hum.act("surprise", c)
	cut(c + Vector3(-0.34, 0.34, -2.2), c + Vector3(-0.03, 0.22, 0.3), 42.0, Vector3(0, 0, 0.10))
	if not await wait(0.4): return
	say("レン", "うん。……二人とも、一緒に来てくれる？")
	if not await wait(2.2): return
	hush()
	grab(raiga, "Right", c + dirs[raiga] * 0.06 + Vector3(0, 0.030, 0))
	raiga.hum.act("smile", ren.hum, 0.0, 0.0, 0.05)
	if not await wait(0.35): return
	Se.play("hit_punch", -9.0, 1.3)
	grab(lilica, "Right", c + dirs[lilica] * 0.06 + Vector3(0, 0.060, 0))
	lilica.hum.act("smile", ren.hum, 0.0, 0.0, 0.05)
	if not await wait(0.40): return
	cut(c + Vector3(-0.10, 0.40, -0.62), c + Vector3(0.02, 0.05, 0.02), 36.0, Vector3(-0.05, 0, 0))
	if not await wait(0.15): return
	Se.play("just", -4.0, 0.8); Se.play("link", -4.0)
	motes(c, Color(1.0, 0.86, 0.45), 34, 0.10, 0.7, 1.4, 0.007)
	glow_ring(c + Vector3(0, 0.02, 0), Color(1.0, 0.82, 0.38, 0.7), 0.04, 0.24, 0.8)
	_gold.position = c + Vector3(0, 0.25, -0.1); _gold.omni_range = 2.4; create_tween().tween_property(_gold, "light_energy", 0.07, 0.4)
	if not await wait(1.1): return
	ren.hum.act("smile", raiga.hum, 0.0, 0.0, 0.06)
	cut(c + Vector3(-0.2, 0.22, -2.2), c + Vector3(0, 0.18, 0.2), 42.0, Vector3(0.05, 0, -0.12))
	if not await wait(1.6): return
	# 10 台地のはしへ。夕日へ向かう三人を、金の糸がつなぐ
	var veil := _veil(); create_tween().tween_property(veil, "color:a", 1.0, 0.35)
	if not await wait(0.4): return
	_wrist.queue_free(); _wrist = null; _grip.clear(); _gold.light_energy = 0.0
	for b in [ren, raiga, lilica]: b.hum._look.hands.clear()
	var fort := battle.get_node_or_null("Fort"); if fort: fort.visible = false
	fort = battle.get_node_or_null("FortLife"); if fort: fort.visible = false
	_dusk()
	var w := WEST.normalized(); var side := w.cross(Vector3.UP); var st := w * 20.5 + side * 2.6
	for e in [[ren, 0.0, 0.0], [raiga, -1.05, 0.30], [lilica, 1.0, 0.12]]:
		var b: Body = e[0]; b.hum.act_off(); b.position = st + side * e[1] - w * e[2]; _look(b, b.position + w * 10.0); b.play("walk", [1.0, 0.96, 1.05][_follow.size()]); _follow.append(b)
	ren.hum.act("smile", raiga.hum); raiga.hum.act("smile", ren.hum); lilica.hum.act("smile", ren.hum)
	_cord(raiga, ren); _cord(ren, lilica)
	cut(st - w * 3.3 + side * 0.35 + Vector3(0, 0.75, 0), st + w * 6.0 + Vector3(0, 1.75, 0), 46.0, w * 0.70 + Vector3(0, 0.20, 0), w * 1.2 + Vector3(0, 0.20, 0))
	create_tween().tween_property(veil, "color:a", 0.0, 0.6)
	if not await wait(2.6): return
	_title_card()
	if not await wait(5.6): return
	create_tween().tween_property(veil, "color:a", 1.0, 0.7)
	if not await wait(0.75): return
	_end()

func _veil() -> ColorRect:
	var cl := CanvasLayer.new(); cl.layer = 7; add_child(cl)
	var r := ColorRect.new(); r.color = Color(0.05, 0.04, 0.12, 0.0); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(r); return r

func _dusk() -> void:   # 同じ空を、金色の夕焼けに
	var env: Environment = (battle.find_children("*", "WorldEnvironment", false, false)[0] as WorldEnvironment).environment
	var sm := env.sky.sky_material as ShaderMaterial
	sm.set_shader_parameter("hor_col", Color(1.0, 0.66, 0.30)); sm.set_shader_parameter("mid_col", Color(0.62, 0.30, 0.36)); sm.set_shader_parameter("cloud_lit", Color(1.0, 0.86, 0.60)); sm.set_shader_parameter("cloud_dark", Color(0.46, 0.24, 0.40))
	env.fog_light_color = Color(0.62, 0.36, 0.34)
	_sun.light_color = Color(1.0, 0.76, 0.48); _sun.light_energy = 1.05; _sun.rotation = Basis.looking_at(Vector3(0.55, -0.34, 0.83).normalized()).get_euler()
	_fill.light_energy = 0.10

func _cord(a: Body, b: Body) -> void:   # 手から手へ、ゆるく垂れる金の糸
	var c := LinkScene.Cord.new(); add_child(c); c.width = 0.006
	c.pts = func(u: float) -> Vector3:
		var p := a.hand_r.global_position; var q := b.hand_l.global_position
		return p.lerp(q, u) + Vector3(0, -0.16 * 4.0 * u * (1.0 - u) + 0.012 * sin(u * 9.0 + _t * 3.0), 0)
	create_tween().tween_property(c, "grow", 1.0, 1.2).set_trans(Tween.TRANS_SINE).set_delay(0.5)

func _title_card() -> void:
	var cl := CanvasLayer.new(); cl.layer = 6; add_child(cl)
	var c := Control.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.modulate.a = 0.0; cl.add_child(c)
	for l in [["第1章", 24, 150, Color(0.96, 0.82, 0.46)], ["差し出した手", 66, 183, Color(1, 0.98, 0.93)], ["2章へ続く", 20, 290, Color(1, 0.96, 0.88)]]:
		var t := Label.new(); t.text = l[0]; t.add_theme_font_override("font", UiKit.title_font()); t.add_theme_font_size_override("font_size", l[1]); t.add_theme_color_override("font_color", l[3])
		t.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.16)); t.add_theme_constant_override("outline_size", 10)
		t.position = Vector2(0, l[2]); t.size = Vector2(1280, 40); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.add_child(t)
	var ln := ColorRect.new(); ln.color = Color(0.96, 0.82, 0.46); ln.size = Vector2(0, 2); ln.position = Vector2(640, 279); c.add_child(ln)
	var tw := create_tween(); tw.tween_property(c, "modulate:a", 1.0, 1.0)
	tw.parallel().tween_property(ln, "size:x", 380.0, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ln, "position:x", 450.0, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _end() -> void:
	if over: return
	over = true
	Engine.time_scale = 1.0; hush(); Se.loop("", 0.0)
	print("[ending] done")
	Fx.wipe_in(battle)
	await get_tree().create_timer(0.45).timeout
	battle.finished.emit()

func _exit_tree() -> void: pass
