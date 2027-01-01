# 8頭身に近いヒト型の仮モデル。関節（肩・肘・股・膝）つきの骨組みを基本形状で組み、
# 手続きアニメで動かす。足元が原点、前方は -Z。身長はおよそ 1.75m。
class_name Humanoid
extends Node3D

const LOOKS := {
	"ren": {"skin": Color(1.0, 0.85, 0.75), "hair": Color(0.17, 0.15, 0.22), "top": Color(0.72, 0.13, 0.17),
		"inner": Color(0.16, 0.16, 0.22), "pants": Color(0.14, 0.14, 0.2), "boots": Color(0.2, 0.15, 0.13),
		"trim": Color(0.8, 0.68, 0.44), "eye": Color(0.6, 0.15, 0.15), "hair_style": "short_spiky",
		"coat": "long", "weapon": "sword", "build": 1.0, "height": 1.0},
	"angie": {"skin": Color(1.0, 0.87, 0.8), "hair": Color(0.9, 0.38, 0.6), "top": Color(0.5, 0.26, 0.7),
		"inner": Color(0.95, 0.85, 0.95), "pants": Color(0.25, 0.15, 0.35), "boots": Color(0.35, 0.2, 0.4),
		"trim": Color(0.95, 0.8, 0.4), "eye": Color(0.5, 0.2, 0.7), "hair_style": "long",
		"coat": "robe", "weapon": "rod", "build": 0.86, "height": 0.94, "hat": true},
	"sona": {"skin": Color(0.98, 0.84, 0.74), "hair": Color(0.32, 0.33, 0.38), "top": Color(0.2, 0.48, 0.52),
		"inner": Color(0.9, 0.93, 0.92), "pants": Color(0.2, 0.22, 0.26), "boots": Color(0.15, 0.15, 0.18),
		"trim": Color(0.8, 0.85, 0.85), "eye": Color(0.2, 0.45, 0.5), "hair_style": "bob",
		"coat": "short", "weapon": "gun", "build": 0.88, "height": 0.96},
	"john": {"skin": Color(0.9, 0.72, 0.58), "hair": Color(0.88, 0.76, 0.5), "top": Color(0.62, 0.38, 0.18),
		"inner": Color(0.25, 0.2, 0.18), "pants": Color(0.28, 0.24, 0.2), "boots": Color(0.2, 0.15, 0.12),
		"trim": Color(0.75, 0.75, 0.8), "eye": Color(0.3, 0.5, 0.3), "hair_style": "swept",
		"coat": "vest", "weapon": "fists", "build": 1.22, "height": 1.07},
	"nine": {"skin": Color(1.0, 0.88, 0.78), "hair": Color(0.98, 0.82, 0.5), "top": Color(1.0, 0.6, 0.28),
		"inner": Color(1.0, 0.96, 0.86), "pants": Color(1.0, 0.96, 0.86), "boots": Color(0.75, 0.42, 0.26),
		"trim": Color(1.0, 0.96, 0.86), "eye": Color(0.25, 0.55, 0.85), "hair_style": "twin",
		"coat": "dress", "weapon": "", "build": 0.8, "height": 0.75},
}

var look: Dictionary
var id := ""
var anim := "idle"
var anim_t := 0.0
var anim_len := 0.0
var t := 0.0
var run := 0.0          # 0..1 走りの強さ
var flash := 0.0
var stance := false     # 戦闘の構え

var pelvis: Node3D
var spine: Node3D
var chest: Node3D
var neck: Node3D
var j := {}             # 関節名 -> Node3D
var weapon: Node3D
var weapon_l: Node3D
var skirt: Node3D
var _mats: Array = []
var _hip_y := 1.0

# 本番モデル（VRoid製VRM）。無いキャラは従来のコード製モデル
const VRMS := {"ren": "res://assets/models/ren.vrm", "angie": "res://assets/models/angie.vrm", "sona": "res://assets/models/sona.vrm", "john": "res://assets/models/john.vrm", "nine": "res://assets/models/nine.vrm"}
# 設定画から直接作ったモデル（art_src/models/<id>56/rig.py で書き出し）。あればVRMより優先。--vroid で旧版に戻して比べられる
const ALIAS := {"raiga": "ren", "lilica": "angie", "bram": "john", "sierra": "sona", "oldo": "john", "elder": "john", "mina": "sona"}
const HAIR_RIM := {"lilica": Vector3(0.30, 0.16, 0.30), "ren": Vector3(0.26, 0.11, 0.07), "bram": Vector3(0.62, 0.58, 0.62), "sierra": Vector3(1.0, 0.92, 0.8), "elder": Vector3(0.95, 0.9, 0.95), "oldo": Vector3(0.3, 0.22, 0.2), "mina": Vector3(1.0, 0.62, 0.36)}
const RIGGED := {"ren": "res://assets/models/ren56", "raiga": "res://assets/models/raiga56", "lilica": "res://assets/models/lilica56", "bram": "res://assets/models/bram56", "sierra": "res://assets/models/sierra56", "oldo": "res://assets/models/oldo56", "elder": "res://assets/models/elder56", "mina": "res://assets/models/mina56", "sona": "res://assets/models/sona56", "angie": "res://assets/models/angie56",
	"john": "res://assets/models/john56", "nine": "res://assets/models/nine56"}
# ゲーム側の動き名 -> モーション集のクリップ（Quaternius Universal Animation Library, CC0）
const CLIPS := {
	"atk1": "ual2/Sword_Regular_A", "atk2": "ual2/Sword_Regular_B", "atk3": "ual2/Sword_Regular_C", "atk4": "ual1/Sword_Attack",
	"wave": "ual2/Sword_Regular_Combo", "multi": "ual2/Sword_Regular_Combo", "rise": "ual1/Sword_Attack", "upper": "ual2/Sword_Regular_C",
	"kick": "ual2/Melee_Hook", "cast": "ual1/Spell_Simple_Idle", "release": "ual1/Spell_Simple_Shoot", "burst": "ual1/Spell_Simple_Shoot",
	"shoot": "ual1/Pistol_Shoot", "dodge": "ual1/Roll", "hurt": "ual1/Hit_Chest", "down": "ual1/Death01",
	"victory": "ual2/Yes", "cheer": "ual2/Yes", "guard": "ual2/Idle_Shield", "dash": "ual1/Sprint",
	"nod": "ual2/Yes", "no": "ual2/Idle_No", "arms": "ual2/Idle_FoldArms", "kneel": "ual1/Fixing_Kneeling", "crouch": "ual1/Crouch_Idle",
	"interact": "ual1/Interact", "call": "ual2/Idle_Rail_Call", "walk": "ual1/Walk", "stand": "ual1/Idle",
	"sit": "ual1/Sitting_Idle", "sit_talk": "ual1/Sitting_Talking", "talk": "ual1/Idle_Talking",
}
# 服の下から肌が突き抜けるキャラ用：体テクスチャのUV矩形(0〜1)を透明にして肌ポリゴンを消す
const HIDE_SKIN := {
	"sona": [Rect2(0.0, 0.51, 0.24, 0.49), Rect2(0.76, 0.51, 0.24, 0.49), Rect2(0.3, 0.55, 0.4, 0.24)],
}
const EYE_V := {"ren": 0.506, "raiga": 0.506, "nine": 0.5375, "sona": 0.525, "angie": 0.519, "john": 0.45}   # 顔の絵の中の、目の高さ
const IRIS_AT := {"ren": Vector4(41.0, 99.6, 10.0, 11.6), "raiga": Vector4(41.0, 99.6, 10.0, 11.6), "sona": Vector4(40.5, 90.0, 11.6, 14.4), "angie": Vector4(40.0, 93.8, 11.0, 12.8), "john": Vector4(36.5, 119.4, 8.6, 9.6)}   # 瞳の中心と半径（頭の絵の単位。art_src の KIT と同じ値）
static var _skin_cache := {}
# 武器の3Dモデル(CC0)。axis=モデル内で柄→切っ先(銃口)の向き、side=モデル内で刃の背→刃(銃の上→グリップ)の向き
# 武器ノードの座標系は 切っ先=-Y・柄=原点 なので、そこへ合わせて縮尺と向きを決める
const WEAPON_MODELS := {
	"sword": {"path": "res://assets/weapons/sword56.glb", "axis": Vector3(0, 1, 0), "side": Vector3(1, 0, 0)},
	"rod": {"path": "res://assets/weapons/rod56.glb", "axis": Vector3(0, 1, 0), "side": Vector3(1, 0, 0)},
	"gun": {"path": "res://assets/weapons/gun56.glb", "axis": Vector3(1, 0, 0), "side": Vector3(0, -1, 0)},
}
# 動きの使う区間 [開始秒, 終了秒]。構えや戻りが長い動きは、当たる瞬間がゲームの当たり判定と合うよう切り出す
const CLIP_SEG := {
	"ual1/Punch_Jab": [0.15, 0.7], "ual1/Punch_Cross": [0.3, 0.8], "ual2/Melee_Hook": [0.0, 0.47],
	"ual1/Sword_Attack": [0.3, 1.2], "ual2/Sword_Regular_C": [0.0, 1.1], "ual2/Sword_Regular_A": [0.0, 0.43],
	"ual2/Sword_Regular_B": [0.0, 0.53], "ual1/Spell_Simple_Shoot": [0.0, 0.5], "ual1/Pistol_Shoot": [0.0, 0.45], "toba/dual_shoot": [0.0, 0.45],
	"ual1/Roll": [0.0, 1.2],
}
# 1発の攻撃の区間 [振りかぶりの始まり, 当たる瞬間, 振り終わり]（クリップの秒）。
# ゲーム側の当たる時刻に「当たる瞬間」が来るよう、前後を別々の速さで回す
const STRIKE := {
	"ual2/Sword_Regular_A": [0.08, 0.255, 0.43], "ual2/Sword_Regular_B": [0.12, 0.26, 0.53],
	"ual2/Sword_Regular_C": [0.50, 0.665, 1.0], "ual1/Sword_Attack": [0.24, 0.435, 0.78],
	"ual1/Punch_Jab": [0.11, 0.205, 0.62], "ual1/Punch_Cross": [0.15, 0.265, 0.8], "ual2/Melee_Hook": [0.06, 0.28, 0.47],
}
# 刃が速く動く区間（クリップの秒）。斬撃の光は、この間の刃の通り道をそのまま面にする
const TRAIL := {
	"ual2/Sword_Regular_A": [0.185, 0.33], "ual2/Sword_Regular_B": [0.20, 0.335],
	"ual2/Sword_Regular_C": [0.60, 0.74], "ual1/Sword_Attack": [0.375, 0.50],
}
static var _trails := {}
static var _libs := {}
static var WEAPON_POS := Vector3(0.07, -0.015, 0.0)   # 骨格空間：指の方向へ7cm、少し下
static var WEAPON_ROT := Vector3.ZERO
var vrm: Node3D
var ap: AnimationPlayer
var _clip := ""
var anim_hit := -1.0      # 当たる時刻（秒）。攻撃で指定すると、武器が届く瞬間をここへ合わせる
var rigged := false
var expr := ""            # 会話やイベントで表情を固定する時に入れる（EXPRの名前）
const EXPR := {"normal": 0, "blink": 1, "angry": 2, "hurt": 3, "smile": 4, "talk": 5, "surprise": 6, "smirk": 7, "shout": 8, "cry": 9, "shout_r": 10, "shout_l": 11, "chant": 12}   # shout_r / shout_l=設定画の叫び顔の口。本人の右前 / 左前から撮るカット専用
var _face_mi: MeshInstance3D
var face3d: Face3D   # 土台のある顔（ある人物だけ）
var _look: SkeletonModifier3D
var look_target = null    # 演技：見る相手（Humanoid / Node3D / Vector3）。null で前を向く
var speaking := 0.0       # 演技：0より大きい間、口を動かす。1=ふつう、2=大声
var _mouth_t := 0.0
var _mouth := -1
var _dart := Vector2.ZERO
var _dart_t := 0.0
var _cloth: SpringBoneSimulator3D
var _carry: SkeletonModifier3D
var _short_skirt := false
var _hair_wall: SpringBoneCollisionPlane3D
var _lap_k := {}
var _hair_lean := 0.0
var _blink := 2.0
var _face_now := 0
var _last_pos := Vector3.INF
static var force_vroid := false   # 見比べ用
var _overlay: ShaderMaterial


func setup(char_id: String) -> Humanoid:
	id = char_id
	look = LOOKS.get(char_id, LOOKS["ren"])
	_build()
	rigged = RIGGED.has(char_id) and ResourceLoader.exists(RIGGED[char_id] + ".glb") and not force_vroid and not OS.get_cmdline_user_args().has("--vroid")
	if rigged or (VRMS.has(char_id) and ResourceLoader.exists(VRMS[char_id])):
		_use_vrm(char_id)
		return self
	scale = Vector3.ONE * float(look.height)
	return self

# コンセプトアートの色に塗り替えた服・髪のテクスチャ（art_src/tools/vrm_recolor.py で作成）
const RECOLOR := {
	"ren": ["N00_007_01_Tops_01_CLOTH_01", "N00_001_02_Bottoms_01_CLOTH", "N00_000_Hair_00_HAIR"],
	"john": ["N00_007_01_Tops_01_CLOTH_01", "N00_007_01_Tops_01_CLOTH_02"],
	"sona": ["N00_000_Hair_00_HAIR", "N00_007_03_Tops_01_CLOTH_01", "N00_007_03_Tops_01_CLOTH_02", "N00_007_03_Tops_01_CLOTH_03", "N00_007_03_Tops_01_CLOTH_04", "N00_007_03_Tops_01_CLOTH_05"],
}
static var _recolor_cache := {}

func _recolor(char_id: String) -> void:
	for mi in vrm.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as ShaderMaterial
			if m == null:
				continue
			for key in RECOLOR[char_id]:
				if not m.resource_name.begins_with(key):
					continue
				var ck: String = char_id + "/" + key
				if not _recolor_cache.has(ck):
					var path := "res://assets/models/recolor/%s/%s.png" % [char_id, key]
					if not ResourceLoader.exists(path):
						continue
					var tex: Texture2D = load(path)
					var m2 := m.duplicate() as ShaderMaterial
					m2.set_shader_parameter("_MainTex", tex)
					if m2.get_shader_parameter("_ShadeTexture") != null:
						m2.set_shader_parameter("_ShadeTexture", tex)
					_recolor_cache[ck] = m2
				(mi as MeshInstance3D).set_surface_override_material(i, _recolor_cache[ck])

# トンマナ表の「影」「輪郭」に合わせたセルの見え方。VRoidの初期値は影がほぼ出ない（ShadeShift -0.6、グラデ）ので、
# 影をくっきり2段に切り、影色は青紫寄りに、逆光の縁に暖色の光を入れ、輪郭は焦げ茶で少し太くする
const CEL := {"cloth": {"shift": -0.1, "toony": 0.97, "shade": Color(0.52, 0.52, 0.8), "rim": 0.24, "ol": 1.45}, "hair": {"shift": -0.06, "toony": 0.97, "shade": Color(0.52, 0.5, 0.78), "rim": 0.12, "ol": 1.3}, "skin": {"shift": -0.34, "toony": 0.94, "shade": Color(0.9, 0.7, 0.74), "rim": 0.16, "ol": 1.05}}   # 画風C：影は紺寄り・2段をくっきり・線を太めに
static var _cel_cache := {}

func _cel_kind(n: String) -> String:
	if "_EYE" in n or "FaceMouth" in n or "FaceBrow" in n or "FaceEyeline" in n or "FaceEyelash" in n:
		return ""
	if "_HAIR" in n:
		return "hair"
	if "_SKIN" in n:
		return "skin"
	if "CLOTH" in n or "Accessory" in n:
		return "cloth"
	return ""

func _cel_set(m: ShaderMaterial, c: Dictionary) -> void:
	var main = m.get_shader_parameter("_MainTex")
	if main != null:
		# 影色は「明るい色×影の色合い」で決める（モデルごとのばらつきをなくす）
		m.set_shader_parameter("_ShadeTexture", main)
	m.set_shader_parameter("_ShadeColor", c.shade)
	m.set_shader_parameter("_ShadeShift", c.shift)
	m.set_shader_parameter("_ShadeToony", c.toony)
	m.set_shader_parameter("_RimColor", Color(1.0, 0.8, 0.58) * c.rim)
	m.set_shader_parameter("_RimFresnelPower", 9.0)
	m.set_shader_parameter("_RimLift", 0.0)
	m.set_shader_parameter("_RimLightingMix", 1.0)
	m.set_shader_parameter("_IndirectLightIntensity", 0.22)
	m.set_shader_parameter("_OutlineColorMode", 1.0)
	m.set_shader_parameter("_OutlineColor", Color(0.16, 0.09, 0.12))
	m.set_shader_parameter("_OutlineLightingMix", 0.6)
	var w = m.get_shader_parameter("_OutlineWidth")
	if w != null:
		m.set_shader_parameter("_OutlineWidth", float(w) * c.ol)

func _cel_look(char_id: String) -> void:
	for mi in vrm.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var m := (mi as MeshInstance3D).get_surface_override_material(i) as ShaderMaterial
			if m == null:
				m = mesh.surface_get_material(i) as ShaderMaterial
			if m == null:
				continue
			var kind := _cel_kind(m.resource_name)
			if kind == "":
				continue
			var ck := "%s/%d" % [char_id, m.get_instance_id()]
			if not _cel_cache.has(ck):
				var m2 := m.duplicate() as ShaderMaterial
				_cel_set(m2, CEL[kind])
				if m2.next_pass is ShaderMaterial:
					var op := (m2.next_pass as ShaderMaterial).duplicate() as ShaderMaterial
					_cel_set(op, CEL[kind])
					m2.next_pass = op
				_cel_cache[ck] = m2
			(mi as MeshInstance3D).set_surface_override_material(i, _cel_cache[ck])

func _use_vrm(char_id: String) -> void:
	# コード製の体は隠し、関節（ピボット）と武器だけ残す。武器はVRMの手の骨に付け替える
	for mi in find_children("*", "MeshInstance3D", true, false):
		var keep := false
		for w in [weapon, weapon_l]:
			if w and w.is_ancestor_of(mi):
				keep = true
		if not keep:
			mi.queue_free()
	vrm = (load(RIGGED[char_id] + ".glb" if rigged else VRMS[char_id]) as PackedScene).instantiate()
	add_child(vrm)
	vrm.rotation_degrees.y = 180.0   # VRMは+Z向き、ゲームは-Z向き
	if rigged:
		_setup_rigged(char_id)
	else:
		if HIDE_SKIN.has(char_id):
			_hide_skin(char_id)
		if RECOLOR.has(char_id):
			_recolor(char_id)
		_cel_look(char_id)
	var sk: Skeleton3D = vrm.find_children("*", "Skeleton3D", true, false)[0]
	for side in [["RightHand", weapon], ["LeftHand", weapon_l]]:
		if side[1] == null:
			continue
		var ba := BoneAttachment3D.new()
		ba.bone_name = side[0]
		sk.add_child(ba)
		var w: Node3D = side[1]
		w.get_parent().remove_child(w)
		ba.add_child(w)
		# 休止姿勢（Tポーズ・手のひら下）で刃が体の前方を向き、拳の中に柄が来るように合わせる
		var bi := sk.find_bone(side[0])
		var B := sk.get_bone_global_rest(bi).basis.orthonormalized()
		var D := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
		var sx := -1.0 if side[0] == "RightHand" else 1.0
		if look.weapon == "gun":   # 銃口は指の向き、グリップは小指の側
			D = Basis(Vector3(0, -sx, 0), Vector3(-sx, 0, 0), Vector3(0, 0, -1))
		w.transform = Transform3D(B.inverse() * D * Basis.from_euler(WEAPON_ROT * PI / 180.0), B.inverse() * (WEAPON_POS * Vector3(sx, 1, 1)))
	if WEAPON_MODELS.has(look.weapon):
		for w in [weapon, weapon_l]:
			if w:
				_model_weapon(w, WEAPON_MODELS[look.weapon])
	ap = AnimationPlayer.new()
	vrm.add_child(ap)
	ap.root_node = ap.get_path_to(vrm)
	for lib in ["ual1", "ual2"]:
		if not _libs.has(lib):
			var src: Node = (load("res://assets/anim/%s.glb" % lib) as PackedScene).instantiate()
			_libs[lib] = (src.get_node("AnimationPlayer") as AnimationPlayer).get_animation_library("")
			src.free()
		ap.add_animation_library(lib, _libs[lib])
	if rigged and look.weapon == "gun":
		if not _libs.has("toba"):
			var al := AnimationLibrary.new()
			al.add_animation("dual_shoot", _dual_shoot(vrm.find_children("*", "Skeleton3D", true, false)[0]))
			_libs["toba"] = al
		ap.add_animation_library("toba", _libs["toba"])
	_overlay = ShaderMaterial.new()
	_overlay.shader = preload("res://shaders/flash_overlay.gdshader")
	for mi in vrm.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = _overlay
	_mats.append(_overlay)
	if not rigged:
		_tune_mtoon()

# 直接作ったモデル：1枚のアトラス＋専用トゥーン。コートの裾とケープは揺れ骨（足に当たって避ける）
static var _rig_mats := {}
func _setup_rigged(char_id: String) -> void:
	var _rpath: String = RIGGED[char_id]
	var real_id := char_id
	char_id = ALIAS.get(char_id, char_id)   # ハンドの仲間はバベルの人物の形を借りるので、調整値もその人物のものを使う
	var sk: Skeleton3D = vrm.find_children("*", "Skeleton3D", true, false)[0]
	sk.name = "GeneralSkeleton"   # モーション集のトラックは %GeneralSkeleton:骨名 を指す
	sk.owner = vrm
	sk.unique_name_in_owner = true
	sk.motion_scale = sk.get_bone_global_rest(sk.find_bone("Hips")).origin.y
	if not _rig_mats.has(_rpath):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/char_toon.gdshader")
		m.set_shader_parameter("atlas", load(_rpath + "_atlas.png"))
		m.set_shader_parameter("edge_light", 0.55)
		if real_id in ["ren", "lilica"]: m.set_shader_parameter("cloth_gain", 0.72); m.set_shader_parameter("edge_light", 0.32)   # 設定画の色をそのまま写した服なので、明るい場面で白茶けないよう抑える
		m.set_shader_parameter("hair_deep", {"ren": 0.9, "john": 2.2}.get(char_id, 1.5))   # 黒髪は暗がりを浅くして房を見せる
		m.set_shader_parameter("hair_gloss", {"ren": 0.5}.get(char_id, 0.4))
		m.set_shader_parameter("hair_rim", {"angie": Vector3(1.0, 0.42, 0.38), "sona": Vector3(1.0, 0.76, 0.5), "ren": Vector3(0.17, 0.12, 0.16)}.get(char_id, Vector3(1.0, 0.62, 0.2)))
		if HAIR_RIM.has(real_id):   # 縁の光を髪の色に寄せる
			m.set_shader_parameter("hair_rim", HAIR_RIM[real_id])
			m.set_shader_parameter("hair_deep", 0.9 if real_id in ["ren", "sierra", "elder"] else 1.3)
		if char_id in ["ren", "john", "raiga"]:
			m.set_shader_parameter("nose_z", Vector2(0.545, 0.655) if char_id in ["ren", "raiga"] else Vector2(0.40, 0.60))
		var f3 := Face3D.has_shape(_rpath) or Face3D.SHARE.has(real_id)   # 立体の顔がある人は、顔の絵の束を読み込まない(1人あたり約90MBの節約)
		if not f3: m.set_shader_parameter("faces", load(_rpath + "_faces.png"))
		if ResourceLoader.exists(_rpath + "_iris.png"):   # 層に分けた顔
			m.set_shader_parameter("layered", true)
			m.set_shader_parameter("eye_v", EYE_V.get(char_id, 0.52))
			m.set_shader_parameter("iris_tex", load(_rpath + "_iris.png"))
			m.set_shader_parameter("lash_tex", load(_rpath + "_lash.png"))
			if ResourceLoader.exists(_rpath + "_fshade.png"):
				m.set_shader_parameter("fshade", load(_rpath + "_fshade.png"))
		var kit := f3 or ResourceLoader.exists(_rpath + "_eyei.png")   # 目だけ別の細かい絵
		if kit:
			m.set_shader_parameter("eyekit", true)
			m.set_shader_parameter("skin_tint", Vector3(1.0, 0.92, 0.885))
			m.set_shader_parameter("eye_v", EYE_V.get(char_id, 0.52))
			if ResourceLoader.exists(_rpath + "_fshade.png"):
				m.set_shader_parameter("fshade", load(_rpath + "_fshade.png"))
			for k: String in ([] if f3 else ["eyew", "eyel", "eyei"]):
				m.set_shader_parameter(k, load(_rpath + "_" + k + ".png"))
			if IRIS_AT.has(char_id):
				m.set_shader_parameter("iris_at", IRIS_AT[char_id])
			if char_id == "john": m.set_shader_parameter("eye_top", 155.0)
		var o := ShaderMaterial.new()
		o.shader = preload("res://shaders/char_ink.gdshader")
		o.set_shader_parameter("atlas", load(_rpath + "_atlas.png"))
		o.set_shader_parameter("hair_tint", 0.2)
		if kit:   # 線は細く、髪色に寄せる
			o.set_shader_parameter("hair_tint", 0.42)
			o.set_shader_parameter("width", 0.0026)
		m.next_pass = o
		if kit:
			m.set_shader_parameter("face_turn", 0.4)
			o.set_shader_parameter("face_turn", 0.4)
		if not f3 and (kit or ResourceLoader.exists(_rpath + "_lash.png")):
			var br := ShaderMaterial.new()
			br.shader = preload("res://shaders/char_brow.gdshader")
			br.set_shader_parameter("eye_v", EYE_V.get(char_id, 0.52))
			br.set_shader_parameter("eyekit", kit)
			if char_id == "john": br.set_shader_parameter("eye_top", 155.0)
			br.set_shader_parameter("face_turn", 0.4 if kit else 0.0)
			br.set_shader_parameter("lash_tex", load(_rpath + ("_eyel.png" if kit else "_lash.png")))
			o.next_pass = br
		_rig_mats[_rpath] = m
	for mi in vrm.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = _rig_mats[_rpath]
		mi.extra_cull_margin = 0.6
		_face_mi = mi
	if Face3D.has_shape(_rpath) or Face3D.SHARE.has(real_id):
		face3d = Face3D.new()
		sk.add_child(face3d)
		face3d.setup(_rpath, null)
	_look = preload("res://scripts/look_mod.gd").new()
	sk.add_child(_look)
	_look.legs_in = {"nine": 0.85, "angie": 0.7, "sona": 0.6, "ren": 0.4, "john": 0.15}.get(char_id, 0.0)
	if real_id == "lilica": _look.arms_out = 0.30; _look.legs_in = 0.5
	if look.weapon in ["sword", "rod"]:
		_carry = preload("res://scripts/sword_carry.gd").new()
		sk.add_child(_carry)
		_carry.blade = weapon
		if look.weapon == "rod":   # 杖は頭の飾りを後ろへ向けて脇に抱える（顔の前に来ない）
			_carry.run_dir = Vector3(-0.02, -0.22, -0.97)
	var sim := SpringBoneSimulator3D.new()
	sk.add_child(sim)
	_cloth = sim
	var chains := []
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if n.ends_with("_0") and (n.begins_with("Skirt") or n.begins_with("Cape")):
			chains.append(n.trim_suffix("_0"))
	sim.setting_count = chains.size()
	for i in chains.size():
		var last := 0
		while sk.find_bone("%s_%d" % [chains[i], last + 1]) >= 0:
			last += 1
		# 移動そのものでは振られず、体の動きと風（external_force）でなびく。踏み込みで裾が飛んで消えるのを防ぐ
		sim.set_center_from(i, SpringBoneSimulator3D.CENTER_FROM_NODE)
		sim.set_center_node(i, sim.get_path_to(vrm))
		sim.set_root_bone_name(i, chains[i] + "_0")
		sim.set_end_bone_name(i, "%s_%d" % [chains[i], last])
		var cape: bool = chains[i].begins_with("Cape")
		var hr: bool = chains[i].begins_with("CapeH")   # 長い髪
		sim.set_stiffness(i, (1.2 if hr else 2.4) if cape else 1.8)   # 裾は板のように張らず、腿を上げても膝から先が垂れる
		sim.set_drag(i, 0.8)   # 速い振り向きで布が折れて裏返らないよう、勢いを強めに殺す
		sim.set_gravity(i, (0.9 if hr else 0.55) if cape else 1.1)
		if char_id == "nine" and chains[i].begins_with("Skirt") and chains[i].right(1).to_int() < 3:
			sim.set_stiffness(i, 6.0)   # 前と横のスカートは太ももに乗せる。座っても走っても脚の上からずり落ちない
			sim.set_gravity(i, 0.35)
		if real_id == "lilica":   # 釣り鐘形のすそと波打つ髪は、設定画の形を保ったまま揺らす
			sim.set_stiffness(i, 4.0 if hr else 5.0); sim.set_gravity(i, 0.18 if hr else 0.12); sim.set_drag(i, 0.7)
		sim.set_radius(i, 0.03)
		sim.set_enable_all_child_collisions(i, not (char_id == "nine" and chains[i].begins_with("Skirt") and chains[i].right(1).to_int() < 3))
	_short_skirt = char_id == "nine"
	_blink = randf_range(0.8, 4.0)
	var cols := [["LeftUpperLeg", "LeftLowerLeg", 0.105], ["RightUpperLeg", "RightLowerLeg", 0.105], ["LeftLowerLeg", "LeftFoot", 0.065], ["RightLowerLeg", "RightFoot", 0.065]]
	if char_id == "john":   # ズボンが太いぶん、前垂れを外へ逃がす
		for c in cols:
			c[2] += 0.04
	if char_id in ["angie", "nine"]:   # 長い髪が、後ろへ引いた腕と袖をよける
		for c in cols:
			c[2] += -0.03 if real_id == "lilica" else (0.05 if "Upper" in c[0] else 0.07) if char_id == "angie" else (0.03 if "Upper" in c[0] else 0.0)   # 長いスカートは布が多いぶん、脚を厚めによける
		var ar := 0.04 if real_id == "lilica" else 0.085
		cols += [["LeftUpperArm", "LeftLowerArm", ar], ["RightUpperArm", "RightLowerArm", ar], ["LeftLowerArm", "LeftHand", minf(ar, 0.06)], ["RightLowerArm", "RightHand", minf(ar, 0.06)]]
	for c in cols:
		var a := sk.find_bone(c[0])
		var ln := sk.get_bone_rest(sk.find_bone(c[1])).origin.length()
		var col := SpringBoneCollisionCapsule3D.new()
		col.radius = c[2]
		col.height = ln + c[2] * 2.0
		sim.add_child(col)
		col.bone_name = c[0]
		col.position_offset = Vector3(0, ln * 0.5, 0)   # 骨のY軸が先へ向く
		if char_id == "nine" and "Arm" in c[0]:   # 短いスカートは腕に押させない（後ろ半分だけが動いて、前との境目が裂ける）
			for i in chains.size():
				if chains[i].begins_with("Skirt") and chains[i].right(1).to_int() >= 3:
					var nx := sim.get_exclude_collision_count(i)
					sim.set_exclude_collision_count(i, nx + 1)
					sim.set_exclude_collision_path(i, nx, sim.get_path_to(col))
	if char_id == "angie" and real_id != "lilica":   # 背中の長い髪は、胸の後ろの面より前へ回り込まない（肩の前の2房は別）
		var pl := SpringBoneCollisionPlane3D.new()
		sim.add_child(pl)
		pl.bone_name = "Chest"
		_hair_wall = pl
		pl.rotation_offset = Quaternion(Vector3.RIGHT, -PI / 2)
		pl.position_offset = Vector3(0, 0, -0.16)
		for i in chains.size():
			if not chains[i].begins_with("CapeHB"):
				sim.set_exclude_collision_count(i, 1)
				sim.set_exclude_collision_path(i, 0, sim.get_path_to(pl))

# MToonの見た目をアライズ寄りに：やわらかい影の境目、暖色のリムライト、輪郭線を細く濃い影色に
static var _tuned := {}
func _tune_mtoon() -> void:
	for mi in vrm.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as ShaderMaterial
			if m == null or _tuned.has(m) or m.get_shader_parameter("_RimColor") == null:
				continue
			_tuned[m] = true
			m.set_shader_parameter("_RimColor", Color(0.55, 0.47, 0.38))
			m.set_shader_parameter("_RimFresnelPower", 6.0)
			m.set_shader_parameter("_RimLift", 0.0)
			m.set_shader_parameter("_RimLightingMix", 1.0)
			m.set_shader_parameter("_ShadeToony", 0.72)
			m.set_shader_parameter("_IndirectLightIntensity", 0.35)
			var np := m.next_pass as ShaderMaterial
			if np and np.get_shader_parameter("_OutlineWidth") != null:
				np.set_shader_parameter("_OutlineWidthMode", 1.0)
				np.set_shader_parameter("_OutlineWidth", 0.12)
				np.set_shader_parameter("_OutlineColorMode", 1.0)
				np.set_shader_parameter("_OutlineColor", Color(0.22, 0.14, 0.18))
				np.set_shader_parameter("_OutlineLightingMix", 0.6)

# リリカの魔導書。腕組みの立ち方(ual2/Idle_FoldArms)の時だけ、設定画のとおり開いて胸に抱える
var book: MeshInstance3D
const BOOK_AT := Vector3(-0.025, -0.108, 0.150)   # 上胸の骨から（本人の左、上、前）
static func book_mesh(file: String) -> MeshInstance3D:   # リリカの材質ができた後に呼ぶ
	var src: Node = (load("res://assets/models/%s.glb" % file) as PackedScene).instantiate()
	var b: MeshInstance3D = src.find_children("*", "MeshInstance3D", true, false)[0]; b.owner = null; b.get_parent().remove_child(b); src.free()
	var tx: Texture2D = load("res://assets/models/lilica_book.png")
	var m := (_rig_mats.get(RIGGED.lilica, _rig_mats.get(RIGGED.ren)) as ShaderMaterial).duplicate() as ShaderMaterial; m.set_shader_parameter("atlas", tx)
	var o := (m.next_pass as ShaderMaterial).duplicate() as ShaderMaterial; o.set_shader_parameter("atlas", tx); m.next_pass = o
	b.material_override = m
	return b
func hold_book(on: bool) -> void:
	if on and book == null and id == "lilica":
		var sk := _face_mi.get_parent() as Skeleton3D
		var ba := BoneAttachment3D.new(); ba.bone_name = "UpperChest"; sk.add_child(ba)
		book = book_mesh("lilica_book"); book.material_overlay = _overlay; ba.add_child(book)
		var rest := sk.get_bone_global_rest(sk.find_bone("UpperChest"))
		book.transform = rest.affine_inverse() * Transform3D(Basis.from_euler(Vector3(deg_to_rad(25), deg_to_rad(7), deg_to_rad(-3))), rest.origin + BOOK_AT)
	if book and book.visible != on or on:
		book.visible = on
		_look.hands["Left"] = {"rel": Vector3(-0.085, -0.025, 0.165), "el": Vector3(0.55, -1.0, 0.25), "fd": Vector3(-0.75, 0.62, -0.25), "bk": Vector3(0.25, 0.35, 0.9), "curl": 0.25} if on else null
		_look.hands["Right"] = {"rel": Vector3(0.02, -0.10, 0.125), "el": Vector3(0.75, -1.0, 0.1), "fd": Vector3(1.0, 0.2, 0.1), "bk": Vector3(0.0, 0.3, 1.0), "curl": 0.3} if on else null

# 表情とまばたき、移動の風で布をなびかせる
func _rigged_tick(delta: float) -> void:
	_blink -= delta
	if _blink < -0.12:
		_blink = randf_range(1.8, 5.0)
	var f: int = EXPR.get(expr, 0)
	if expr == "":
		if anim.begins_with("atk") or anim in ["wave", "multi", "rise", "upper", "kick", "burst", "release"]: f = EXPR.angry
		elif anim in ["hurt", "down"]: f = EXPR.hurt
		elif anim in ["victory", "cheer"]: f = EXPR.smile
		elif anim in ["talk", "sit_talk"]: f = EXPR.talk if fmod(Time.get_ticks_msec() * 0.001, 0.34) < 0.17 else 0
	if _blink < 0.0 and f in [0, 5, 7]:
		f = EXPR.blink
	_act_tick(delta, f)
	if f != _face_now:
		_face_now = f
		_face_mi.set_instance_shader_parameter("face_id", f)
	# 頭の向きをシェーダーへ渡す（見る高さで目の傾きが崩れるのを戻すため）
	var hs := _face_mi.get_parent() as Skeleton3D
	if hs:
		var hb := hs.find_bone("Head")
		var hd := hs.get_bone_global_pose(hb).basis * hs.get_bone_global_rest(hb).basis.inverse()
		_face_mi.set_instance_shader_parameter("head_up", hd * Vector3.UP)
		_face_mi.set_instance_shader_parameter("head_fwd", hd * Vector3.BACK)
		if _short_skirt:
			_lap_skirt(hs, delta)
	if delta <= 0.0:
		return
	var v := Vector3.ZERO if _last_pos == Vector3.INF else (global_position - _last_pos) / delta
	_last_pos = global_position
	var wind := (-v * 0.09).limit_length(0.8)
	wind.y = clampf(wind.y, -0.3, 0.3)
	_cloth.external_force = _cloth.external_force.lerp(wind, minf(1.0, delta * 6.0))

# 演技の指示。look=見る相手、tilt/nod/lean=ラジアン
var habit := false   # 立ち止まっている時のしぐさ（idle_habits.gd）が動かしている間だけ true
func act(e: String, target = null, tilt := 0.0, nod := 0.0, lean := 0.0, speed := 5.0) -> void:
	habit = false
	expr = e
	look_target = target
	if _look:
		_look.tilt = tilt; _look.nod = nod; _look.lean = lean; _look.speed = speed

# 手の演技。名前は GEST、"" でモーションの手に戻す。point / reach は at（世界座標）へ右手を伸ばす
const GEST := {
	"clasp": {"c": 0.03, "y": -0.42, "z": 0.40, "el": Vector3(0.9, -0.9, -0.3)},   # 胸の前で手を組む
	"cheer": {"c": 0.13, "y": 0.02, "z": 0.42, "el": Vector3(0.9, -1.0, 0.1)},     # 両手を顔の横で握る
	"back": {"c": 0.05, "y": -0.80, "z": -0.30, "el": Vector3(1.0, 0.2, -0.6)},     # 腰の後ろで手を組む
	"front": {"c": 0.03, "y": -0.80, "z": 0.34, "el": Vector3(1.0, -0.3, -0.4)},    # 体の前で手を重ねる
	"chest": {"c": 0.04, "y": -0.28, "z": 0.34, "el": Vector3(0.8, -1.0, -0.2)},
}
func gest(g: String, at := Vector3.INF, side := "") -> void:
	if _look == null:
		return
	if g == "":
		_look.hands = {"Left": null, "Right": null}
	elif g in ["point", "reach", "pat"]:
		_look.hands = {"Left": null, "Right": null}
		_look.hands[side if side != "" else "Right"] = {"at": at, "reach": 0.97 if g == "point" else 0.86, "el": Vector3(0.4, -1.0, -0.2)}
		if g == "pat":
			_look.hands[side if side != "" else "Right"].palm = -0.25
			_look.hands[side if side != "" else "Right"].el = Vector3(1.0, -0.35, 0.1)
	elif side != "":
		_look.hands = {"Left": null, "Right": null}
		_look.hands[side] = GEST[g]
	else:
		_look.hands = {"Left": GEST[g], "Right": GEST[g]}

func act_off() -> void:
	act("")
	gest("")
	speaking = 0.0

func head_at() -> Vector3:
	if _face_mi:
		var sk := _face_mi.get_parent() as Skeleton3D
		return sk.global_transform * (sk.get_bone_global_pose(sk.find_bone("Head")).origin + Vector3(0, 0.07, 0))
	return global_position + Vector3(0, 1.5, 0)

func _act_tick(delta: float, f: int) -> void:
	if _look == null:
		return
	var at := Vector3.INF
	if look_target is Vector3:
		at = look_target
	elif is_instance_valid(look_target):
		at = look_target.head_at() if look_target is Humanoid else look_target.global_position
	_look.want = at
	_look.stand_w = 1.0 if anim in ["idle", "talk", "nod", "no", "arms", "stand"] and run <= 0.1 and not stance else 0.0
	# 口：話している間だけ、閉じた口と開いた口を不規則に入れ替える
	var m := -1
	if speaking > 0.0:
		_mouth_t -= delta
		if _mouth_t <= 0.0:
			_mouth_t = randf_range(0.07, 0.13)
			var shut: int = {2: 0, 5: 0, 6: 0}.get(f, f)
			var opens: Array = [2, 2, 3] if speaking > 1.5 else [5, 5, 6]
			_mouth = shut if _mouth != shut and randf() < 0.45 else opens[randi() % 3]
		m = 6 if speaking > 2.5 else _mouth   # speaking 3=悲鳴：おびえた口のまま（大きく開けると笑顔に見える）
	else:
		_mouth = -1
		if f in [2, 5, 6] and expr != "" and expr != "surprise":
			m = 0   # 怒り顔でも、黙っている間は口を閉じる
	# 瞳：首で向ききれない分を瞳で補い、ときどき小さく揺らす
	_dart_t -= delta
	if _dart_t <= 0.0:
		_dart_t = randf_range(0.5, 1.8)
		_dart = Vector2(randf_range(-0.8, 0.8), randf_range(-0.5, 0.5)) if at != Vector3.INF else Vector2.ZERO
	var g := Vector2(clampf(_look.rest.x * 14.0, -6.0, 6.0), clampf(-_look.rest.y * 10.0, -3.0, 3.0)) + _dart
	_face_mi.set_instance_shader_parameter("act", Vector3(g.x, g.y, float(m)))
	if face3d:
		face3d.tick(delta, f, m, Vector2(g.x, g.y) * 0.0007)

# 短いスカートの前と横を、上がった太ももに沿わせる（立ち姿のまま広がった形で持ち上がると、座ったときに裾がめくれる）
func _lap_skirt(hs: Skeleton3D, delta: float) -> void:
	var snap := false
	for sd in ["Left", "Right"]:
		var leg := hs.find_bone(sd + "UpperLeg")
		var dir := hs.get_bone_global_pose(leg).basis.y.normalized()
		var k := smoothstep(0.05, 0.9, acos(clampf(-dir.y, -1.0, 1.0))) if dir.z > 0.0 else 0.0
		if absf(k - _lap_k.get(sd, k)) > 4.0 * delta:   # 座る・立つなどで脚の向きが急に変わる間は、布が脚の中を通って追いかけないよう、揺れを仕切り直す
			snap = true
		_lap_k[sd] = k
		for i in 3:
			var b := hs.find_bone("Skirt%s%d_0" % [sd[0], i])
			var rest := hs.get_bone_rest(b)
			var out := (rest.basis * hs.get_bone_rest(b + 1).origin).normalized()   # 太ももから見た裾の向き
			var side := (out - Vector3.UP * out.y).normalized()
			var front := 1.0 if i < 2 else 0.65   # 上に来る房ほど、太ももの厚みぶん持ち上げる
			hs.set_bone_pose_rotation(b, Quaternion.IDENTITY.slerp(Quaternion(out, (Vector3.UP + side * (-0.02 if i < 2 else 0.1)).normalized()), k) * rest.basis.get_rotation_quaternion())
			hs.set_bone_pose_position(b, rest.origin + side * 0.085 * front * k)
	if snap:
		_cloth.reset()

# 二丁拳銃の射撃：元のクリップは両手で1丁を持つ構えで腕が交差するので、足腰だけ借りて両腕を前へ伸ばした動きを作る
func _dual_shoot(sk: Skeleton3D) -> Animation:
	var an := (ap.get_animation("ual1/Pistol_Shoot") as Animation).duplicate(true) as Animation
	var arms := ["Spine", "Chest", "UpperChest", "Neck", "Head"]
	for sd in ["Left", "Right"]:
		for b in ["Shoulder", "UpperArm", "LowerArm", "Hand"]: arms.append(sd + b)
	var hips := sk.get_bone_rest(sk.find_bone("Hips")).basis.get_rotation_quaternion()
	for i in range(an.get_track_count() - 1, -1, -1):
		var bn := String(an.track_get_path(i).get_concatenated_subnames())
		if bn == "Hips" and an.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			hips = an.rotation_track_interpolate(i, 0.0)
		if bn in arms:
			an.remove_track(i)
	var pre := String(an.track_get_path(0).get_concatenated_names())
	var put := func(bone: String, keys: Array) -> void:
		var tr := an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(tr, NodePath(pre + ":" + bone))
		for q in keys: an.rotation_track_insert_key(tr, q[0], q[1])
	# 上半身は正面へ向け直す：腰のひねりを背骨で打ち消す
	var root := Quaternion.IDENTITY
	var up := sk.get_bone_parent(sk.find_bone("Hips"))
	if up >= 0: root = sk.get_bone_global_rest(up).basis.get_rotation_quaternion()
	var par := root * hips
	for b in ["Spine", "Chest", "UpperChest"]:
		var g := sk.get_bone_global_rest(sk.find_bone(b)).basis.get_rotation_quaternion()
		put.call(b, [[0.0, par.inverse() * g]])
		par = g
	for b in ["Neck", "Head"]:
		put.call(b, [[0.0, sk.get_bone_rest(sk.find_bone(b)).basis.get_rotation_quaternion()]])
	for sd in ["Left", "Right"]:
		var m := 1.0 if sd == "Left" else -1.0   # 骨格空間は +X が左、+Z が前
		var sh := sk.get_bone_global_rest(sk.find_bone(sd + "Shoulder")).basis.get_rotation_quaternion()
		put.call(sd + "Shoulder", [[0.0, sk.get_bone_rest(sk.find_bone(sd + "Shoulder")).basis.get_rotation_quaternion()]])
		var dirs := {"UpperArm": Vector3(0.22 * m, -0.30, 1.0), "LowerArm": Vector3(-0.10 * m, 0.14, 1.0), "Hand": Vector3(0.0, 0.0, 1.0)}
		var roll := {"UpperArm": 35.0, "LowerArm": 65.0, "Hand": 90.0}
		var kick := {"UpperArm": 5.0, "LowerArm": 16.0, "Hand": 30.0}
		var d0 := 0.0 if sd == "Right" else 0.09   # 右、左の順に撃つ
		var ks := {"UpperArm": [], "LowerArm": [], "Hand": []}
		for q in [[0.0, 0.0], [0.03 + d0, 0.0], [0.07 + d0, 1.0], [0.20 + d0, 0.15], [0.34 + d0, 0.0]]:
			var pg := sh
			for b in ["UpperArm", "LowerArm", "Hand"]:
				var g0 := sk.get_bone_global_rest(sk.find_bone(sd + b)).basis.get_rotation_quaternion()
				var dir: Vector3 = (dirs[b] as Vector3).normalized()
				var g := Quaternion(Vector3.RIGHT, deg_to_rad(-kick[b] * q[1])) * Quaternion(dir, deg_to_rad(roll[b] * ROLL_SIGN * m)) * Quaternion(Vector3(m, 0, 0), dir) * g0
				ks[b].append([q[0], pg.inverse() * g])
				pg = g
		for b in ks: put.call(sd + b, ks[b])
	return an

const ROLL_SIGN := -1.0
func _model_weapon(w: Node3D, d: Dictionary) -> void:
	if not ResourceLoader.exists(d.path):
		return
	for c in w.get_children():
		if c is MeshInstance3D:
			c.queue_free()
	# 握りを原点にした実寸モデル（art_src/models/weap56）。向きだけ手の座標に合わせる
	var m := (load(d.path) as PackedScene).instantiate() as Node3D
	var mat := Creature._toon_mat("res://assets/weapons/weapons56_atlas.png")
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat
	var a: Vector3 = d.axis
	var sd: Vector3 = d.side
	var src := Basis(a, sd, a.cross(sd))
	var dst := Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, -1, 0).cross(Vector3(0, 0, 1)))
	m.transform = Transform3D(dst * src.inverse(), Vector3.ZERO)
	w.add_child(m)

func _hide_skin(char_id: String) -> void:
	var body := vrm.find_child("Body", true, false) as MeshInstance3D
	if body == null:
		return
	var mat := body.mesh.surface_get_material(0) as ShaderMaterial
	if mat == null:
		return
	if not _skin_cache.has(char_id):
		var img: Image = (mat.get_shader_parameter("_MainTex") as Texture2D).get_image()
		img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var sz := Vector2(img.get_size())
		for r in HIDE_SKIN[char_id]:
			img.fill_rect(Rect2i(Vector2i(r.position * sz), Vector2i(r.size * sz)), Color(0, 0, 0, 0))
		var m2 := mat.duplicate() as ShaderMaterial
		m2.set_shader_parameter("_MainTex", ImageTexture.create_from_image(img))
		_skin_cache[char_id] = m2
	body.set_surface_override_material(0, _skin_cache[char_id])

# 走りのモーションが、足をすべらせずに進む速さ（m/s）。Walk と Sprint はこの割合で決まる
const JOG := {"ren": 6.83, "nine": 4.43, "john": 7.37, "angie": 6.35, "sona": 6.25}
const WALK_K := 0.18
const SPRINT_K := 1.5
const GAITS := ["ual1/Walk", "ual1/Jog_Fwd", "ual1/Sprint"]
var _gait := 1               # 0 歩き、1 走り、2 全力
var _mv := 0.0               # いまの速さ（ならした値）
var _mv_a := 0.0             # 加速（＋）と減速（−）
var _mv_yaw := 0.0
var _mv_turn := 0.0
var _mv_pos := Vector3.INF

# 実際に動いた速さから、歩幅・加速の前傾・曲がる時の傾きを決める
func _move_tick(delta: float) -> void:
	if delta <= 0.0:
		return
	var step := global_position - _mv_pos if _mv_pos != Vector3.INF else Vector3.ZERO
	_mv_pos = global_position
	step.y = 0.0
	var v := step.length() / delta
	if v > 16.0:   # 場面の切り替えで飛んだ時
		v = _mv
	var free: bool = anim == "idle" or not CLIPS.has(anim)
	if not free:
		v = 0.0
	var was := _mv
	_mv = lerpf(_mv, v, 1.0 - exp(-delta * 18.0))
	_mv_a = lerpf(_mv_a, clampf((_mv - was) / delta, -40.0, 40.0), 1.0 - exp(-delta * 18.0))
	var yw := global_rotation.y
	_mv_turn = lerpf(_mv_turn, clampf(wrapf(yw - _mv_yaw, -PI, PI) / delta, -7.0, 7.0), 1.0 - exp(-delta * 9.0))
	_mv_yaw = yw
	var r := _mv / float(JOG.get(id, 6.5))
	_gait = 0 if r < (0.42 if _gait == 0 else 0.34) else 2 if r > (1.12 if _gait == 2 else 1.22) else 1
	if _look:
		var to := Vector2.ZERO
		if free:
			to = Vector2(clampf(_mv_a * 0.009, -0.2, 0.2) + 0.05 * clampf(r, 0.0, 1.0) * float(_gait > 0), -_mv_turn * 0.045 * clampf(r, 0.0, 1.1))
		_look.sway = _look.sway.lerp(to, 1.0 - exp(-delta * 14.0))

func _vrm_anim() -> void:
	if _hair_wall:   # 走りは胸が前へ傾くので、壁を起こして髪を自然に垂らす
		_hair_lean = lerpf(_hair_lean, 0.7 if run > 0.1 and anim == "idle" else 0.0, 1.0 - exp(-get_process_delta_time() * 8.0))
		_hair_wall.rotation_offset = Quaternion(Vector3.RIGHT, -PI / 2 - _hair_lean)
	if _carry:
		var free: bool = anim == "idle" or not CLIPS.has(anim)
		var k := 1.0 - exp(-get_process_delta_time() * (12.0 if free else 30.0))
		_carry.run_w = lerpf(_carry.run_w, 1.0 if free and run > 0.1 and _gait > 0 else 0.0, k)
		_carry.idle_w = lerpf(_carry.idle_w, 1.0 if free and _look.hands.Right == null and (run <= 0.1 or _gait == 0) and not stance and look.weapon == "sword" else 0.0, k)
		if _clip in GAITS:   # 右腕は左足と一緒に前へ出る
			_carry.phase = TAU * (ap.current_animation_position / maxf(ap.current_animation_length, 0.1) - 0.25)
	var c := ""
	var speed := 1.0
	if anim == "idle" or not CLIPS.has(anim):
		if run > 0.1: c = GAITS[_gait] if _mv > 0.3 else "ual1/Jog_Fwd"
		elif stance: c = "ual1/Sword_Idle" if look.weapon == "sword" else "ual1/Idle"
		else: c = "ual1/Idle"
	else:
		c = CLIPS[anim]
		var n := int(anim.right(1)) if anim.right(1).is_valid_int() else 1
		if look.weapon == "gun" and (anim.begins_with("atk") or anim == "shoot"): c = "toba/dual_shoot" if ap.has_animation("toba/dual_shoot") else "ual1/Pistol_Shoot"
		if look.weapon == "fists" and anim.begins_with("atk"): c = ["ual1/Punch_Jab", "ual1/Punch_Cross", "ual1/Punch_Jab", "ual2/Melee_Hook"][clamp(n - 1, 0, 3)]
		if look.weapon == "rod" and anim.begins_with("atk"): c = "ual2/Sword_Regular_A" if n % 2 == 1 else "ual2/Sword_Regular_B"   # 杖で払う
		if look.weapon == "fists":
			if anim == "upper": c = "ual2/Melee_Hook"
			elif anim == "burst": c = "ual1/Punch_Cross"
			elif anim == "kick": c = "ual2/Melee_Hook"
		if anim_len > 0.0 and ap.has_animation(c):
			var seg: Array = CLIP_SEG.get(c, [0.0, ap.get_animation(c).length])
			speed = clamp((seg[1] - seg[0]) / anim_len, 0.6, 3.5)
	if not ap.has_animation(c):
		return
	# 溜め→振り抜き→残心：近接の攻撃クリップは、始めと終わりをゆっくり、真ん中を速く回す（全体の長さは同じ）
	var timed: bool = anim_len > 0.0 and anim_hit > 0.0 and STRIKE.has(c)
	var swing: bool = not timed and anim_len > 0.0 and anim != "cast" and anim != "dodge" and look.weapon in ["sword", "fists", "rod"]
	ap.speed_scale = 1.0 - 0.45 * cos(TAU * clamp(anim_t / anim_len, 0.0, 1.0)) if swing else 1.0
	if c != _clip or (anim != "idle" and anim_t < 0.02):
		var was_swing := _clip != "" and CLIP_SEG.has(_clip) and anim == "idle"
		var was_gait := _clip in GAITS
		var ph := ap.current_animation_position / maxf(ap.current_animation_length, 0.1) if was_gait else 0.0
		_clip = c
		ap.play(c, minf(0.06, anim_hit * 0.4) if timed else 0.06 if anim != "idle" else (0.28 if was_swing or was_gait else 0.12), speed)
		if was_gait and c in GAITS:   # 歩きと走りの切り替えは、同じ足の運びから続ける
			ap.seek(ph * ap.current_animation_length, true)
		if timed:
			ap.seek(STRIKE[c][0], true)
		elif anim != "idle" and CLIP_SEG.has(c):
			ap.seek(CLIP_SEG[c][0], true)
	if c in GAITS and anim == "idle" and _mv > 0.3:   # 足が地面をすべらない速さで回す
		ap.speed_scale = clampf(_mv / (float(JOG.get(id, 6.5)) * [WALK_K, 1.0, SPRINT_K][_gait]), 0.6, 2.1 if _gait == 0 else 1.5)
	if anim == "kneel" and ap.current_animation_position > 1.9:   # ひざをついたまま、息だけしている
		ap.speed_scale = 0.12 * cos(t * 1.7) if ap.current_animation_position < 2.3 else -0.2
	if timed:
		var dt := maxf(get_process_delta_time(), 0.001)
		ap.speed_scale = maxf(0.0, (_strike_pos(STRIKE[c], anim_t + 0.02) - ap.current_animation_position) / dt / maxf(speed, 0.01))

func _m(c: Color, ol := 0.012) -> ShaderMaterial:
	var m := Toon.mat(c, ol)
	_mats.append(m)
	return m

func _limb(parent: Node3D, pos: Vector3, upper: float, lower: float, r1: float, r2: float, m1: Material, m2: Material, key: String) -> Node3D:
	var a := Toon.pivot(parent, pos, key + "1")
	Toon.part(a, Toon.capsule(r1, upper + r1), m1, Vector3(0, -upper * 0.5, 0))
	var b := Toon.pivot(a, Vector3(0, -upper, 0), key + "2")
	Toon.part(b, Toon.capsule(r2, lower + r2), m2, Vector3(0, -lower * 0.5, 0))
	j[key + "1"] = a
	j[key + "2"] = b
	return b

func _build() -> void:
	var bw: float = look.build
	var skin := _m(look.skin)
	var hair := _m(look.hair, 0.01)
	var top := _m(look.top)
	var inner := _m(look.inner)
	var pants := _m(look.pants)
	var boots := _m(look.boots)
	var trim := _m(look.trim, 0.006)
	pelvis = Toon.pivot(self, Vector3(0, _hip_y, 0), "pelvis")
	Toon.part(pelvis, Toon.sphere(0.15, 8, 14), pants, Vector3(0, 0, 0), Vector3.ZERO, Vector3(1.05 * bw, 0.7, 0.75 * bw))
	# 脚
	for s in [-1, 1]:
		var key := "leg_l" if s < 0 else "leg_r"
		var shin := _limb(pelvis, Vector3(0.095 * s * bw, -0.04, 0), 0.46, 0.45, 0.072 * bw, 0.058 * bw, pants, boots, key)
		Toon.part(shin, Toon.box(Vector3(0.1 * bw, 0.07, 0.24)), boots, Vector3(0, -0.47, -0.05))
		Toon.part(shin, Toon.cyl(0.068 * bw, 0.062 * bw, 0.06, 10), trim, Vector3(0, -0.12, 0))
	# 胴
	spine = Toon.pivot(pelvis, Vector3(0, 0.08, 0), "spine")
	Toon.part(spine, Toon.capsule(0.12 * bw, 0.32), inner, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1.15, 1, 0.8))
	chest = Toon.pivot(spine, Vector3(0, 0.2, 0), "chest")
	var torso := Toon.part(chest, Toon.capsule(0.15 * bw, 0.4), top, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1.18, 1, 0.72))
	torso.name = "torso"
	if look.coat == "vest":
		Toon.part(chest, Toon.box(Vector3(0.16 * bw, 0.3, 0.02)), inner, Vector3(0, 0.08, -0.115))
	else:
		Toon.part(chest, Toon.box(Vector3(0.05, 0.34, 0.02)), trim, Vector3(0.05, 0.08, -0.112))
	Toon.part(chest, Toon.cyl(0.085, 0.12 * bw, 0.07, 12), (skin if look.coat == "vest" else top), Vector3(0, 0.29, 0))  # 襟
	# 腰から下の上着
	match look.coat:
		"long":
			skirt = Toon.pivot(pelvis, Vector3(0, 0.05, 0), "skirt")
			# 前の開いたロングコート：背中側の裾2枚＋脇の裾
			for sd in [-1, 1]:
				Toon.part(skirt, Toon.box(Vector3(0.17, 0.66, 0.03)), top, Vector3(0.09 * sd, -0.33, 0.13), Vector3(-8, 0, 4 * sd))
				Toon.part(skirt, Toon.box(Vector3(0.03, 0.6, 0.2)), top, Vector3(0.17 * sd, -0.3, 0.02), Vector3(0, 0, 8 * sd))
				Toon.part(skirt, Toon.box(Vector3(0.17, 0.03, 0.035)), trim, Vector3(0.09 * sd, -0.66, 0.16), Vector3(-8, 0, 4 * sd))
			Toon.part(pelvis, Toon.cyl(0.165 * bw, 0.165 * bw, 0.05, 16), _m(Color(0.25, 0.17, 0.13)), Vector3(0, 0.07, 0))
		"robe":
			skirt = Toon.pivot(pelvis, Vector3(0, 0.05, 0), "skirt")
			Toon.part(skirt, Toon.cyl(0.16, 0.36, 0.78, 18), top, Vector3(0, -0.38, 0))
			Toon.part(skirt, Toon.cyl(0.36, 0.365, 0.05, 18), trim, Vector3(0, -0.77, 0))
		"dress":
			skirt = Toon.pivot(pelvis, Vector3(0, 0.05, 0), "skirt")
			Toon.part(skirt, Toon.cyl(0.15, 0.3, 0.4, 18), top, Vector3(0, -0.2, 0))
		"short":
			skirt = Toon.pivot(pelvis, Vector3(0, 0.05, 0), "skirt")
			Toon.part(skirt, Toon.cyl(0.16 * bw, 0.22 * bw, 0.28, 16), top, Vector3(0, -0.12, 0.02), Vector3.ZERO, Vector3(1, 1, 0.85))
		"vest":
			Toon.part(pelvis, Toon.cyl(0.17 * bw, 0.17 * bw, 0.08, 16), _m(Color(0.5, 0.15, 0.12)), Vector3(0, 0.07, 0))
	# 腕
	var sleeve: Material = skin if look.coat == "vest" else top
	for s in [-1, 1]:
		var key := "arm_l" if s < 0 else "arm_r"
		Toon.part(chest, Toon.sphere(0.058 * bw), top, Vector3(0.19 * s * bw, 0.24, 0))   # 肩
		var fore := _limb(chest, Vector3(0.2 * s * bw, 0.22, 0), 0.27, 0.25, 0.052 * bw, 0.045 * bw, sleeve, sleeve, key)
		var hand_m: Material = skin
		if look.weapon == "fists":
			hand_m = trim
			Toon.part(fore, Toon.cyl(0.06 * bw, 0.055 * bw, 0.14, 10), trim, Vector3(0, -0.17, 0))
		else:
			Toon.part(fore, Toon.cyl(0.05 * bw, 0.05 * bw, 0.04, 10), trim, Vector3(0, -0.2, 0))
		var hand := Toon.pivot(fore, Vector3(0, -0.28, 0), key + "_hand")
		Toon.part(hand, Toon.sphere(0.05 * bw, 6, 10), hand_m, Vector3.ZERO, Vector3.ZERO, Vector3(0.8, 1.1, 0.9))
		j[key + "_hand"] = hand
	# 頭
	neck = Toon.pivot(chest, Vector3(0, 0.31, 0), "neck")
	Toon.part(neck, Toon.capsule(0.045, 0.1), skin, Vector3(0, 0.03, 0))
	var head := Toon.pivot(neck, Vector3(0, 0.07, 0), "head")
	j["head"] = head
	Toon.part(head, Toon.sphere(0.105, 12, 18), skin, Vector3(0, 0.115, 0), Vector3.ZERO, Vector3(0.93, 1.12, 1.0))
	Toon.part(head, Toon.sphere(0.06, 8, 10), skin, Vector3(0, 0.05, -0.04), Vector3.ZERO, Vector3(1.1, 0.8, 1.0))  # 顎
	_face(head)
	_hair(head, hair)
	if look.get("hat", false):
		var hat := _m(Color(0.32, 0.18, 0.45), 0.01)
		Toon.part(head, Toon.cyl(0.26, 0.26, 0.015, 20), hat, Vector3(0, 0.215, 0.0), Vector3(-6, 0, 0))
		Toon.part(head, Toon.cyl(0.0, 0.12, 0.32, 12), hat, Vector3(0, 0.37, 0.05), Vector3(-18, 0, 0))
		Toon.part(head, Toon.cyl(0.122, 0.122, 0.035, 14), trim, Vector3(0, 0.235, 0.0), Vector3(-6, 0, 0))
	_weapon()

func _face(head: Node3D) -> void:
	var dark := Toon.mat(Color(0.1, 0.07, 0.1), 0.0)
	var iris := Toon.mat(look.eye, 0.0, 0.25)
	var white := Toon.mat(Color(1, 1, 1), 0.0, 0.8)
	for s in [-1, 1]:
		Toon.part(head, Toon.sphere(0.022, 6, 10), white, Vector3(0.037 * s, 0.115, -0.093), Vector3(0, 20 * s, 0), Vector3(1.2, 0.9, 0.35))
		Toon.part(head, Toon.sphere(0.016, 6, 10), iris, Vector3(0.036 * s, 0.113, -0.099), Vector3(0, 20 * s, 0), Vector3(0.9, 1.05, 0.3))
		Toon.part(head, Toon.box(Vector3(0.045, 0.006, 0.006)), dark, Vector3(0.037 * s, 0.134, -0.096), Vector3(0, 20 * s, -6 * s))  # まつげ
		Toon.part(head, Toon.box(Vector3(0.04, 0.007, 0.006)), dark, Vector3(0.038 * s, 0.158, -0.094), Vector3(0, 20 * s, 8 * s))   # 眉
	Toon.part(head, Toon.box(Vector3(0.02, 0.004, 0.004)), dark, Vector3(0, 0.055, -0.1))  # 口

func _hair(head: Node3D, hair: Material) -> void:
	Toon.part(head, Toon.sphere(0.114, 12, 18), hair, Vector3(0, 0.145, 0.018), Vector3.ZERO, Vector3(0.98, 1.05, 1.02))
	# 前髪
	for i in 5:
		var x := -0.06 + i * 0.03
		Toon.part(head, Toon.cyl(0.0, 0.028, 0.09, 5), hair, Vector3(x, 0.185, -0.088), Vector3(-158 + abs(x) * 150, 0, x * 260), Vector3(1, 1, 0.5))
	for s in [-1, 1]:
		Toon.part(head, Toon.cyl(0.0, 0.03, 0.13, 5), hair, Vector3(0.088 * s, 0.1, -0.035), Vector3(180, 0, -8 * s), Vector3(0.6, 1, 1))
	match look.hair_style:
		"short_spiky":
			var ps := [Vector3(0, 0.25, 0.04), Vector3(0.06, 0.23, 0.07), Vector3(-0.06, 0.23, 0.07), Vector3(0.05, 0.18, 0.11), Vector3(-0.05, 0.18, 0.11), Vector3(0, 0.12, 0.12), Vector3(0.09, 0.2, 0.0), Vector3(-0.09, 0.2, 0.0)]
			var rs := [Vector3(-20, 0, 0), Vector3(-45, 0, -35), Vector3(-45, 0, 35), Vector3(-80, 0, -20), Vector3(-80, 0, 20), Vector3(-115, 0, 0), Vector3(-10, 0, -60), Vector3(-10, 0, 60)]
			for i in ps.size():
				Toon.part(head, Toon.cyl(0.0, 0.035, 0.12, 5), hair, ps[i], rs[i])
		"long":
			Toon.part(head, Toon.capsule(0.1, 0.45), hair, Vector3(0, -0.06, 0.06), Vector3(8, 0, 0), Vector3(1.15, 1, 0.6))
			for s in [-1, 1]:
				Toon.part(head, Toon.capsule(0.03, 0.3), hair, Vector3(0.09 * s, -0.02, -0.03), Vector3(0, 0, 4 * s))
		"bob":
			Toon.part(head, Toon.sphere(0.12, 10, 16), hair, Vector3(0, 0.08, 0.025), Vector3.ZERO, Vector3(1.05, 0.9, 1.0))
		"swept":
			Toon.part(head, Toon.cyl(0.0, 0.05, 0.16, 6), hair, Vector3(0, 0.22, 0.06), Vector3(-75, 0, 0))
			Toon.part(head, Toon.cyl(0.0, 0.04, 0.14, 6), hair, Vector3(0.05, 0.2, 0.09), Vector3(-90, 0, -15))
			Toon.part(head, Toon.cyl(0.0, 0.04, 0.14, 6), hair, Vector3(-0.05, 0.2, 0.09), Vector3(-90, 0, 15))
			Toon.part(head, Toon.capsule(0.03, 0.12), hair, Vector3(0, 0.05, 0.1), Vector3(20, 0, 0))
		"twin":
			for s in [-1, 1]:
				Toon.part(head, Toon.capsule(0.04, 0.3), hair, Vector3(0.12 * s, 0.06, 0.04), Vector3(0, 0, 14 * s))

func _weapon() -> void:
	match look.weapon:
		"sword":
			weapon = Toon.pivot(j["arm_r_hand"], Vector3.ZERO, "sword")
			weapon.rotation_degrees = Vector3(-90, 0, 0)
			var steel := _m(Color(0.86, 0.9, 1.0), 0.006)
			steel.set_shader_parameter("rim", 0.9)
			Toon.part(weapon, Toon.box(Vector3(0.045, 0.9, 0.012)), steel, Vector3(0, -0.53, 0))
			Toon.part(weapon, Toon.box(Vector3(0.18, 0.03, 0.04)), _m(Color(0.85, 0.7, 0.3), 0.006), Vector3(0, -0.07, 0))
			Toon.part(weapon, Toon.cyl(0.016, 0.016, 0.14, 8), _m(Color(0.25, 0.14, 0.12), 0.006), Vector3(0, 0.0, 0))
		"rod":
			weapon = Toon.pivot(j["arm_r_hand"], Vector3.ZERO, "rod")
			weapon.rotation_degrees = Vector3(-90, 0, 0)
			Toon.part(weapon, Toon.cyl(0.014, 0.018, 1.2, 8), _m(Color(0.45, 0.3, 0.2), 0.006), Vector3(0, -0.2, 0))
			var gem := Toon.mat(Color(1.0, 0.5, 0.8), 0.008, 1.0)
			Toon.part(weapon, Toon.sphere(0.05), gem, Vector3(0, -0.82, 0))
			Toon.part(weapon, Toon.cyl(0.07, 0.0, 0.12, 6), _m(Color(0.95, 0.8, 0.4), 0.006), Vector3(0, -0.75, 0))
		"gun":
			for key in ["arm_r_hand", "arm_l_hand"]:
				var g := Toon.pivot(j[key], Vector3.ZERO, "gun")
				g.rotation_degrees = Vector3(-90, 0, 0)
				Toon.part(g, Toon.box(Vector3(0.04, 0.26, 0.06)), _m(Color(0.25, 0.27, 0.3), 0.006), Vector3(0, -0.12, 0.01))
				Toon.part(g, Toon.box(Vector3(0.035, 0.06, 0.12)), _m(Color(0.4, 0.3, 0.25), 0.006), Vector3(0, 0.0, 0.05))
				if key == "arm_r_hand": weapon = g
				else: weapon_l = g

# ---------------- アニメーション
func play(a: String, length := 0.0, hit := -1.0) -> void:
	anim = a
	anim_t = 0.0
	anim_len = length
	anim_hit = hit

# 今の攻撃で刃が通る面（体の向き基準の座標）。武器を振る攻撃でなければ null
func trail_mesh() -> ArrayMesh:
	if vrm == null or weapon == null or not TRAIL.has(_clip) or look.weapon not in ["sword", "rod"]:
		return null
	var key := id + _clip
	if not _trails.has(key):
		var sk: Skeleton3D = vrm.find_children("*", "Skeleton3D", true, false)[0]
		var an := ap.get_animation(_clip)
		var tracks := {}
		for i in an.get_track_count():
			var bn := String(an.track_get_path(i).get_concatenated_subnames())
			tracks[[bn, an.track_get_type(i)]] = i
		var chain: Array[int] = []
		var b := sk.find_bone("RightHand")
		while b >= 0:
			chain.push_front(b)
			b = sk.get_bone_parent(b)
		var to_self := vrm.transform * sk.transform if sk.get_parent() == vrm else global_transform.affine_inverse() * sk.global_transform
		var base := weapon.transform * Vector3(0, -0.25, 0)
		var tip := weapon.transform * Vector3(0, -1.15 if look.weapon == "sword" else -1.0, 0)
		var rows: Array = []
		var span: Array = TRAIL[_clip]
		for n in 25:
			var at := lerpf(span[0], span[1], n / 24.0)
			var x := Transform3D.IDENTITY
			for c in chain:
				var r := sk.get_bone_rest(c)
				var bn := sk.get_bone_name(c)
				if tracks.has([bn, Animation.TYPE_ROTATION_3D]):
					r.basis = Basis(an.rotation_track_interpolate(tracks[[bn, Animation.TYPE_ROTATION_3D]], at))
				if tracks.has([bn, Animation.TYPE_POSITION_3D]):
					r.origin = an.position_track_interpolate(tracks[[bn, Animation.TYPE_POSITION_3D]], at) * sk.motion_scale
				x *= r
			rows.append([to_self * (x * base), to_self * (x * tip)])
		_trails[key] = Fx.ribbon(rows)
	return _trails[key]

# 体が今いる所（床の高さ）。踏み込む動きでは、腰が足元の原点より1m近く前へ出る
var _hips := -1
var _sk: Skeleton3D
func body_at() -> Vector3:
	if vrm == null:
		return global_position
	if _sk == null:
		_sk = vrm.find_children("*", "Skeleton3D", true, false)[0]
		_hips = _sk.find_bone("Hips")
	var p := _sk.global_transform * _sk.get_bone_pose_position(_hips)
	return Vector3(p.x, global_position.y, p.z)

# 攻撃クリップの位置（秒）：振りかぶりはゆっくり入って加速し、当たった後は減速して残心へ
func _strike_pos(seg: Array, at: float) -> float:
	if at < anim_hit:
		return lerpf(seg[0], seg[1], pow(clampf(at / anim_hit, 0.0, 1.0), 1.5))
	return lerpf(seg[1], seg[2], _eo((at - anim_hit) / maxf(anim_len - anim_hit, 0.05)))

func hit_flash(c := Color(1, 1, 1)) -> void:
	flash = 1.0
	for m in _mats:
		m.set_shader_parameter("flash_color", c)

var external_anim := false   # ハンド: Body が ap を直接動かす
func _process(delta: float) -> void:
	t += delta
	anim_t += delta
	if anim_len > 0.0 and anim_t >= anim_len:
		anim_len = 0.0
		anim = "idle"
	if flash > 0.0:
		flash = max(0.0, flash - delta * 7.0)
		for m in _mats:
			m.set_shader_parameter("flash", flash * 0.4)
		if face3d:
			face3d.mi.set_instance_shader_parameter("flash", flash * 0.4)
	if vrm and external_anim:
		if rigged:
			_rigged_tick(delta)
	elif vrm:
		_move_tick(delta)
		_vrm_anim()
		if rigged:
			_rigged_tick(delta)
	else:
		_pose(delta)

static func _eo(x: float) -> float:
	return 1.0 - pow(1.0 - clamp(x, 0.0, 1.0), 3.0)

func _pose(delta: float) -> void:
	var p := 0.0 if anim_len <= 0.0 else clamp(anim_t / anim_len, 0.0, 1.0)
	var k := 1.0 - exp(-delta * 20.0)
	var w: String = look.weapon
	var hy := _hip_y
	# 目標角度（度）。腕：x+ で前へ、z で横へ。肘・膝は曲げる量。
	var P := {
		"pelvis": Vector3.ZERO, "spine": Vector3.ZERO, "chest": Vector3.ZERO, "neck": Vector3.ZERO,
		"arm_l1": Vector3(0, 0, -6), "arm_l2": Vector3(12, 0, 0), "arm_r1": Vector3(0, 0, 6), "arm_r2": Vector3(12, 0, 0),
		"leg_l1": Vector3.ZERO, "leg_l2": Vector3.ZERO, "leg_r1": Vector3.ZERO, "leg_r2": Vector3.ZERO,
		"wpn": Vector3(-90, 0, 0),
	}
	var b := sin(t * 2.0)
	match anim:
		"idle":
			hy += b * 0.006
			P.chest = Vector3(b * 1.2, 0, 0)
			if stance:
				hy -= 0.05
				P.pelvis = Vector3(0, 20, 0); P.chest = Vector3(4, -15, 0); P.neck = Vector3(0, -8, 0)
				P.leg_l1 = Vector3(22, 0, -6); P.leg_l2 = Vector3(-24, 0, 0)
				P.leg_r1 = Vector3(-14, 0, 6); P.leg_r2 = Vector3(-18, 0, 0)
				match w:
					"sword":
						P.arm_r1 = Vector3(40, 0, 18); P.arm_r2 = Vector3(55, 0, 0); P.wpn = Vector3(-120, 0, 0)
						P.arm_l1 = Vector3(20, 0, -18); P.arm_l2 = Vector3(40, 0, 0)
					"rod":
						P.arm_r1 = Vector3(25, 0, 14); P.arm_r2 = Vector3(50, 0, 0); P.wpn = Vector3(-170, 0, 0)
						P.arm_l1 = Vector3(30, 0, -14); P.arm_l2 = Vector3(70, 0, 0)
					"gun":
						P.arm_r1 = Vector3(30, 0, 14); P.arm_r2 = Vector3(70, 0, 0); P.wpn = Vector3(-150, 0, 0)
						P.arm_l1 = Vector3(30, 0, -14); P.arm_l2 = Vector3(70, 0, 0)
					"fists":
						P.arm_r1 = Vector3(45, 0, 22); P.arm_r2 = Vector3(110, 0, 0)
						P.arm_l1 = Vector3(55, 0, -18); P.arm_l2 = Vector3(115, 0, 0)
			elif w == "rod":
				P.arm_r1 = Vector3(10, 0, 10); P.arm_r2 = Vector3(35, 0, 0); P.wpn = Vector3(-180, 0, 0)
		"run":
			var ph := t * 12.5
			var s := sin(ph) * run
			hy += (abs(cos(ph)) * 0.05 - 0.03) * run
			P.pelvis = Vector3(0, s * 6, 0)
			P.spine = Vector3(-12 * run, 0, 0)
			P.chest = Vector3(-4 * run, -s * 10, 0)
			P.leg_l1 = Vector3(s * 45, 0, 0); P.leg_r1 = Vector3(-s * 45, 0, 0)
			P.leg_l2 = Vector3(-(12 + 60 * max(0.0, -cos(ph))) * run, 0, 0)
			P.leg_r2 = Vector3(-(12 + 60 * max(0.0, cos(ph))) * run, 0, 0)
			P.arm_l1 = Vector3(-s * 45, 0, -10); P.arm_r1 = Vector3(s * 45, 0, 10)
			P.arm_l2 = Vector3(55, 0, 0); P.arm_r2 = Vector3(55, 0, 0)
			match w:
				"sword": P.arm_r1 = Vector3(-35 + s * 10, 0, 20); P.arm_r2 = Vector3(30, 0, 0); P.wpn = Vector3(-60, 0, 0)
				"rod": P.wpn = Vector3(-130, 0, 0)
				"gun": P.wpn = Vector3(-90, 0, 0)
		"atk1", "atk2", "atk3", "atk4":
			_attack_pose(P, w, int(anim.substr(3)), p)
			hy -= 0.06
		"cast":
			var s := sin(t * 8.0)
			P.arm_r1 = Vector3(70, 0, 30); P.arm_r2 = Vector3(20, 0, 0); P.wpn = Vector3(-200, 0, 0)
			P.arm_l1 = Vector3(80, 0, -35 + s * 6); P.arm_l2 = Vector3(10, 0, 0)
			P.chest = Vector3(-8, 0, 0); P.neck = Vector3(-8, 0, 0)
			P.leg_l1 = Vector3(10, 0, -5); P.leg_r1 = Vector3(-8, 0, 5)
		"release":
			var e := _eo(p * 2.5)
			P.arm_r1 = Vector3(lerp(150.0, 80.0, e), 0, 10); P.arm_r2 = Vector3(10, 0, 0); P.wpn = Vector3(-200 + 90 * e, 0, 0)
			P.arm_l1 = Vector3(85, 0, -20); P.arm_l2 = Vector3(0, 0, 0)
			P.chest = Vector3(10 * e, 0, 0)
			P.leg_l1 = Vector3(25, 0, 0); P.leg_l2 = Vector3(-20, 0, 0); P.leg_r1 = Vector3(-20, 0, 0)
		"shoot":
			var alt := int(anim_t * 12.0) % 2
			P.arm_r1 = Vector3(88 + (6 if alt == 0 else 0), 0, -4); P.arm_r2 = Vector3(0, 0, 0); P.wpn = Vector3(-180, 0, 0)
			P.arm_l1 = Vector3(88 + (6 if alt == 1 else 0), 0, 4); P.arm_l2 = Vector3(0, 0, 0)
			P.chest = Vector3(0, 0, 0)
			P.leg_l1 = Vector3(18, 0, -5); P.leg_l2 = Vector3(-15, 0, 0); P.leg_r1 = Vector3(-15, 0, 5)
		"wave":     # 魔神剣
			var e := _eo(p * 2.2)
			P.chest = Vector3(30 * e, 40 - 70 * e, 0)
			P.arm_r1 = Vector3(lerp(160.0, 20.0, e), 0, 25); P.arm_r2 = Vector3(10, 0, 0)
			P.leg_l1 = Vector3(40, 0, 0); P.leg_l2 = Vector3(-40, 0, 0); P.leg_r1 = Vector3(-30, 0, 0)
			hy -= 0.18 * e
		"rise":     # 虎牙破斬
			var e := _eo(p * 1.8)
			P.arm_r1 = Vector3(lerp(-20.0, 200.0, e), 0, 12); P.arm_r2 = Vector3(10, 0, 0)
			P.arm_l1 = Vector3(lerp(20.0, -30.0, e), 0, -30)
			P.spine = Vector3(lerp(20.0, -20.0, e), 0, 0)
			P.leg_l1 = Vector3(60 * sin(p * PI), 0, 0); P.leg_l2 = Vector3(-90 * sin(p * PI), 0, 0)
			P.leg_r1 = Vector3(10, 0, 0); P.leg_r2 = Vector3(-60 * sin(p * PI), 0, 0)
			hy += sin(p * PI) * 1.3
		"multi":    # 秋沙雨
			var s := sin(anim_t * 45.0)
			P.arm_r1 = Vector3(85 + s * 12, s * 10, 0); P.arm_r2 = Vector3(5, 0, 0); P.wpn = Vector3(-180, 0, 0)
			P.chest = Vector3(8, s * 6 - 10, 0)
			P.leg_l1 = Vector3(35, 0, 0); P.leg_l2 = Vector3(-35, 0, 0); P.leg_r1 = Vector3(-30, 0, 0)
			hy -= 0.12
		"burst":    # 獅子戦吼・掌底
			var e := _eo(p * 3.0)
			P.arm_r1 = Vector3(90, 0, 0); P.arm_r2 = Vector3(0, 0, 0)
			P.arm_l1 = Vector3(90 * e, 0, 0); P.arm_l2 = Vector3(0, 0, 0)
			P.chest = Vector3(12 * e, 0, 0)
			P.leg_l1 = Vector3(45 * e, 0, 0); P.leg_l2 = Vector3(-40 * e, 0, 0); P.leg_r1 = Vector3(-35 * e, 0, 0)
			hy -= 0.15 * e
		"upper":    # 昇覇拳
			var e := _eo(p * 1.8)
			P.arm_r1 = Vector3(lerp(20.0, 175.0, e), 0, 10); P.arm_r2 = Vector3(lerp(100.0, 10.0, e), 0, 0)
			P.spine = Vector3(-15 * e, 0, 0)
			hy += sin(p * PI) * 1.0
			P.leg_l1 = Vector3(70 * sin(p * PI), 0, 0); P.leg_l2 = Vector3(-100 * sin(p * PI), 0, 0)
		"kick":
			var e := sin(p * PI)
			P.pelvis = Vector3(0, -360.0 * _eo(p), 0)
			P.leg_r1 = Vector3(95 * e, 0, 30 * e); P.leg_r2 = Vector3(0, 0, 0)
			P.leg_l2 = Vector3(-20, 0, 0)
			P.arm_l1 = Vector3(30, 0, -60); P.arm_r1 = Vector3(30, 0, 60)
			hy += e * 0.25
		"dodge":
			var e := sin(p * PI)
			P.spine = Vector3(25 * e, 0, 0)
			P.leg_l1 = Vector3(60 * e, 0, 0); P.leg_l2 = Vector3(-110 * e, 0, 0)
			P.leg_r1 = Vector3(40 * e, 0, 0); P.leg_r2 = Vector3(-110 * e, 0, 0)
			P.arm_l1 = Vector3(50, 0, -20); P.arm_r1 = Vector3(50, 0, 20)
			hy -= 0.35 * e
		"hurt":
			var e = 1.0 - p
			P.spine = Vector3(-22 * e, 0, 0); P.neck = Vector3(-18 * e, 0, 0)
			P.arm_l1 = Vector3(-20, 0, -40 * e); P.arm_r1 = Vector3(-20, 0, 40 * e)
			P.leg_l2 = Vector3(-15, 0, 0); P.leg_r2 = Vector3(-15, 0, 0)
		"down":
			P.pelvis = Vector3(-85, 0, 0)
			P.leg_l2 = Vector3(-20, 0, 0); P.arm_l1 = Vector3(-30, 0, -50); P.arm_r1 = Vector3(-30, 0, 50)
			hy = 0.15
		"victory":
			var e := _eo(p * 2.0)
			P.pelvis = Vector3(0, 25, 0)
			P.chest = Vector3(-6, -20, 0); P.neck = Vector3(-5, -10, 0)
			match w:
				"sword": P.arm_r1 = Vector3(lerp(0.0, 165.0, e), 0, 25); P.arm_r2 = Vector3(10, 0, 0); P.wpn = Vector3(-180, 0, 0)
				"rod": P.arm_r1 = Vector3(160 * e, 0, 30); P.arm_r2 = Vector3(10, 0, 0); P.arm_l1 = Vector3(0, 0, -30)
				"gun": P.arm_r1 = Vector3(150 * e, 0, 20); P.arm_r2 = Vector3(60, 0, 0); P.wpn = Vector3(-180, 0, 0)
				"fists": P.arm_r1 = Vector3(170 * e, 0, 10); P.arm_r2 = Vector3(20, 0, 0); P.arm_l1 = Vector3(40, 0, -30); P.arm_l2 = Vector3(110, 0, 0)
			P.leg_l1 = Vector3(8, 0, -6); P.leg_r1 = Vector3(-6, 0, 8)
		"cheer":
			var s := abs(sin(t * 7.0))
			hy += s * 0.12
			P.arm_l1 = Vector3(170, 0, -20 - s * 15); P.arm_r1 = Vector3(170, 0, 20 + s * 15)
			P.arm_l2 = Vector3(10, 0, 0); P.arm_r2 = Vector3(10, 0, 0)
			P.neck = Vector3(-10, 0, sin(t * 3.5) * 10)
	pelvis.position.y = lerp(pelvis.position.y, hy, k)
	var snap := anim == "kick"
	_r(pelvis, P.pelvis, k, snap)
	_r(spine, P.spine, k)
	_r(chest, P.chest, k)
	_r(neck, P.neck, k)
	for key in ["arm_l1", "arm_l2", "arm_r1", "arm_r2", "leg_l1", "leg_l2", "leg_r1", "leg_r2"]:
		_r(j[key], _conv(key, P[key]), k)
	if weapon:
		_r(weapon, P.wpn, k)
	if weapon_l:
		_r(weapon_l, P.wpn, k)
	if skirt:
		var sk := Vector3(-(P.leg_l1.x + P.leg_r1.x) * 0.15 + run * 14.0, 0, 0)
		skirt.rotation_degrees = skirt.rotation_degrees.lerp(sk, k)
		skirt.scale = Vector3.ONE.lerp(Vector3(1.0 + run * 0.12, 1.0, 1.0 + run * 0.12), 1.0)

# 肘・膝：x を曲げ量として、肘は前（+x）、膝は後ろ（-x）に曲がる。腕の z は左右対称に符号を合わせる
func _conv(key: String, v: Vector3) -> Vector3:
	return v

func _r(n: Node3D, deg: Vector3, k: float, snap := false) -> void:
	if snap:
		n.rotation_degrees = deg
	else:
		n.rotation_degrees = n.rotation_degrees.lerp(deg, k)

func _attack_pose(P: Dictionary, w: String, n: int, p: float) -> void:
	var e := _eo(p * 1.7)
	P.leg_l1 = Vector3(35, 0, -4); P.leg_l2 = Vector3(-35, 0, 0); P.leg_r1 = Vector3(-28, 0, 4); P.leg_r2 = Vector3(-10, 0, 0)
	match w:
		"sword":
			match n:
				1:  # 右上から左下へ袈裟斬り
					P.chest = Vector3(10 * e, lerp(45.0, -50.0, e), 0)
					P.arm_r1 = Vector3(lerp(150.0, 50.0, e), 0, lerp(40.0, -10.0, e)); P.arm_r2 = Vector3(15, 0, 0); P.wpn = Vector3(-90, 0, 0)
					P.arm_l1 = Vector3(20, 0, -30)
				2:  # 左から右へ逆袈裟
					P.chest = Vector3(5, lerp(-55.0, 45.0, e), 0)
					P.arm_r1 = Vector3(lerp(60.0, 110.0, e), 0, lerp(-30.0, 60.0, e)); P.arm_r2 = Vector3(20, 0, 0); P.wpn = Vector3(-100, 0, 0)
					P.arm_l1 = Vector3(30, 0, -40)
				_:  # 突き
					P.chest = Vector3(15 * e, -25, 0)
					P.arm_r1 = Vector3(85, 0, lerp(30.0, 0.0, e)); P.arm_r2 = Vector3(lerp(90.0, 0.0, e), 0, 0); P.wpn = Vector3(-180, 0, 0)
					P.arm_l1 = Vector3(-30, 0, -40)
					P.leg_l1 = Vector3(55, 0, 0); P.leg_l2 = Vector3(-50, 0, 0)
		"rod":
			P.chest = Vector3(0, lerp(40.0, -40.0, e) * (1 if n % 2 == 1 else -1), 0)
			P.arm_r1 = Vector3(lerp(130.0, 60.0, e), 0, 20); P.arm_r2 = Vector3(20, 0, 0); P.wpn = Vector3(-140, 0, 0)
			P.arm_l1 = Vector3(40, 0, -30)
		"gun":
			var side := "arm_r1" if n % 2 == 1 else "arm_l1"
			P.arm_r1 = Vector3(85, 0, -4); P.arm_l1 = Vector3(85, 0, 4)
			P.arm_r2 = Vector3(0, 0, 0); P.arm_l2 = Vector3(0, 0, 0)
			P[side] = P[side] + Vector3(18 * (1.0 - e), 0, 0)
			P.wpn = Vector3(-180, 0, 0)
			P.chest = Vector3(0, 8 if n % 2 == 1 else -8, 0)
		"fists":
			var right := n % 2 == 1
			P.chest = Vector3(8, (-35.0 if right else 35.0) * e, 0)
			if n == 4:
				P.arm_r1 = Vector3(lerp(40.0, 160.0, e), 0, 10); P.arm_r2 = Vector3(lerp(110.0, 10.0, e), 0, 0)
				P.arm_l1 = Vector3(50, 0, -20); P.arm_l2 = Vector3(110, 0, 0)
			elif right:
				P.arm_r1 = Vector3(88, 0, -6); P.arm_r2 = Vector3(lerp(110.0, 0.0, e), 0, 0)
				P.arm_l1 = Vector3(55, 0, -18); P.arm_l2 = Vector3(115, 0, 0)
			else:
				P.arm_l1 = Vector3(88, 0, 6); P.arm_l2 = Vector3(lerp(110.0, 0.0, e), 0, 0)
				P.arm_r1 = Vector3(55, 0, 18); P.arm_r2 = Vector3(115, 0, 0)

# 武器先端のワールド座標（エフェクト用）
func tip() -> Vector3:
	if weapon and look.weapon == "sword":
		return weapon.to_global(Vector3(0, -0.95, 0))
	if weapon and look.weapon == "rod":
		return weapon.to_global(Vector3(0, -0.82, 0))
	if weapon:
		return weapon.to_global(Vector3(0, -0.26, 0))
	return j["arm_r_hand"].global_position

func muzzle(left := false) -> Vector3:
	var g: Node3D = weapon_l if left and weapon_l else weapon
	if g:
		return g.to_global(Vector3(0, -0.21 if vrm else -0.26, 0))
	return global_position + Vector3(0, 1.3, 0)
