# 1章の試作：レンの村の朝。歩いて村人と話し、空が裂けて最初の戦闘へ
extends Node3D

signal to_battle

const NPCS := [
	{"id": "mina", "name": "ミナ", "pos": Vector3(4.5, 0, -3.0), "col": [Color(0.82, 0.34, 0.40), Color(0.95, 0.88, 0.72)], "scale": 0.72, "kind": "kid",
	 "lines": [["ミナ", "レン兄ちゃん！ 見て見て、わたしのトリガー！"], ["ミナ", "ちっちゃいスコップ！ これで畑のお手伝いするの"], ["レン", "すごいな、ミナ。おばあちゃん、きっと喜ぶよ"]]},
	{"id": "oldo", "name": "鍛冶屋のオルド", "pos": Vector3(-6.0, 0, 2.0), "col": [Color(0.30, 0.36, 0.46), Color(0.24, 0.24, 0.30)], "scale": 1.08, "kind": "smith",
	 "lines": [["オルド", "レン、また人の荷物運びか。お人好しにもほどがあるぞ"], ["オルド", "……で、お前のトリガーは、まだ出ねえのか"], ["レン", "うん。でも手が空いてるから、誰の手伝いでもできるよ"], ["オルド", "ハッ。そういうとこだぞ、お前は"]]},
	{"id": "elder", "name": "長老", "pos": Vector3(0.5, 0, -9.0), "col": [Color(0.38, 0.34, 0.52), Color(0.82, 0.74, 0.56)], "scale": 0.96, "kind": "elder", "last": true,
	 "lines": [["長老", "……レン。西の空の音を聞いたか"], ["長老", "古い言い伝えじゃ。空が裂けるとき、黒い手が人を連れ去る、と"], ["レン", "黒い、手……？"]]},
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
var _rift_cam := false
var obst: Array = [[Vector3.ZERO, 1.35]]   # [中心, 半径] の当たり

func _ready() -> void:
	preload("res://scripts/battle.gd")._inputs()
	for a in OS.get_cmdline_user_args():
		if a == "--autoplay": auto = true
		if a.begins_with("--quit="): _quit_at = float(a.split("=")[1])
		if a.begins_with("--shots="): for x in a.split("=")[1].split(","): _shots.append(float(x))
	_world()
	_village()
	player = Humanoid.new()
	add_child(player)
	player.setup("ren")
	for w in [player.weapon, player.weapon_l]:
		if w: w.visible = false
	player.position = Vector3(0, 0, 6)
	for d in NPCS: _npc(d)
	cam = Camera3D.new(); cam.fov = 55; add_child(cam); HitFeel.camera = cam; HitFeel.base_fov = 55.0
	_make_ui()
	_say_hint("村のみんなと話そう(□ / J で話す)")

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
	_sky.set_shader_parameter("sun_dir", Vector3(0.5, 0.35, -0.8))
	_sky.set_shader_parameter("crack_k", 0.0)
	_sky.set_shader_parameter("red_k", 0.0)
	sky.sky_material = _sky
	_env.background_mode = Environment.BG_SKY; _env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.72, 0.74, 0.86); _env.ambient_light_energy = 0.45
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.fog_enabled = true; _env.fog_light_color = Color(0.70, 0.76, 0.90); _env.fog_density = 0.004; _env.fog_sky_affect = 0.1
	_env.glow_enabled = true; _env.glow_intensity = 0.25
	var we := WorldEnvironment.new(); we.environment = _env; add_child(we)
	_sun = DirectionalLight3D.new(); _sun.rotation_degrees = Vector3(-40, -150, 0)
	_sun.light_color = Color(1.0, 0.95, 0.85); _sun.light_energy = 1.0; _sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 40.0
	add_child(_sun)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(90, 90); g.mesh = pm
	var gm := ShaderMaterial.new(); gm.shader = preload("res://shaders/hand_ground.gdshader")
	gm.set_shader_parameter("plaza_r", 7.5); gm.set_shader_parameter("gold_k", 0.0)
	gm.set_shader_parameter("grass_a", Color(0.30, 0.42, 0.18)); gm.set_shader_parameter("grass_b", Color(0.58, 0.62, 0.26))
	g.material_override = gm; add_child(g)

func _tm(c: Color) -> StandardMaterial3D:
	return Foe._tm(c)

func _box(pos: Vector3, size: Vector3, m: Material, ry := 0.0) -> MeshInstance3D:
	var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size
	b.mesh = bm; b.material_override = m; add_child(b); b.position = pos; b.rotation.y = ry
	return b

func _house(pos: Vector3, ry: float, w: float, d: float, h: float, roof: Color) -> void:
	var root := Node3D.new(); add_child(root); root.position = pos; root.rotation.y = ry
	var wall := _tm(Color(0.93, 0.86, 0.72)); var wood := _tm(Color(0.40, 0.27, 0.20)); var rm := _tm(roof)
	var parts := [[Vector3(0, h * 0.5, 0), Vector3(w, h, d), wall],
		[Vector3(0, 0.25, 0), Vector3(w + 0.2, 0.5, d + 0.2), _tm(Color(0.50, 0.46, 0.44))],
		[Vector3(0, 1.0, d * 0.5 + 0.02), Vector3(1.0, 2.0, 0.08), wood],
		[Vector3(w * 0.3, h * 0.6, d * 0.5 + 0.02), Vector3(0.8, 0.7, 0.06), _tm(Color(0.36, 0.50, 0.70))]]
	for p in parts:
		var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = p[1]; b.mesh = bm; b.material_override = p[2]
		root.add_child(b); b.position = p[0]
	for x in [-w * 0.5, w * 0.5]:   # 柱
		var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.22, h, 0.22); b.mesh = bm; b.material_override = wood
		root.add_child(b); b.position = Vector3(x, h * 0.5, d * 0.5)
	var r := MeshInstance3D.new(); var pr := PrismMesh.new(); pr.size = Vector3(w + 0.9, h * 0.75, d + 0.9)
	r.mesh = pr; r.material_override = rm; root.add_child(r); r.position = Vector3(0, h + h * 0.375, 0)

func _tree(pos: Vector3, s: float) -> void:
	var trunk := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.16 * s; c.bottom_radius = 0.24 * s; c.height = 1.6 * s
	trunk.mesh = c; trunk.material_override = _tm(Color(0.36, 0.25, 0.20)); add_child(trunk); trunk.position = pos + Vector3(0, 0.8 * s, 0)
	for k in 3:
		var l := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = (1.1 - k * 0.22) * s; sp.height = sp.radius * 1.7; sp.radial_segments = 10; sp.rings = 6
		l.mesh = sp; l.material_override = _tm(Color(0.26, 0.44, 0.22).lerp(Color(0.48, 0.62, 0.28), k * 0.4)); add_child(l)
		l.position = pos + Vector3(0.15 * k * s, (2.0 + k * 0.8) * s, -0.1 * k * s)

func _village() -> void:
	# 井戸
	var stone := _tm(Color(0.56, 0.52, 0.50))
	var w := MeshInstance3D.new(); var wc := CylinderMesh.new(); wc.top_radius = 0.9; wc.bottom_radius = 0.95; wc.height = 0.8; wc.radial_segments = 16
	w.mesh = wc; w.material_override = stone; add_child(w); w.position = Vector3(0, 0.4, 0)
	var wt := MeshInstance3D.new(); var wd := CylinderMesh.new(); wd.top_radius = 0.75; wd.bottom_radius = 0.75; wd.height = 0.02
	wt.mesh = wd; wt.material_override = _tm(Color(0.16, 0.24, 0.36)); add_child(wt); wt.position = Vector3(0, 0.79, 0)
	_box(Vector3(0, 1.9, 0), Vector3(2.2, 0.2, 0.6), _tm(Color(0.50, 0.20, 0.18)))
	_box(Vector3(-0.85, 1.0, 0), Vector3(0.14, 1.9, 0.14), _tm(Color(0.40, 0.27, 0.20)))
	_box(Vector3(0.85, 1.0, 0), Vector3(0.14, 1.9, 0.14), _tm(Color(0.40, 0.27, 0.20)))
	# 家
	var roofs := [Color(0.62, 0.16, 0.20), Color(0.22, 0.26, 0.48), Color(0.66, 0.40, 0.20), Color(0.30, 0.42, 0.30)]
	var spots := [[Vector3(-9, 0, -4), 0.5], [Vector3(-8, 0, 7), 2.2], [Vector3(9, 0, -5), -0.6], [Vector3(9.5, 0, 6), -2.0], [Vector3(-3, 0, -14), 0.0], [Vector3(6, 0, -13), -0.2]]
	for i in spots.size():
		obst.append([spots[i][0], 2.7])
		_house(spots[i][0], spots[i][1], 4.2, 3.6, 2.6 + (i % 2) * 0.4, roofs[i % roofs.size()])
	# 柵と木
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	for i in 22:
		var a := TAU * i / 22.0
		_tree(Vector3(cos(a), 0, sin(a)) * rng.randf_range(20, 26), rng.randf_range(0.9, 1.4))
	var wood := _tm(Color(0.45, 0.32, 0.24))
	for i in 10:
		_box(Vector3(-4 + i * 0.9, 0.45, 11), Vector3(0.12, 0.9, 0.12), wood)
	_box(Vector3(0.05, 0.7, 11), Vector3(9.2, 0.1, 0.08), wood)
	# 樽と荷車の箱(鍛冶屋の前)
	for p in [Vector3(-7.4, 0.4, 3.6), Vector3(-6.6, 0.4, 4.1)]:
		var b := MeshInstance3D.new(); var bc := CylinderMesh.new(); bc.top_radius = 0.35; bc.bottom_radius = 0.35; bc.height = 0.8; bc.radial_segments = 12
		b.mesh = bc; b.material_override = _tm(Color(0.52, 0.36, 0.24)); add_child(b); b.position = p
	_box(Vector3(5.6, 0.3, -1.6), Vector3(0.8, 0.6, 0.6), _tm(Color(0.60, 0.44, 0.28)), 0.4)

func _npc(d: Dictionary) -> void:
	var b := Body.new().setup(d.col[0], d.col[1])
	add_child(b)
	b.position = d.pos
	b.scale = Vector3.ONE * float(d.scale)
	b.rotation.y = atan2(-(0.0 - d.pos.x), -(6.0 - d.pos.z))
	var head := b.attach("Head"); var hips := b.attach("Hips")
	var hair := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.15; sp.height = 0.27
	hair.mesh = sp; add_child(hair); remove_child(hair); head.add_child(hair); hair.position = Vector3(0, 0.12, -0.02)
	var face := MeshInstance3D.new(); var fs := SphereMesh.new(); fs.radius = 0.118; fs.height = 0.25
	face.mesh = fs; face.material_override = _tm(Color(0.88, 0.66, 0.54)); head.add_child(face); face.position = Vector3(0, 0.07, 0.02)
	for ex in [-0.04, 0.04]:   # 目
		var e := MeshInstance3D.new(); var es := SphereMesh.new(); es.radius = 0.016; es.height = 0.04
		e.mesh = es; e.material_override = _tm(Color(0.12, 0.09, 0.10)); head.add_child(e); e.position = Vector3(ex, 0.08, 0.13)
	hair.material_override = _tm({"kid": Color(0.62, 0.32, 0.16), "smith": Color(0.20, 0.16, 0.14), "elder": Color(0.86, 0.86, 0.84)}[d.kind])
	if d.kind == "smith":   # 前掛け
		var ap := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.36, 0.7, 0.04); ap.mesh = bm
		ap.material_override = _tm(Color(0.34, 0.24, 0.18)); hips.add_child(ap); ap.position = Vector3(0, -0.12, 0.17)
	if d.kind == "elder":   # 長い衣
		var cone := CylinderMesh.new(); cone.top_radius = 0.2; cone.bottom_radius = 0.42; cone.height = 0.85; cone.radial_segments = 14
		var rb := MeshInstance3D.new(); rb.mesh = cone; rb.material_override = _tm(d.col[0]); hips.add_child(rb); rb.position = Vector3(0, -0.4, 0)
	if d.kind == "kid":   # 小さなスコップのトリガー(金色に光る)
		var t := MeshInstance3D.new(); var tb := BoxMesh.new(); tb.size = Vector3(0.08, 0.3, 0.03); t.mesh = tb
		var gm := StandardMaterial3D.new(); gm.albedo_color = Color(1, 0.8, 0.35); gm.emission_enabled = true; gm.emission = Color(1, 0.7, 0.25); gm.emission_energy_multiplier = 1.5
		t.material_override = gm; b.hand_r.add_child(t); t.position = Vector3(0, 0.12, 0.04)
	var l := Label3D.new(); l.text = d.name; l.font_size = 48; l.outline_size = 12; l.pixel_size = 0.008
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.position = Vector3(0, 2.2, 0)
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
	_name_l.text = l[0]; _text_l.text = l[1]
	_text_l.visible_ratio = 0.0
	var tw := create_tween(); tw.tween_property(_text_l, "visible_ratio", 1.0, 0.02 * l[1].length())

func _advance() -> void:
	if _text_l.visible_ratio < 1.0:
		_text_l.visible_ratio = 1.0; return
	_talk_i += 1
	if _talk_i >= _talk.size():
		_dlg.visible = false; _talk = []
		if _talk_cb.is_valid(): _talk_cb.call()
	else:
		_show_line()

# ---------- 毎フレーム
func _process(delta: float) -> void:
	_t += delta
	if _quit_at > 0 and _t >= _quit_at: get_tree().quit()
	if _shots.size() > 0 and _t >= _shots[0]:
		_shots.pop_front()
		DirAccess.make_dir_recursive_absolute("/tmp/hand_shots")
		get_viewport().get_texture().get_image().save_jpg("/tmp/hand_shots/v_%05.1f.jpg" % _t, 0.85)
	var near = _nearest()
	if _talk.size() > 0:
		if _pressed("attack") or _pressed("action") or (auto and fmod(_t, 1.2) < delta): _advance()
	elif not _busy:
		_move(delta, near)
		if near and (_pressed("attack") or (auto and near.b.position.distance_to(player.position) < 1.9)):
			_start_talk(near)
	_prompt.visible = near != null and _talk.is_empty() and not _busy
	if near: _prompt.position = near.b.position + Vector3(0, 2.6 * float(near.d.scale), 0)
	_camera(delta)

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
	if auto:   # まだ話していない人へ歩く(長老は最後)
		var goal = null
		for n in npcs:
			if not talked.has(n.d.id) and (not n.d.get("last", false) or talked.size() >= npcs.size() - 1):
				goal = n; break
		if goal:
			var to: Vector3 = goal.b.position - player.position; to.y = 0
			if to.length() > 1.6:
				var f := Vector3(sin(cam_yaw), 0, cos(cam_yaw))
				var r := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
				mv = Vector2(to.normalized().dot(r), to.normalized().dot(f))
	var f := Vector3(sin(cam_yaw), 0, cos(cam_yaw)); var r := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var dir := r * mv.x + f * mv.y
	if dir.length() > 0.05:
		var sp := 5.2 * minf(1.0, dir.length())
		var nxt := player.position + dir.normalized() * sp * delta
		for o in obst + npcs.map(func(n): return [n.b.position, 0.6]):
			var off: Vector3 = nxt - o[0]; off.y = 0
			if off.length() < o[1]: nxt = o[0] + (off.normalized() * o[1]).rotated(Vector3.UP, 0.06)
		nxt.y = 0
		if Vector2(nxt.x, nxt.z).length() > 17.0: nxt = nxt.normalized() * 17.0
		player.position = nxt
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * 10.0))

func _camera(delta: float) -> void:
	var look := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	cam_yaw -= look.x * delta * 2.4
	cam_pitch = clampf(cam_pitch - look.y * delta * 1.6, -0.8, 0.15)
	var pivot := player.position + Vector3(0, 1.35, 0)
	var dir := Vector3(sin(cam_yaw) * cos(cam_pitch), -sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch))
	var want := pivot + dir * 4.6
	if _rift_cam:   # 背中ごしに北の空の裂け目を見上げる
		want = player.position + Vector3(0.8, 1.1, 3.2)
		pivot = player.position + Vector3(0, 5.5, -6.0)
	elif _with != null and not _talk.is_empty():   # 二人を横から
		var nb: Vector3 = _with.b.position
		var mid := (player.position + nb) * 0.5 + Vector3(0, 1.35, 0)
		var ax := (nb - player.position); ax.y = 0; ax = ax.normalized()
		var side := ax.cross(Vector3.UP)
		if side.dot(cam.position - mid) < 0: side = -side
		want = mid + side * 3.4 - ax * 1.0 + Vector3(0, 0.25, 0)
		pivot = mid
	cam.position = cam.position.lerp(want, minf(1.0, delta * 5.0)) if _t > 0.2 else want
	cam.look_at(pivot)
	for n in npcs: n.b.get_child(n.b.get_child_count() - 1).visible = _talk.is_empty() and not _busy

func _start_talk(n) -> void:
	var b: Body = n.b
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
func _rift() -> void:
	_busy = true
	_say_hint("")
	_rift_cam = true; _with = null
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		_sky.set_shader_parameter("crack_k", k)
		_sky.set_shader_parameter("red_k", k)
		_sky.set_shader_parameter("top_col", Color(0.30, 0.48, 0.80).lerp(Color(0.07, 0.08, 0.22), k))
		_sky.set_shader_parameter("mid_col", Color(0.56, 0.68, 0.88).lerp(Color(0.30, 0.16, 0.34), k))
		_sky.set_shader_parameter("hor_col", Color(0.98, 0.86, 0.66).lerp(Color(0.95, 0.40, 0.30), k))
		_sky.set_shader_parameter("cloud_dark", Color(0.62, 0.66, 0.82).lerp(Color(0.30, 0.22, 0.42), k))
		_sun.light_color = Color(1.0, 0.95, 0.85).lerp(Color(0.95, 0.66, 0.70), k); _sun.light_energy = 1.0 - 0.3 * k
		_env.ambient_light_color = Color(0.72, 0.74, 0.86).lerp(Color(0.50, 0.44, 0.66), k)
		HitFeel.add_trauma(0.015 * k), 0.0, 1.0, 2.4)
	tw.tween_callback(func() -> void:
		talk([["長老", "裂け目じゃ……！ 皆、家の中へ！"], ["ミナ", "レン兄ちゃん……！ 空から、何か来る！"], ["レン", "ミナ、こっちだ！ 俺の後ろに！"]], func() -> void: to_battle.emit()))
