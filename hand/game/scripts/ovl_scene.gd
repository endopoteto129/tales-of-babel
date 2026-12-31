class_name OvlScene extends Node3D
# OVLの発動：5人が手をつないで輪になる → 4人が光になり、レンの胸へ吸い込まれる → 金の光をまとって強化状態へ
# 2回目からは短く。× か △ で飛ばせる
signal done
const WHO := ["sierra", "bram", "lilica", "raiga"]   # レンの左手から順に、輪を一周
const R := 0.76
const HY := 1.00
const UP := 60.0   # 舞台の柱や敵が写らないよう、はるか上の何もない所で演じる
var battle: Node
var ren: Ren
var pals := {}
var _t := 0.0
var _grip := {}
var _back: ShaderMaterial
var _root_vis := []
var _line: MeshInstance3D
var _line_m: StandardMaterial3D
var _knots := []
var _shot := ""
var _orbs := {}
var _end := false
var _fast := false
var _power := false
var _yaw := 0.0
var _light: OmniLight3D
static var seen := 0

static func pt(i: int, r := R) -> Vector3:   # 0=レン。輪の中での位置（レンは手前=+Z）
	var a := TAU * i / 5.0
	return Vector3(sin(a) * r, 0, cos(a) * r)

func setup(b: Node) -> OvlScene:
	battle = b; ren = b.ren; process_priority = 5; return self   # レン(0)の後、カメラ(10)の前

func run() -> void:
	_fast = seen > 0; seen += 1
	battle.frozen = true; HitFeel.end_slow()
	battle.hud.visible = false
	var c := ren.global_position
	_yaw = ren.body.global_rotation.y
	global_position = c + Vector3(0, UP, 0); rotation.y = _yaw   # レンは手前(+Z)から輪の中を向く
	# 舞台：敵も景色も隠し、5人だけにする
	for f in battle.foes: if is_instance_valid(f): _root_vis.append([f, f.visible]); f.visible = false
	for a: Ally in battle.allies.values(): a.go_in(true)
	for s in ren._spirit_cache.values(): s.visible = false
	var sp := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 15.0; sm.height = 30.0; sm.radial_segments = 32; sm.rings = 16; sp.mesh = sm
	_back = ShaderMaterial.new(); _back.shader = preload("res://shaders/ovl_back.gdshader"); _back.set_shader_parameter("k", 0.25); sp.material_override = _back; add_child(sp)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q in [[1.75, 1.70, Color(0.95, 0.66, 0.24)], [1.62, 0.0, Color(0.10, 0.065, 0.20)], [1.36, 1.34, Color(0.95, 0.66, 0.24)]]:   # 足もとの光の輪
		var fl := MeshInstance3D.new()
		if q[1] > 0.0: var tm := TorusMesh.new(); tm.outer_radius = q[0]; tm.inner_radius = q[1]; tm.rings = 64; tm.ring_segments = 6; fl.mesh = tm; fl.scale.y = 0.2
		else: var cm := CylinderMesh.new(); cm.top_radius = q[0]; cm.bottom_radius = q[0]; cm.height = 0.01; cm.radial_segments = 48; fl.mesh = cm
		var fm := StandardMaterial3D.new(); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.albedo_color = q[2]; fm.disable_fog = true; fl.material_override = fm; add_child(fl)
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = OmniLight3D.new(); _light.light_color = Color(1.0, 0.82, 0.5); _light.light_energy = 0.35; _light.omni_range = 6.0; _light.shadow_enabled = false; _light.position = Vector3(0, 1.2, 0); add_child(_light)
	# 並ぶ：全員が輪の内側を向く
	ren.put_away(); ren._aura_k = 0.0
	if ren._aura: ren._aura.set_shader_parameter("power", 0.0)
	ren.body.play("idle", 1.0, 0.0)
	ren.body.global_position = to_global(pt(0)); ren.body.look_at(global_position)
	for i in 4:
		var who: String = WHO[i]; var g: Body = battle.allies[who].body; var al: Ally = battle.allies[who]
		pals[who] = al
		al.visible = true; g.visible = true; g.scale = Vector3.ONE; al.global_position = to_global(pt(i + 1)); al.look_at(global_position); g.rotation = Vector3.ZERO
		g.play("idle", 1.0, 0.0); g.ap.seek(randf() * 1.5)
		for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false): mi.lod_bias = 1.0
		for h in [g.hand_r, g.hand_l]: for w in h.get_children(): if w.visible: w.visible = false; _root_vis.append([w, true])
	for i in 5: _face_look(i, "smile" if i != 3 else "joy", Vector3(0, 1.35, 0))
	for i in 5: _hold(i, (i + 1) % 5)
	# 手から手へ走る金の線
	_line = MeshInstance3D.new(); _line.mesh = ImmediateMesh.new(); _line_m = StandardMaterial3D.new(); _line_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _line_m.albedo_color = Color(1.0, 0.84, 0.42); _line_m.cull_mode = BaseMaterial3D.CULL_DISABLED; _line_m.disable_fog = true
	_line.material_override = _line_m; _line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_line)
	Fx.flash_in(0.25, Color(1.0, 0.92, 0.7)); Se.play("link", -2.0, 0.9); Se.play("cutin", -3.0)
	await _play()
	_finish()

func body_of(i: int) -> Body: return ren.body if i == 0 else pals[WHO[i - 1]].body

func _face_look(i: int, e: String, at: Vector3) -> void:
	body_of(i).hum.act(e, to_global(at), 0.0, 0.0, 0.0, 9.0)

# i の人の左右どちらかの手と、隣の j の手を合わせる
func _hold(i: int, j: int) -> void:
	var m := (pt(i) + pt(j)) * 0.5; m = m.normalized() * (m.length() + 0.06); m.y = HY
	for q in [[i, j], [j, i]]:
		var b := body_of(q[0]); var side := "Right" if b.global_basis.x.dot(to_global(m) - b.global_position) > 0.0 else "Left"
		_grip[[b, side]] = {"at": to_global(m), "want": to_global(m)}
		b.hum._look._hd[side] = _grip[[b, side]]; b.hum._look._hw[side] = 0.8
	_knots.append(m)

func _process(delta: float) -> void:
	_t += delta
	if not _power and not _end and ren._aura: ren._aura.set_shader_parameter("power", 0.0)
	if not _end: ren.body.global_position = to_global(pt(0)); ren.body.look_at(global_position)   # 攻撃の踏み込み中に始めても、輪の中の位置からずれない
	if not _end and ren.body.clip != Body.CLIPS.idle: ren.body.play("idle", 1.0, 0.0)
	for k in _grip:
		var g: Dictionary = _grip[k]; var b: Body = k[0]
		var now: Vector3 = (b.hand_r if k[1] == "Right" else b.hand_l).global_position
		g.at = g.want + ((g.at + (g.want - now) * minf(1.0, delta * 8.0)) - g.want).limit_length(0.30)
		b.hum._look.hands[k[1]] = {"at": g.at, "reach": 0.99, "el": Vector3(0.5, -1.0, 0.0), "palm": 0.0, "shake": 0.8}
	if not _end and _t > 0.35 and (Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("action")): _skip = true
var _skip := false

func _wait(s: float) -> void:
	var e := _t + s * (0.62 if _fast else 1.0)
	while _t < e and not _skip: await get_tree().process_frame

func _cut(tag: String, a: Vector3, at: Vector3, fov: float, b := Vector3.INF, dur := 1.0) -> void:
	battle.ev_cam = [to_global(a), to_global(at)]; battle.cam.fov = fov; HitFeel.base_fov = fov; battle.cam.near = 0.05
	battle._log("[ovl_%s] at %.1f" % [tag, battle._t])
	if b != Vector3.INF:
		var my: Array = battle.ev_cam
		create_tween().tween_method(func(v: Vector3) -> void: my[0] = to_global(v), a, b, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)

# 金の輪。k まで一周する
func _ring(k: float, r: float, y: float, w: float) -> void:
	var im := _line.mesh as ImmediateMesh; im.clear_surfaces()
	if k <= 0.01: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := 80
	for i in int(n * k) + 1:
		var a := TAU * i / n; var d := Vector3(sin(a), 0, cos(a))
		var q := w * (0.7 + 0.3 * sin(a * 5.0 + _t * 9.0))
		im.surface_add_vertex(d * (r - q) + Vector3(0, y, 0)); im.surface_add_vertex(d * (r + q) + Vector3(0, y + q * 0.8, 0))
	im.surface_end()

func _play() -> void:
	var m0: Vector3 = _knots[0]
	# 1 手と手が重なる
	if not _fast:
		_cut("clasp", m0 + Vector3(0.62, 0.34, 0.80), m0 + Vector3(0, 0.05, 0), 36.0, m0 + Vector3(0.50, 0.28, 0.66), 0.7)
		await _wait(0.22); Fx.burst(to_global(m0), Color(1.0, 0.86, 0.45), 0.7); Se.play("link", -4.0, 1.2)
		await _wait(0.50)
	# 2 輪になった5人を上から。金の光が手から手へ一周する
	_cut("circle", Vector3(1.6, 3.0, 2.7), Vector3(0, 0.80, 0.0), 42.0, Vector3(-0.9, 2.5, 2.8), 1.5)
	_back.set_shader_parameter("k", 0.55)
	create_tween().tween_method(func(v: float) -> void: _ring(v, R * 0.86, HY + 0.02, 0.014), 0.0, 1.0, 0.7 * (0.62 if _fast else 1.0))
	Se.play("charge", -4.0, 1.1)
	for i in 5:
		await _wait(0.14); Fx.burst(to_global(_knots[i]), Color(1.0, 0.86, 0.45), 0.6)
	await _wait(0.65)
	if _skip: return
	# 3 レンの正面。向こうの仲間を見て笑う
	_cut("face", Vector3(0.16, 1.44, -0.62), Vector3(0, 1.34, 0.76), 38.0, Vector3(0.10, 1.42, -0.45), 1.0)
	_face_look(0, "smile", Vector3(0, 1.45, -1.0)); battle.chat.say("ovl")
	await _wait(0.75)
	if _skip: return
	# 4 4人が光に変わり、胸へ飛び込む
	_grip.clear(); (_line.mesh as ImmediateMesh).clear_surfaces()
	_cut("aura", Vector3(-2.1, 1.75, 2.5), Vector3(0, 0.98, 0.0), 44.0, Vector3(-1.7, 1.6, 2.3), 1.2)
	_back.set_shader_parameter("spd", 2.2)
	for i in 4:
		var who: String = WHO[i]; var al: Ally = pals[who]; var col: Color = Styles.MATE[who].col.lightened(0.25)
		al.body.visible = false
		var g: Body = ren._spirit(who, Styles.MATE[who]); g.top_level = true; g.visible = true; g.set_fade(1.0); g.global_transform = al.global_transform; g.play("idle", 1.0, 0.0)
		Fx.burst(al.global_position + Vector3(0, 1.0, 0), col, 1.1); Fx.rise_sparks(al.global_position, col, 8)
		_orbs[who] = g
	Se.play("cast", -3.0, 0.8)
	await _wait(0.45)
	if _skip: return
	for i in 4: _fly(WHO[i], i, 0.42 * (0.7 if _fast else 1.0))
	_hands(ren.body, "chest")
	await _wait(0.28)
	_cut("chest", Vector3(0.55, 1.30, -0.75), Vector3(0, 1.16, 0.76), 40.0, Vector3(0.40, 1.25, -0.50), 0.7)
	_face_look(0, "smile", Vector3(0.45, 1.3, -0.6))
	await _wait(0.62)
	if _skip: return
	# 5 金の光が噴き上がり、強化状態へ。足もとから見上げる
	var fist := {"c": 0.36, "y": -0.62, "z": 0.22, "el": Vector3(1.0, -0.2, -0.6)}   # 両のこぶしを腰の横で握る
	ren.body.hum._look.hands = {"Left": fist, "Right": fist}; _face_look(0, "", Vector3(-0.3, 1.25, -3.0))
	_power = true
	if ren._aura: ren._aura.set_shader_parameter("power", 1.0)
	_back.set_shader_parameter("k", 1.0); _back.set_shader_parameter("spd", 1.5)
	_cut("power", Vector3(-0.75, 0.42, -1.55), Vector3(0, 1.02, 0.76), 44.0, Vector3(-0.62, 0.36, -1.25), 0.8)
	var at := ren.body.global_position
	Se.play("impact_big", -3.0); Fx.flash_in(0.2, Color(1.0, 0.92, 0.7)); HitFeel.add_trauma(0.5)
	Fx.ring(at + Vector3(0, 0.05, 0), Color(1.0, 0.85, 0.4), 5.0, 0.5); Fx.rise_sparks(at, Color(1.0, 0.86, 0.45), 16)
	await _wait(0.75)

func _hands(b: Body, g: String) -> void:
	b.hum._look.hands = {"Left": null, "Right": null}
	if g != "": b.hum.gest(g, Vector3.INF, "Right")

func _chest() -> Vector3: return ren.body.global_position + Vector3(0, 1.14, 0) - ren.body.global_basis.z * 0.14

func _fly(who: String, i: int, dur: float) -> void:
	var g: Body = _orbs[who]; var col: Color = Styles.MATE[who].col.lightened(0.25)
	var orb := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.11; sm.height = 0.22; orb.mesh = sm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = col.lightened(0.45); m.disable_fog = true; orb.material_override = m; orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(orb); var a := g.global_position + Vector3(0, 1.05, 0); orb.global_position = a; orb.scale = Vector3.ONE * 0.2
	g.create_tween().tween_method(g.set_fade, 1.0, 0.0, 0.16)
	var side := (a - _chest()).cross(Vector3.UP).normalized() * (0.55 if i % 2 == 0 else -0.55)
	var tw := orb.create_tween(); tw.tween_property(orb, "scale", Vector3.ONE, 0.12); tw.tween_interval(0.05 * i)
	tw.tween_method(func(k: float) -> void:
		var p := a.lerp(_chest(), k * k) + side * sin(k * PI) + Vector3(0, 0.45 * sin(k * PI), 0)
		var v := p - orb.global_position
		if v.length() > 0.03: Fx.streak(p, col, v.normalized())
		orb.global_position = p, 0.0, 1.0, dur)
	tw.tween_callback(func() -> void:
		Fx.burst(_chest(), col, 0.9); Se.play("link", -7.0, 1.0 + 0.16 * i); _light.light_energy += 0.15; orb.queue_free())

func _finish() -> void:
	battle._log("[ovl_end] %.1f sec" % _t)
	_end = true
	for g: Body in ren._spirit_cache.values(): g.visible = false; g.top_level = false; g.set_fade(0.0)
	for al: Ally in pals.values():
		al.visible = false; al.body.visible = false; al.body.hum.act_off()
		for mi: MeshInstance3D in al.body.find_children("*", "MeshInstance3D", true, false): mi.lod_bias = Ally.LOD
	for q in _root_vis: if is_instance_valid(q[0]): q[0].visible = q[1]
	ren.body.position = Vector3.ZERO; ren.body.rotation = Vector3(0, _yaw - ren.global_rotation.y, 0)
	ren.body.hum.act_off(); ren.take_out(); ren.spirits_home()
	# 6 戦場へ戻り、金の柱とともに強化状態へ
	visible = false
	battle.cam.fov = 58.0; HitFeel.base_fov = 58.0
	battle.ev_cam = []; battle.hud.visible = true; battle.frozen = false
	done.emit(); queue_free()
