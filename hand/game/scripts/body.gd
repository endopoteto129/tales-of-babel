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
	sk = hum.vrm.find_children("*", "Skeleton3D", true, false)[0]
	hand_r = _attach("RightHand")
	hand_l = _attach("LeftHand")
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

func play(name: String, speed := 1.0, blend := 0.08) -> float:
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

func _process(_d: float) -> void:
	if _seg_end > 0.0 and ap.current_animation_position >= _seg_end:
		ap.pause()
		_seg_end = -1.0

func set_hitstop(on: bool) -> void:
	ap.speed_scale = 0.02 if on else 1.0
