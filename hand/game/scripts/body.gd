# マネキン(Quaternius UAL, CC0)の体。レン・人型の敵・仲間の霊に使う。前方は -Z
class_name Body
extends Node3D

const CLIPS := {
	"idle": "ual1/Idle", "run": "ual1/Jog_Fwd", "sprint": "ual1/Sprint", "walk": "ual1/Walk",
	"jab": "ual1/Punch_Jab", "cross": "ual1/Punch_Cross", "hook": "ual2/Melee_Hook",
	"sw_a": "ual2/Sword_Regular_A", "sw_b": "ual2/Sword_Regular_B", "sw_c": "ual2/Sword_Regular_C", "sw_big": "ual1/Sword_Attack",
	"cast": "ual1/Spell_Simple_Shoot", "cast_hold": "ual1/Spell_Simple_Idle", "shoot": "ual1/Pistol_Shoot", "aim": "ual1/Pistol_Idle",
	"shield": "ual2/Shield_OneShot", "shield_hold": "ual2/Idle_Shield", "bash": "ual2/Shield_Dash_RM",
	"roll": "ual1/Roll", "hurt": "ual1/Hit_Chest", "knock": "ual2/Hit_Knockback", "die": "ual1/Death01",
	"yes": "ual2/Yes", "throw": "ual2/OverhandThrow", "block": "ual2/Sword_Block",
}
# クリップの使う区間 [開始, 終了]（秒）
const SEG := {
	"ual1/Punch_Jab": [0.1, 0.62], "ual1/Punch_Cross": [0.2, 0.8], "ual2/Melee_Hook": [0.0, 0.5],
	"ual2/Sword_Regular_A": [0.0, 0.43], "ual2/Sword_Regular_B": [0.0, 0.53], "ual2/Sword_Regular_C": [0.4, 1.05],
	"ual1/Sword_Attack": [0.2, 1.0], "ual1/Spell_Simple_Shoot": [0.0, 0.55], "ual1/Pistol_Shoot": [0.0, 0.45],
	"ual1/Roll": [0.0, 1.1], "ual2/Shield_OneShot": [0.0, 0.7], "ual2/OverhandThrow": [0.2, 1.0],
}
static var _libs := {}
# 剣の連続技は、根元の骨が最大1.7m前へ進む。位置はゲーム側で動かすので、絵だけが先へ飛ばないように止める
static var _rooted := false
static func _hold_root(lib: AnimationLibrary) -> void:
	if _rooted: return
	_rooted = true
	for n in lib.get_animation_list():
		if not String(n).begins_with("Sword_Regular"): continue
		var a := lib.get_animation(n)
		for t in a.get_track_count():
			if a.track_get_type(t) != Animation.TYPE_POSITION_3D or not String(a.track_get_path(t)).ends_with(":Root"): continue
			var p0: Vector3 = a.track_get_key_value(t, 0)
			for k in a.track_get_key_count(t):
				var v: Vector3 = a.track_get_key_value(t, k); a.track_set_key_value(t, k, Vector3(p0.x, v.y, p0.z))
static var _mats := {}

var ap: AnimationPlayer
var sk: Skeleton3D
var mesh: MeshInstance3D
var clip := ""
var hand_r: BoneAttachment3D
var hand_l: BoneAttachment3D
var _seg_end := -1.0
var _loop := true

var hum: Humanoid
var ghost_mats: Array = []   # 仲間の霊の材質
var fade := 1.0

func set_fade(k: float) -> void:
	if absf(k - fade) < 0.004: return
	fade = k
	for m: ShaderMaterial in ghost_mats: m.set_shader_parameter("fade", k)

# 作り込んだモデル(バベルのレンを流用)。動きは同じUALクリップ
func setup_model(char_id: String) -> Body:
	hum = Humanoid.new()
	add_child(hum)
	hum.setup(char_id)
	hum.external_anim = true
	for w in [hum.weapon, hum.weapon_l]:
		if w:
			w.visible = false
	ap = hum.ap
	if ap.has_animation_library("ual2"): _hold_root(ap.get_animation_library("ual2"))
	sk = hum.vrm.find_children("*", "Skeleton3D", true, false)[0]
	hand_r = _attach("RightHand")
	hand_l = _attach("LeftHand")
	atk = AtkMod.new(); sk.add_child(atk); sk.move_child(atk, hum._look.get_index() + 1)   # 布のゆれより先に効かせる
	play("idle")
	return self

func flash(c := Color(1, 1, 1)) -> void:
	if hum:
		hum.hit_flash(c)

func setup(main: Color, sub: Color, ghost := false) -> Body:
	var src: Node3D = load("res://assets/anim/ual1.glb").instantiate()
	add_child(src)
	src.rotation.y = PI   # モデルは +Z を向いている
	ap = src.find_child("AnimationPlayer", true, false)
	sk = src.find_children("*", "Skeleton3D", true, false)[0]
	if not _libs.has("ual2"):
		var s2: Node = load("res://assets/anim/ual2.glb").instantiate()
		_libs["ual2"] = (s2.find_child("AnimationPlayer", true, false) as AnimationPlayer).get_animation_library("")
		s2.free()
	if not ap.has_animation_library("ual1"):
		var own := ap.get_animation_library("")
		ap.remove_animation_library("")
		ap.add_animation_library("ual1", own)
	_hold_root(_libs["ual2"])
	ap.add_animation_library("ual2", _libs["ual2"])
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		mesh = mi
		mi.material_override = _mat(main, sub, ghost)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if ghost else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	hand_r = _attach("RightHand")
	hand_l = _attach("LeftHand")
	play("idle")
	return self

func attach(bone: String) -> BoneAttachment3D:
	return _attach(bone)

func _attach(bone: String) -> BoneAttachment3D:
	var b := BoneAttachment3D.new()
	sk.add_child(b)
	var n := bone
	if sk.find_bone(n) < 0:
		for i in sk.get_bone_count():
			if sk.get_bone_name(i).to_lower().contains(bone.to_lower().replace("hand", "")) and sk.get_bone_name(i).to_lower().contains("hand"):
				n = sk.get_bone_name(i); break
	b.bone_name = n
	return b

static func _mat(main: Color, sub: Color, ghost: bool) -> ShaderMaterial:
	var key := "%s%s%s" % [main.to_html(), sub.to_html(), ghost]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/hand_body.gdshader")
	m.set_shader_parameter("main", main)
	m.set_shader_parameter("sub", sub)
	m.set_shader_parameter("ghost", 1.0 if ghost else 0.0)
	if not ghost:
		var o := ShaderMaterial.new()
		o.shader = preload("res://shaders/hand_ink.gdshader")
		m.next_pass = o
	_mats[key] = m
	return m

# ---------- 技の動き（moves.gd）。止め絵の間も進んだ時間は、あとで少し速く動いて追いつく
var atk: AtkMod
var _mo: Dictionary = {}
var _mt := 0.0
var _mk := 1.0          # 進む速さ
var _mi := -1           # いまの区間
var _debt := 0.0
var _stop := false
var _ex := {"yaw": 0.0, "lean": 0.0, "side": 0.0, "y": 0.0, "z": 0.0, "spin": 0.0, "tip": 0.0, "low": 0.0, "wide": 0.0}
func motion(m: String, dur: float) -> void:
	_mo = Moves.T[m]; _mt = 0.0; _mk = Moves.length(m) / dur; _mi = -1; _debt = 0.0; _seg_end = -1.0; clip = "@" + m
	_ex.spin = wrapf(_ex.spin, -180.0, 180.0)
	_motion_tick(0.0001)

func _motion_tick(d: float) -> void:
	if _mo.is_empty():   # 終わったら、体のひねりを元へ戻す
		var k := exp(-d * 16.0)
		for c in _ex: _ex[c] = wrapf(_ex[c], -180.0, 180.0) * k if c == "spin" else _ex[c] * k
		for s in atk.arms: atk.arms[s][0] *= k
	else:
		if _stop: _debt += d; ap.speed_scale = 0.02; return
		var ad := d
		if _debt > 0.0: var pay := minf(_debt, d * 0.8); _debt -= pay; ad += pay
		_mt += ad * _mk
		var segs: Array = _mo.seg; var i := 0
		while i < segs.size() - 1 and _mt >= segs[i][1]: i += 1
		var g: Array = segs[i]
		if i != _mi:
			if _mi < 0 or segs[_mi][2] != g[2]: ap.play(g[2], 0.06); ap.seek(g[3], true)
			_mi = i
		var u := pow(clampf((_mt - g[0]) / (g[1] - g[0]), 0.0, 1.0), float(g[5]))
		if ap.current_animation != "": ap.speed_scale = clampf((lerpf(g[3], g[4], u) - ap.current_animation_position) / maxf(d, 0.004), -9.0, 9.0)
		for c in _ex:
			var v := Moves.ch(_mo, c, _mt)
			_ex[c] = v if c == "spin" else lerpf(_ex[c], v, 1.0 - exp(-d * 60.0))
		atk.arms.Right = Moves.arm(_mo, "r", _mt); atk.arms.Left = Moves.arm(_mo, "l", _mt)
	atk.yaw = _ex.yaw; atk.lean = _ex.lean; atk.side = _ex.side; atk.low = _ex.low; atk.wide = _ex.wide
	hum.position = Vector3(0, _ex.y, -_ex.z); hum.rotation = Vector3(deg_to_rad(-_ex.tip), deg_to_rad(_ex.spin), 0)

func play(name: String, speed := 1.0, blend := 0.08) -> float:
	_mo = {}
	var c: String = CLIPS.get(name, name)
	if not ap.has_animation(c):
		return 0.0
	var a := ap.get_animation(c)
	var seg: Array = SEG.get(c, [0.0, a.length])
	_loop = a.loop_mode != Animation.LOOP_NONE
	if c == clip and _loop:
		ap.speed_scale = speed
		return 0.0
	clip = c
	ap.play(c, blend, 1.0)
	ap.speed_scale = speed
	ap.seek(seg[0], true)
	_seg_end = -1.0 if _loop else seg[1]
	return (seg[1] - seg[0]) / speed

# クリップの a秒からb秒までを dur 秒かけて動かし、そこで止める(大技のため、構えと振りを別の速さにする)
func span(c: String, a: float, b: float, dur: float, blend := 0.12) -> void:
	_mo = {}; clip = c; _loop = false
	ap.play(c, blend, 1.0); ap.speed_scale = (b - a) / dur
	ap.seek(a, true); _seg_end = b

func _process(_d: float) -> void:
	if atk and (not _mo.is_empty() or absf(_ex.yaw) + absf(_ex.lean) + absf(_ex.y) + absf(_ex.spin) + absf(_ex.z) + absf(_ex.side) + _ex.low + _ex.wide + atk.arms.Right[0] + atk.arms.Left[0] > 0.001): _motion_tick(_d)
	if _seg_end > 0.0 and ap.current_animation_position >= _seg_end:
		ap.pause()
		_seg_end = -1.0

func set_hitstop(on: bool) -> void:
	if on and not _stop and _mo.is_empty(): _sp0 = ap.speed_scale
	if on or _mo.is_empty(): ap.speed_scale = 0.02 if on else _sp0   # 止める前の速さへ戻す
	_stop = on
var _sp0 := 1.0

# 仲間の霊の持ち物と目印（髪・帽子・武器）。半透明の光で描く
static func ghost_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.albedo_color = Color(c.r, c.g, c.b, 0.28)
	return m

func ghost_dress(who: String, c: Color) -> void:
	var m := ghost_mat(c)
	var head := attach("Head"); var hips := attach("Hips"); var chest := attach("Chest")
	var cone := func(r: float, h: float) -> CylinderMesh:
		var cm := CylinderMesh.new(); cm.top_radius = 0.0; cm.bottom_radius = r; cm.height = h; cm.radial_segments = 10; return cm
	var add := func(par: Node3D, mesh: Mesh, pos: Vector3, rot := Vector3.ZERO, sc := Vector3.ONE) -> void:
		var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		par.add_child(mi); mi.position = pos; mi.rotation_degrees = rot; mi.scale = sc
	match who:
		"raiga":   # 逆立つ赤い髪と、ひびの入った大剣
			for i in 5:
				add.call(head, cone.call(0.05, 0.22), Vector3((i - 2) * 0.05, 0.22, -0.02 - absf(i - 2) * 0.02), Vector3(-25 - absf(i - 2) * 8, 0, (i - 2) * -14))
			var b := BoxMesh.new(); b.size = Vector3(0.09, 1.2, 0.02)
			add.call(hand_r, b, Vector3(0, 0.55, 0.05))
		"lilica":   # とんがり帽子と本
			add.call(head, cone.call(0.16, 0.38), Vector3(0, 0.3, -0.03), Vector3(-14, 0, 0))
			var br := CylinderMesh.new(); br.top_radius = 0.3; br.bottom_radius = 0.3; br.height = 0.02; br.radial_segments = 16
			add.call(head, br, Vector3(0, 0.13, 0))
			var bk := BoxMesh.new(); bk.size = Vector3(0.26, 0.05, 0.2)
			add.call(hand_l, bk, Vector3(0, 0.08, 0.06))
		"bram":   # 大盾と肩当て
			var sh := BoxMesh.new(); sh.size = Vector3(0.08, 1.0, 0.6)
			add.call(hand_l, sh, Vector3(0.02, 0.1, 0.05))
			var sp := SphereMesh.new(); sp.radius = 0.14; sp.height = 0.24
			add.call(chest, sp, Vector3(0.24, 0.2, 0)); add.call(chest, sp, Vector3(-0.24, 0.2, 0))
		"sierra":   # 白衣の裾、まとめ髪、銃
			var coat := CylinderMesh.new(); coat.top_radius = 0.2; coat.bottom_radius = 0.38; coat.height = 0.75; coat.radial_segments = 12
			add.call(hips, coat, Vector3(0, -0.36, 0))
			var tail := SphereMesh.new(); tail.radius = 0.07; tail.height = 0.3
			add.call(head, tail, Vector3(0, 0.06, -0.14), Vector3(30, 0, 0))
			var gb := BoxMesh.new(); gb.size = Vector3(0.05, 0.12, 0.25)
			add.call(hand_r, gb, Vector3(0, 0.05, 0.08))
