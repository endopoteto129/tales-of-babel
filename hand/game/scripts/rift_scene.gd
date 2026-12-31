# イベントシーン「空が裂けて黒い手が現れる」(約30秒)
# 村の朝 → 空の裂け目 → 黒い籠手の手 → ミナが浮き上がる → レンが飛びついてかばう → レンの手のひらが「拒む手」をはじく
class_name RiftScene
extends Node3D

const RIFT_AT := Vector3(1.0, 19.0, -30.0)
const RIFT_N := Vector3(0, -0.30, 0.954)      # 裂け目の面の向き(広場のほうへ少しうつむく)
const ROOT_AT := Vector3(1.0, 24.0, -48.0)    # 腕の根元(裂け目の奥)
const MINA_AT := Vector3(2.4, 0, -1.2)
const REN_FROM := Vector3(-1.4, 0, 5.2)
const K := 8.0                                 # 手の大きさ(手首から指先まで約 9m)

var r_at := RIFT_AT      # 続きの場面(EndScene)では別の場所に開く
var r_n := RIFT_N
var root_at := ROOT_AT
var village: Node
var cam: Camera3D
var hand: VoidHand
var rift: MeshInstance3D
var rm := ShaderMaterial.new()
var ren: Body
var mina: Body
var elder: Body
var oldo: Body
var skip := false
var over := false
var _cam_v := Vector3.ZERO        # カメラの流れ
var _at_v := Vector3.ZERO
var _cp := Vector3.ZERO
var _ca := Vector3.ZERO
var _track = null                  # カメラの注視点がついていく相手 [Node3D, ずれ]
var _w := {"p": Vector3(1.0, 22.0, -40.0), "f": Vector3(0, -0.3, 1), "n": Vector3(0, -1, -0.3)}   # 手首の位置、指の向き、手のひらの向き
var _red: OmniLight3D
var _gold: OmniLight3D
var _vio: OmniLight3D            # 手のひらの紫の光
var _bars: Array = []
var _t := 0.0
var _grab := false
var _shake := 0.0
var _motes: CPUParticles3D
var _ring: MeshInstance3D

func setup(v: Node) -> RiftScene:
	village = v; cam = v.cam
	for n in v.npcs:
		match n.d.id:
			"mina": mina = n.b
			"elder": elder = n.b
			"oldo": oldo = n.b
		n.b.get_child(n.b.get_child_count() - 1).visible = false   # 名札
	v.player.visible = false
	ren = Body.new().setup_model("ren"); add_child(ren)
	ren.position = REN_FROM
	_look(ren, Vector3(0, 0, -20))
	mina.position = MINA_AT; _look(mina, Vector3(0, 0, -20))
	elder.position = Vector3(-3.4, 0, -1.6); _look(elder, Vector3(0, 0, -20)); elder.play("idle")
	oldo.position = Vector3(-5.2, 0, 1.0); _look(oldo, Vector3(0, 0, -20)); oldo.play("idle")
	_stage()
	return self

func _stage() -> void:   # 裂け目、手、光、黒帯
	# 裂け目
	rift = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(46, 27); rift.mesh = q
	rm.shader = preload("res://shaders/rift.gdshader"); rm.render_priority = -1; rift.material_override = rm
	rift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(rift)
	rift.look_at_from_position(r_at, r_at - r_n, Vector3.UP)
	hand = VoidHand.new(); add_child(hand); hand.scale = Vector3.ONE * K; hand.visible = false
	hand.set_clip(r_n, r_at + r_n * 0.05)
	_red = OmniLight3D.new(); _red.light_color = Color(1.0, 0.22, 0.34); _red.omni_range = 60.0; _red.omni_attenuation = 0.6; _red.light_energy = 0.0; add_child(_red); _red.position = Vector3(1, 13, -17)
	_gold = OmniLight3D.new(); _gold.light_color = Color(1.0, 0.80, 0.36); _gold.omni_range = 7.0; _gold.light_energy = 0.0; add_child(_gold)
	_vio = OmniLight3D.new(); _vio.light_color = Color(0.70, 0.38, 1.0); _vio.omni_range = 7.0; _vio.light_energy = 0.0; add_child(_vio)
	# 上下の黒帯
	var cl := CanvasLayer.new(); cl.layer = 3; add_child(cl)
	for i in 2:
		var r := ColorRect.new(); r.color = Color(0.012, 0.01, 0.025); r.anchor_right = 1.0; r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i == 1: r.anchor_top = 1.0; r.anchor_bottom = 1.0
		cl.add_child(r); _bars.append(r)

func _look(b: Node3D, at: Vector3) -> void:
	var d := at - b.global_position
	b.rotation.y = atan2(-d.x, -d.z)

# 長押しで飛ばす。うっかり押しただけでは飛ばず、押すと右下に案内が出る
var _hold := 0.0
var _hint_t := 0.0
var _sk: Control
var _sk_bar: ColorRect
func _skip_tick(delta: float) -> bool:
	if _sk == null:
		var cl := CanvasLayer.new(); cl.layer = 8; add_child(cl)
		_sk = Control.new(); _sk.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); _sk.modulate.a = 0.0; cl.add_child(_sk)
		var l := Label.new(); l.text = "× / K 長押しでスキップ"; l.add_theme_font_size_override("font_size", 17); l.position = Vector2(-240, -46); l.size = Vector2(216, 24); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; _sk.add_child(l)
		_sk_bar = ColorRect.new(); _sk_bar.color = Color(1.0, 0.82, 0.42); _sk_bar.position = Vector2(-216, -18); _sk_bar.size = Vector2(0, 3); _sk.add_child(_sk_bar)
	var on := Input.is_action_pressed("pause") or Input.is_action_pressed("dodge")
	_hold = _hold + delta if on else maxf(0.0, _hold - delta * 3.0)
	if on or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ui_accept"): _hint_t = 1.8
	_hint_t = maxf(0.0, _hint_t - delta)
	_sk.modulate.a = move_toward(_sk.modulate.a, 1.0 if _hint_t > 0.0 else 0.0, delta * 5.0)
	_sk_bar.size.x = 192.0 * clampf(_hold / 0.8, 0.0, 1.0)
	return _hold >= 0.8

func _process(delta: float) -> void:
	_t += delta
	if over: return
	if _skip_tick(delta): skip = true; _end(); return
	for i in 2:   # 黒帯
		var r: ColorRect = _bars[i]; var h := 58.0 * smoothstep(0.0, 0.8, _t)
		if i == 0: r.offset_bottom = h
		else: r.offset_top = -h
	_cp += _cam_v * delta; _ca += _at_v * delta
	var a := _ca
	if _track: a = (_track[0] as Node3D).global_position + _track[1]
	_shake = maxf(0.0, _shake - delta * 1.1)
	var sh := _shake * _shake
	var j := Vector3(sin(_t * 47.0) + sin(_t * 29.0 + 1.0), sin(_t * 53.0 + 2.0) + sin(_t * 31.0), 0) * 0.5 * sh
	cam.position = _cp + Vector3(j.x, j.y, 0) * 0.25
	cam.look_at(a + j * 0.35)
	if hand.visible: hand.place(_w.p, _w.f, _w.n, root_at)
	_vio.light_energy = hand.core_mat.albedo_color.a * 0.55 if hand.visible else 0.0
	_vio.position = hand.core.global_position + (_w.n as Vector3).normalized() * 0.6

# ---------- 道具
func cut(p: Vector3, a: Vector3, fov: float, v := Vector3.ZERO, av := Vector3.ZERO, track = null, well := false) -> void:
	village.well.visible = well   # 井戸は、映ると邪魔なカットでは隠す
	_cp = p; _ca = a; _cam_v = v; _at_v = av; _track = track
	cam.fov = fov; HitFeel.base_fov = fov

func wait(s: float) -> bool:   # スキップされたら false
	await get_tree().create_timer(s, false).timeout
	return not over

func shake(k: float) -> void: _shake = clampf(maxf(_shake, k), 0.0, 1.4)

func to_hand(p: Vector3, f: Vector3, n: Vector3, dur: float, tr := Tween.TRANS_CUBIC, ea := Tween.EASE_OUT) -> void:
	var a: Dictionary = _w.duplicate()
	create_tween().tween_method(func(u: float) -> void:
		_w = {"p": (a.p as Vector3).lerp(p, u), "f": (a.f as Vector3).normalized().slerp(f.normalized(), u), "n": (a.n as Vector3).lerp(n, u)}, 0.0, 1.0, dur).set_trans(tr).set_ease(ea)

func say(who: String, text: String, loud := 1.0) -> void:
	village.sub(who, text)
	for e in [["レン", ren], ["ミナ", mina], ["長老", elder], ["オルド", oldo]]:
		(e[1] as Body).hum.speaking = loud if e[0] == who else 0.0
	var tm := get_tree().create_timer(0.055 * text.length() + 0.25, false)
	tm.timeout.connect(func() -> void:
		for b in [ren, mina, elder, oldo]: if is_instance_valid(b): b.hum.speaking = 0.0)

func hush() -> void: village.sub("", "")

func shards(n: int) -> void:   # 割れて降ってくる空のかけら
	var p := CPUParticles3D.new(); p.one_shot = true; p.explosiveness = 0.85; p.amount = n; p.lifetime = 4.0
	var m := PrismMesh.new(); m.size = Vector3(1.0, 1.5, 0.06); p.mesh = m
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.vertex_color_use_as_albedo = true; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.disable_fog = true; p.material_override = mt
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(12, 1.6, 0.5)
	p.direction = Vector3(0, 0.1, 1); p.spread = 60.0; p.initial_velocity_min = 2.0; p.initial_velocity_max = 9.0; p.gravity = Vector3(0, -7.5, 0)
	p.particle_flag_rotate_y = true; p.angle_min = -180; p.angle_max = 180; p.angular_velocity_min = -260; p.angular_velocity_max = 260
	p.scale_amount_min = 0.25; p.scale_amount_max = 1.15
	var g := Gradient.new(); g.set_color(0, Color(0.42, 0.58, 0.92)); g.set_color(1, Color(0.72, 0.30, 0.55)); p.color_initial_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.position = r_at + r_n * 0.6; add_child(p); p.emitting = true

func motes(at: Vector3, col: Color, n: int, r: float, up: float, life := 1.6, size := 0.024) -> CPUParticles3D:   # 立ちのぼる光の粒
	var p := CPUParticles3D.new(); p.amount = n; p.lifetime = life
	var m := SphereMesh.new(); m.radius = size; m.height = size * 2.0; m.radial_segments = 6; m.rings = 3; p.mesh = m
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = col; p.material_override = mt
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = r
	p.direction = Vector3.UP; p.spread = 12.0; p.initial_velocity_min = up * 0.5; p.initial_velocity_max = up; p.gravity = Vector3.ZERO
	var c := Curve.new(); c.add_point(Vector2(0, 0.2)); c.add_point(Vector2(0.3, 1.0)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.position = at; add_child(p)
	return p

func glow_ring(at: Vector3, col: Color, r0: float, r1: float, dur: float, face := Vector3.ZERO) -> void:   # 広がる光の輪
	var mi := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.965; tm.outer_radius = 1.0; tm.rings = 48; tm.ring_segments = 6; mi.mesh = tm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_color = col; mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); mi.position = at
	if face != Vector3.ZERO: mi.quaternion = Quaternion(Vector3.UP, face.normalized())
	mi.scale = Vector3.ONE * r0
	var tw := create_tween(); tw.tween_property(mi, "scale", Vector3.ONE * r1, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, dur); tw.tween_callback(mi.queue_free)

func palm_of(b: Body) -> Vector3: return b.hand_r.global_position

# ---------- 本編
func run() -> void:
	Bgm.play("", 0.0, 0.7)   # 村の曲が途切れて、静かになる
	Se.loop("rift_drone", -10.0)
	# 1 静かな朝が止まる
	cut(Vector3(-2.6, 1.05, 10.4), Vector3(0.4, 3.1, -6), 46.0, Vector3(0.10, 0.02, -0.55), Vector3(0, 0.75, 0), null, true)
	for b in [ren, mina, elder, oldo]: b.hum.act("normal", RIFT_AT)
	create_tween().tween_method(village.darken, 0.0, 0.62, 3.0)
	Se.play("rift_crack", -9.0, 0.7)
	create_tween().tween_method(func(v: float) -> void: rm.set_shader_parameter("crack", v), 0.0, 0.40, 2.2)
	await get_tree().create_timer(0.7, false).timeout
	say("長老", "……風が、止んだ")
	if not await wait(2.0): return
	# 2 空が割れる
	hush()
	cut(Vector3(-0.4, 2.2, 1.5), RIFT_AT + Vector3(0, -1.5, 0), 52.0, Vector3(0, 0.05, -0.5))
	create_tween().tween_method(func(v: float) -> void: rm.set_shader_parameter("crack", v), 0.40, 1.0, 0.35)
	Se.play("rift_crack", -2.0); shake(0.7)
	if not await wait(0.75): return
	create_tween().tween_method(func(v: float) -> void: rm.set_shader_parameter("open", v), 0.0, 0.42, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(_red, "light_energy", 0.42, 0.5)
	create_tween().tween_method(village.darken, 0.62, 1.0, 0.8)
	shards(70); Se.play("shatter", 0.0, 0.62); Se.play("hand_boom", -3.0); shake(1.2)
	if not await wait(1.7): return
	# 3 レンの顔
	var h := ren.hum.head_at()
	ren.hum.act("surprise", RIFT_AT)
	cut(h + Vector3(0.42, -0.10, -1.05), h + Vector3(0, 0.0, 0), 34.0, Vector3(0, 0, 0.10))
	if not await wait(0.35): return
	say("レン", "空が……割れた……？")
	if not await wait(1.35): return
	# 4 裂け目のふちを、巨大な指がつかむ
	hush()
	hand.visible = true; hand.light_core(0.0, 0.01)
	_w = {"p": Vector3(0.0, 14.6, -31.8), "f": Vector3(0.10, -0.55, 1.0), "n": Vector3(0, -1, -0.5)}
	hand.curl = [0.05, 0.05, 0.05, 0.05, 0.1]; hand.spread = 0.9
	cut(Vector3(-3.2, 0.9, 6.5), Vector3(0.6, 11.5, -24), 50.0, Vector3(0.10, 0.0, -0.35))
	to_hand(Vector3(0.0, 15.6, -29.4), Vector3(0.05, -0.45, 1.0), Vector3(0, -1, -0.45), 0.7)
	if not await wait(0.55): return
	hand.pose([0.62, 0.66, 0.64, 0.6, 0.5], 0.7, 0.28, Tween.TRANS_BACK); Se.play("hand_boom", 0.0, 1.25); shake(1.0)
	if not await wait(0.9): return
	# 口をこじ開けて、手が出てくる
	create_tween().tween_method(func(v: float) -> void: rm.set_shader_parameter("open", v), 0.42, 1.0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	shards(60); Se.play("shatter", -1.0, 0.5); Se.play("hand_roar", 0.0); shake(1.3)
	hand.pose([0.02, 0.0, 0.03, 0.06, 0.05], 1.0, 0.9)
	to_hand(Vector3(0.8, 17.0, -17.5), Vector3(0.05, -0.25, 1.0), Vector3(0, -1, -0.2), 1.5, Tween.TRANS_QUART)
	_at_v = Vector3(0, 2.6, 4.0)
	if not await wait(1.7): return
	# 5 村の人たち
	var o := oldo.hum.head_at()
	for b in [elder, oldo]: b.hum.act("surprise", RIFT_AT)
	oldo.hum.act("angry", mina.hum)
	oldo.play("ual2/Idle_Rail_Call")
	cut(o + Vector3(1.5, -0.15, -1.7), o + Vector3(0.35, -0.12, 0), 38.0, Vector3(-0.10, 0, 0))
	say("オルド", "黒い手だ……！ 走れ、ミナ！", 2.0)
	if not await wait(1.5): return
	# 6 逃げるミナの背後に、手が降りてくる
	hush()
	mina.position = Vector3(2.4, 0, -4.2); _look(mina, Vector3(1.6, 0, 6)); mina.play("run", 1.15); mina.hum.act("hurt")
	create_tween().tween_property(mina, "position", MINA_AT, 1.1)
	_w = {"p": Vector3(3.2, 16.0, -19.0), "f": Vector3(0, -0.65, 1.0), "n": Vector3(0, -1, -0.6)}
	to_hand(Vector3(2.9, 9.8, -11.0), Vector3(0, -0.62, 1.0), Vector3(0, -1, -0.55), 1.7, Tween.TRANS_SINE)
	hand.pose([0.10, 0.06, 0.08, 0.14, 0.12], 1.0, 1.2); hand.light_core(0.9, 1.4)
	cut(Vector3(1.4, 0.62, 3.2), Vector3(2.3, 2.5, -4.0), 52.0, Vector3(0, 0, 0.35))
	Se.play("hand_roar", -4.0, 0.8)
	if not await wait(1.1): return
	# 7 ミナが浮く
	Se.play("void_pull", -2.0)
	mina.play("ual2/NinjaJump_Idle"); mina.hum.act("hurt", ren.hum); mina.hum.speaking = 0.0
	_motes = motes(MINA_AT + Vector3(0, 0.4, 0), Color(0.80, 0.42, 1.0), 60, 0.75, 3.4)
	glow_ring(MINA_AT + Vector3(0, 0.05, 0), Color(0.70, 0.30, 1.0), 0.2, 1.7, 0.7)
	create_tween().tween_property(mina, "position", MINA_AT + Vector3(0, 1.55, -0.2), 2.2).set_trans(Tween.TRANS_SINE)
	if not await wait(0.45): return
	cut(MINA_AT + Vector3(-1.9, 0.75, 2.3), Vector3.ZERO, 40.0, Vector3(0.12, 0.05, -0.12), Vector3.ZERO, [mina, Vector3(0, 0.82, 0)])
	say("ミナ", "いやっ……！ レン兄ちゃん！", 2.0)
	if not await wait(1.35): return
	# 8 レンが走る
	hush()
	ren.position = Vector3(-1.2, 0, 5.4); _look(ren, MINA_AT); ren.play("sprint", 1.25); ren.hum.act("shout", mina.hum)
	var run_to := MINA_AT + Vector3(-0.75, 0, 1.35)
	create_tween().tween_property(ren, "position", run_to, 0.95)
	cut(Vector3(2.6, 0.75, 5.6), Vector3.ZERO, 44.0, Vector3(0.1, 0, -3.6), Vector3.ZERO, [ren, Vector3(0.1, 1.05, 0)])
	say("レン", "ミナ――ッ！", 2.0); Se.play("swing1", -3.0, 0.7)
	if not await wait(0.92): return
	# 9 跳んで、手をつかむ
	hush()
	ren.play("ual1/Jump_Start", 1.6); Se.play("jump", -4.0, 0.9)
	var top := Vector3(MINA_AT.x - 0.52, 0.72, MINA_AT.z + 0.36)
	create_tween().tween_property(ren, "position", top, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var grip := MINA_AT + Vector3(-0.20, 2.12, 0.12)
	ren.hum._look.hands["Right"] = {"at": grip + Vector3(-0.05, 0, 0.03), "reach": 0.99, "el": Vector3(0.4, -1.0, -0.2)}
	mina.hum._look.hands["Left"] = {"at": grip + Vector3(0.05, 0, -0.03), "reach": 0.99, "el": Vector3(0.4, -0.6, 0.2)}
	mina.position = MINA_AT + Vector3(0.06, 1.35, -0.1)
	_look(mina, ren.position + Vector3(0, 0, 0.4))
	if not await wait(0.24): return
	var gm := (ren.hand_r.global_position + mina.hand_l.global_position) * 0.5 + Vector3(0, 0.08, 0)
	cut(gm + Vector3(0.55, 0.10, 1.35), gm, 38.0, Vector3(-0.15, 0, -0.25))
	Engine.time_scale = 0.35
	if not await wait(0.10): return
	Se.play("hit_punch", -5.0, 0.8); shake(0.35)
	_gold.position = grip + Vector3(0, 0.1, 0.35); create_tween().tween_property(_gold, "light_energy", 0.2, 0.1)
	motes(grip, Color(1.0, 0.85, 0.42), 24, 0.08, 0.9, 0.9, 0.010)
	if not await wait(0.34): return
	Engine.time_scale = 1.0
	# 10 引き下ろして、かばう。巨大な手が迫る(手の側から見下ろす)
	_motes.emitting = false
	create_tween().tween_property(_gold, "light_energy", 0.0, 0.3)
	var stand := Vector3(1.7, 0, -1.5)
	ren.position = stand + Vector3(0, 0.5, 0); create_tween().tween_property(ren, "position", stand, 0.2).set_ease(Tween.EASE_IN)
	mina.position = stand + Vector3(-0.30, 0, 0.72); mina.play("ual1/Crouch_Idle"); _look(mina, Vector3(2, 0, -10)); mina.hum.gest("chest"); mina.hum.act("hurt", hand, 0.0, 0.2, 0.2)
	ren.play("ual1/Idle"); _look(ren, Vector3(2.2, 0, -12)); ren.hum.gest(""); ren.hum.act("angry", Vector3(2.4, 5.0, -9.0))
	Se.play("impact_big", -5.0); shake(0.4)
	_w = {"p": Vector3(4.2, 8.4, -12.5), "f": Vector3(-0.10, -0.62, 1.0), "n": Vector3(-0.05, -1, -0.55)}
	to_hand(Vector3(2.4, 5.5, -9.9), Vector3(-0.04, -0.40, 1.0), Vector3(0, -1, -0.40), 1.5, Tween.TRANS_SINE)
	hand.pose([0.28, 0.24, 0.28, 0.34, 0.3], 0.9, 1.2)
	elder.position = Vector3(-6.4, 0, 3.4); oldo.position = Vector3(-7.6, 0, 1.4)   # 横からのカメラをふさがない所へ下がらせる
	cut(Vector3(-1.7, 3.1, -5.2), Vector3(2.0, 1.75, -2.3), 47.0, Vector3(0.20, -0.45, 0.10))
	if not await wait(1.5): return
	# 11 小さな手と、巨大な手(この場面の決めの1枚)
	ren.hum._look.hands["Right"] = {"at": stand + Vector3(0.20, 1.78, -0.62), "reach": 0.99, "el": Vector3(0.5, -1.0, -0.1), "palm": 1.6}
	ren.hum._look.hands["Left"] = {"at": stand + Vector3(-0.62, 1.0, 0.30), "reach": 0.95, "el": Vector3(0.9, -0.6, -0.2)}
	ren.hum.act("angry", Vector3(1.9, 3.0, -4.0), 0.0, 0.0, 0.10)
	var f := Vector3(0, 0.72, 0.69); var pn := Vector3(0, -0.69, 0.72)
	_w = {"p": Vector3(1.9, 3.1, -7.6), "f": f, "n": pn}
	hand.pose([0.12, 0.05, 0.14, 0.24, 0.2], 1.1, 0.1); hand.tremble = 0.010; hand.light_core(1.0, 0.3)
	to_hand(Vector3(1.9, 1.75, -5.4), f, pn, 1.5, Tween.TRANS_SINE)
	cut(Vector3(0.55, 0.75, 1.9), Vector3(1.85, 2.75, -4.5), 56.0, Vector3(0.10, 0, -0.30))
	Se.play("charge", -5.0, 0.6)
	if not await wait(0.3): return
	say("レン", "この子に……")
	if not await wait(0.85): return
	# 叫ぶ顔。設定画の叫び顔と同じ、前の下から(右手が顔を隠さない左側)
	var fh := ren.hum.head_at()
	ren.hum.expr = "shout_l"
	cut(fh + Vector3(-0.62, -0.22, -1.0), fh + Vector3(-0.02, 0.0, 0), 29.0, Vector3(0.05, 0, 0.18))
	say("レン", "触るなッ！！", 2.0); shake(0.4)
	if not await wait(0.85): return
	to_hand(Vector3(1.9, 0.95, -4.15), f, pn, 0.75, Tween.TRANS_QUAD, Tween.EASE_IN)
	ren.hum.expr = "shout"
	cut(Vector3(-3.2, 1.45, -0.3), Vector3(1.9, 2.15, -2.7), 48.0, Vector3(0.35, 0, -0.05), Vector3(0, 0.2, 0))
	if not await wait(0.75): return
	# 12 触れた瞬間、金の光がはじける
	hush()
	var tp := palm_of(ren) + Vector3(0, 0.05, -0.12)
	_flash(Color(1.0, 0.93, 0.72), 0.55); shake(1.4)
	Se.play("just", 0.0, 0.8); Se.play("hand_boom", 0.0, 0.8); Se.play("shatter", -4.0, 0.9)
	hand.tremble = 0.05; hand.light_core(0.0, 0.1)
	_gold.position = tp + Vector3(0.6, 0.2, 0.2); _gold.omni_range = 16.0; _gold.light_energy = 0.9
	for i in 3: glow_ring(tp, Color(1.0, 0.80, 0.36), 0.1, 0.9 + i * 0.75, 0.5 + i * 0.18, Vector3(0, 0.69, -0.72))
	var bst := motes(tp, Color(1.0, 0.86, 0.45), 90, 0.2, 7.0, 1.2); bst.one_shot = true; bst.explosiveness = 0.95; bst.spread = 180.0
	Engine.time_scale = 0.25
	if not await wait(0.16): return
	Engine.time_scale = 1.0
	hand.pose([0.0, -0.10, 0.0, 0.05, -0.1], 1.3, 0.25, Tween.TRANS_BACK)
	to_hand(Vector3(3.6, 10.5, -14.5), Vector3(0.15, 0.55, 1.0), Vector3(0.1, -1, 0.5), 0.8, Tween.TRANS_QUART)
	Se.play("hand_roar", 1.0, 1.2)
	create_tween().tween_property(_gold, "light_energy", 0.35, 1.2)
	if not await wait(0.75): return
	# 13 手が裂け目へ逃げ帰る
	cut(Vector3(-2.2, 1.2, 4.6), Vector3(1.4, 8.6, -20), 52.0, Vector3(0, 0, -0.3), Vector3(0, 2.0, 0))
	hand.pose([0.7, 0.75, 0.8, 0.8, 0.6], 0.2, 0.9)
	to_hand(Vector3(1.2, 21.5, -40.0), Vector3(0, -0.3, 1.0), Vector3(0, -1, -0.3), 1.3, Tween.TRANS_CUBIC, Tween.EASE_IN)
	if not await wait(1.35): return
	hand.visible = false; Se.play("hand_boom", -4.0, 0.7); shake(0.5)
	create_tween().tween_method(func(v: float) -> void: rm.set_shader_parameter("open", v), 1.0, 0.5, 1.0)
	if not await wait(0.35): return
	# 14 レンが自分の手のひらを見る
	ren.play("idle"); ren.hum._look.hands["Left"] = null
	var hp := ren.position + Vector3(0.16, 1.26, -0.38)
	ren.hum._look.hands["Right"] = {"at": hp, "reach": 0.8, "el": Vector3(0.7, -1.0, 0.1), "palm": 0.8}
	ren.hum.act("surprise", hp + Vector3(0, 0.05, 0), 0.05, 0.12)
	_gold.position = hp + Vector3(0.1, 0.12, -0.3); _gold.omni_range = 1.8; _gold.light_energy = 0.35
	motes(hp + Vector3(0, 0.08, 0), Color(1.0, 0.86, 0.45), 16, 0.05, 0.45, 1.4, 0.007)
	var rh := ren.hum.head_at()
	cut(rh + Vector3(0.85, 0.02, -1.15), rh + Vector3(0.04, -0.14, -0.08), 34.0, Vector3(-0.05, 0, 0.04), Vector3.ZERO, null, true)
	if not await wait(0.4): return
	say("レン", "今のは……俺の、手が……？")
	if not await wait(2.1): return
	# 15 残った裂け目から、獣が落ちてくる
	Se.play("roar", 0.0, 0.75); shake(0.5)
	for b in [ren, mina]: b.hum.gest("")
	ren.hum.act("angry", Vector3(2, 6, -14)); mina.hum.act("hurt", ren.hum)
	_look(ren, Vector3(2, 0, -14))
	cut(ren.position + Vector3(-1.5, 0.95, 3.4), Vector3(1.9, 4.2, -14), 50.0, Vector3(0, 0, -0.2), Vector3(0, -2.4, 0))
	_beast()
	say("オルド", "まだ来るぞ！ 獣だ！", 2.0)
	if not await wait(1.55): return
	# 16 獣と向き合う
	hush()
	cut(BEAST_AT + Vector3(0.9, 0.75, 2.3), BEAST_AT + Vector3(0, 0.78, 0.3), 42.0, Vector3(-0.1, 0, -0.35))
	wolf.play("windup"); Se.play("roar", 1.0, 0.95); shake(0.5)
	if not await wait(1.0): return
	_end()

const BEAST_AT := Vector3(2.0, 0, -7.6)
var wolf: Creature
func _beast() -> void:   # 裂け目から落ちてくる獣(次の戦闘のウルフ)
	wolf = Creature.new().setup("wolf"); add_child(wolf); Creature.near_fade("wolf", false); wolf.rotation.y = PI; wolf.position = Vector3(2.0, 15.0, -24.0)
	var tw := create_tween(); tw.tween_property(wolf, "position", BEAST_AT, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		shake(0.7); Se.play("impact_big", 0.0, 0.8)
		glow_ring(BEAST_AT + Vector3(0, 0.1, 0), Color(0.72, 0.25, 0.95), 0.4, 3.0, 0.5)
		var b := motes(BEAST_AT, Color(0.50, 0.20, 0.72), 36, 0.5, 5.0, 0.8, 0.05); b.one_shot = true; b.explosiveness = 0.9; b.spread = 70.0)

func _flash(c: Color, dur: float) -> void:
	var cl := CanvasLayer.new(); cl.layer = 4; add_child(cl)
	var r := ColorRect.new(); r.color = c; r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(r)
	var tw := r.create_tween().set_ignore_time_scale(true); tw.tween_property(r, "color:a", 0.0, dur); tw.tween_callback(cl.queue_free)

func _end() -> void:
	if over: return
	over = true
	Engine.time_scale = 1.0; hush(); Se.loop("", 0.0)
	Fx.wipe_in(village)
	await get_tree().create_timer(0.4).timeout
	village.to_battle.emit()

func _exit_tree() -> void:
	Creature.near_fade("wolf", true)
