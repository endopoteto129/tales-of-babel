# 第2層「異形の街」の試作（グレーボックス）：壁の外の野で戦い、大門をくぐると魔物の来ない街。
# 北西に広場、北東に歌の舞台（ボス）。歩き・仲間・群れ・焚き火・戦闘への切り替えは field.gd を使う。
extends "res://scripts/field/field.gd"

const WALL_Z := 4.0          # 街の南の城壁
const GATE_HALF := 3.0
const TOWN := Rect2(-38, -38, 76, 42)    # 城壁の内側（石畳）
const PLAZA := Vector3(-14, 0, -16)
const STAGE := Vector3(18, 0, -24)
const STAGE_R := 6.0
const STAGE_H := 0.5

var blocks: Array = []       # 歩けない四角（城壁・家）Rect2

func _init() -> void:
	FLOOR = 2
	FLOOR_NAME = "第2層　異形の街"
	GOAL_TEXT = "目的：歌声のする舞台へ向かう"
	START = Vector3(0, 0, 32)
	CAMP = Vector3(-26, 0, -6)
	# 敵は仮置き：ウィスプ→コウモリ、はぐれ異形→ゴーレム/狼、歌姫→巨獣（素材が入ったら差し替え）
	GROUPS = {
		"f2_wisps": {"pos": Vector3(8, 0, 20), "waves": [{"label": "ENCOUNTER", "enemies": ["golem", "bat", "bat"]}], "aggro": 7.0, "tutorial": 3},
		"f2_ikei": {"pos": Vector3(-16, 0, 16), "waves": [{"label": "ENCOUNTER", "enemies": ["golem", "bat"]}], "aggro": 7.0},
		"f2_mix": {"pos": Vector3(22, 0, 14), "waves": [{"label": "ENCOUNTER", "enemies": ["wolf", "bat", "golem"]}], "aggro": 7.0},
		"f2_alley": {"pos": Vector3(12, 0, -12), "waves": [{"label": "ENCOUNTER", "enemies": ["golem", "golem"]}], "aggro": 5.0},
		"g_boss": {"pos": STAGE, "waves": [{"label": "BOSS", "enemies": ["beast"]}], "aggro": 9.0},
	}
	SKIT = {
		"title": "魔術の講義",
		"lines": [
			["angie", "――つまり！　魔術とは、体内の魔力腺で魔素に『命令』を与える技術なのよ！"],
			["nine", "すぴー……"],
			["angie", "寝てる！？"],
			["sona", "三十分も講義が続けば、子供じゃなくても寝るわよ"],
			["ren", "……俺も少し寝てた"],
			["pots", "講義内容を記録。要約、『魔術はかっこいい』。以上"],
			["angie", "要約が雑！　……でも合ってる！"],
		],
	}

func _floor_flags() -> void:
	# 加入の場面ができるまでは、第2層に入った時点でアンジーとソナが仲間（試作）
	Game.flags["join_angie"] = true
	Game.flags["join_sona"] = true

func _terrain_setup() -> void:
	Arena.mood = _dusk
	Arena.height = Callable()
	Arena.steep = Callable()
	Arena.bare_rects = [TOWN.grow(1.5)]
	Arena.prop_clear = []
	Arena.grass_clear = []

# 紫の夕暮れ：低い西日、紫の空と霞
static func _dusk(e: Environment, sun: DirectionalLight3D) -> void:
	sun.rotation_degrees = Vector3(-16, -62, 0)
	sun.light_color = Color(1.0, 0.62, 0.45)
	sun.light_energy = 1.25
	e.ambient_light_color = Color(0.55, 0.45, 0.72)
	e.fog_light_color = Color(0.62, 0.5, 0.68)
	e.fog_density = 0.0038
	# 夕暮れの低い光だと体積フォグの格子が四角く浮くので、この層では使わない
	e.volumetric_fog_enabled = false
	if e.sky and e.sky.sky_material is ShaderMaterial:
		var sm := e.sky.sky_material as ShaderMaterial
		sm.set_shader_parameter("top_col", Color(0.16, 0.12, 0.34))
		sm.set_shader_parameter("mid_col", Color(0.42, 0.3, 0.55))
		sm.set_shader_parameter("horizon_col", Color(1.0, 0.62, 0.5))
		sm.set_shader_parameter("cloud_lit", Color(1.0, 0.72, 0.6))
		sm.set_shader_parameter("cloud_shade", Color(0.45, 0.36, 0.58))

func _stage() -> void:
	var stone := Toon.mat(Color(0.5, 0.46, 0.52), 0.012)
	var stone_d := Toon.mat(Color(0.38, 0.34, 0.42), 0.012)
	var paving := Toon.mat(Color(0.46, 0.42, 0.44), 0.0)
	var root := Node3D.new()
	add_child(root)
	# 石畳（街の中）
	var pv := Toon.part(root, Toon.box(Vector3(TOWN.size.x, 0.1, TOWN.size.y)), paving, Vector3(TOWN.get_center().x, 0.0, TOWN.get_center().y))
	pv.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 城壁：南（大門のすき間あり）・東・西・北
	var H := 7.0
	var T := 1.4
	_wall(root, Vector2(TOWN.position.x - T, WALL_Z), Vector2(-GATE_HALF, WALL_Z), T, H, stone)
	_wall(root, Vector2(GATE_HALF, WALL_Z), Vector2(TOWN.end.x + T, WALL_Z), T, H, stone)
	_wall(root, Vector2(TOWN.position.x - T * 0.5, TOWN.position.y - T), Vector2(TOWN.position.x - T * 0.5, WALL_Z), T, H, stone)
	_wall(root, Vector2(TOWN.end.x + T * 0.5, TOWN.position.y - T), Vector2(TOWN.end.x + T * 0.5, WALL_Z), T, H, stone)
	_wall(root, Vector2(TOWN.position.x - T, TOWN.position.y - T * 0.5), Vector2(TOWN.end.x + T, TOWN.position.y - T * 0.5), T, H, stone)
	# 大門：両脇の塔と、上をつなぐアーチ
	for sx in [-1.0, 1.0]:
		var tx: float = sx * (GATE_HALF + 1.2)
		Toon.part(root, Toon.box(Vector3(2.6, 9.5, 2.6)), stone_d, Vector3(tx, 4.75, WALL_Z))
		Toon.part(root, Toon.box(Vector3(3.0, 0.5, 3.0)), stone, Vector3(tx, 9.7, WALL_Z))
		blocks.append(Rect2(tx - 1.5, WALL_Z - 1.5, 3.0, 3.0))
	Toon.part(root, Toon.box(Vector3(GATE_HALF * 2.0 + 0.4, 1.6, 1.8)), stone_d, Vector3(0, 7.6, WALL_Z))
	# 家並み：門から広場への大通りと、舞台へ抜ける裏通りの両側
	var rng := RandomNumberGenerator.new()
	rng.seed = 202
	var houses := [
		Vector3(-7, 0, -2), Vector3(-7, 0, -9), Vector3(7, 0, -2), Vector3(7, 0, -8.5),
		Vector3(-24, 0, -28), Vector3(-30, 0, -20), Vector3(-4, 0, -27), Vector3(-30, 0, -32),
		Vector3(6, 0, -18), Vector3(18, 0, -6), Vector3(26, 0, -10), Vector3(30, 0, -32), Vector3(5, 0, -32),
		Vector3(-18, 0, -2), Vector3(26, 0, 0),
	]
	for hp in houses:
		_house(root, hp, rng)
	_fountain(root, PLAZA)
	_song_stage(root, STAGE)

func _wall(root: Node3D, a: Vector2, b: Vector2, t: float, h: float, m: Material) -> void:
	var c := (a + b) * 0.5
	var size := Vector3(abs(b.x - a.x) + (t if a.x == b.x else 0.0), h, abs(b.y - a.y) + (t if a.y == b.y else 0.0))
	Toon.part(root, Toon.box(size), m, Vector3(c.x, h * 0.5, c.y))
	# 上の歯（胸壁）
	var along := Vector2(b - a).normalized()
	var L := a.distance_to(b)
	var k := 0.0
	while k < L:
		var p := a + along * k
		Toon.part(root, Toon.box(Vector3(0.9 if a.y == b.y else t, 0.8, t if a.y == b.y else 0.9)), m, Vector3(p.x, h + 0.4, p.y))
		k += 1.8
	blocks.append(Rect2(c.x - size.x * 0.5, c.y - size.z * 0.5, size.x, size.z))

# 家：塗り壁の箱に切妻屋根、窓に灯り
func _house(root: Node3D, p: Vector3, rng: RandomNumberGenerator) -> void:
	var w := rng.randf_range(4.5, 6.5)
	var d := rng.randf_range(4.0, 5.5)
	var h := rng.randf_range(3.2, 4.6)
	var wall_c: Color = [Color(0.62, 0.55, 0.62), Color(0.58, 0.52, 0.48), Color(0.52, 0.5, 0.6)][rng.randi() % 3]
	var roof_c: Color = [Color(0.42, 0.2, 0.24), Color(0.28, 0.24, 0.4), Color(0.36, 0.28, 0.22)][rng.randi() % 3]
	var hn := Node3D.new()
	hn.position = p
	root.add_child(hn)
	Toon.part(hn, Toon.box(Vector3(w, h, d)), Toon.mat(wall_c, 0.012), Vector3(0, h * 0.5, 0))
	# 切妻屋根：三角柱（棟は家の幅方向）。軒を少し張り出す
	var roof := PrismMesh.new()
	roof.size = Vector3(d + 0.9, 1.7, w + 0.5)
	Toon.part(hn, roof, Toon.mat(roof_c, 0.012), Vector3(0, h + 0.85, 0), Vector3(0, 90, 0))
	# 窓の灯り
	var lit := Toon.mat(Color(1.0, 0.78, 0.45), 0.0, 1.2)
	for sx in [-0.28, 0.28]:
		Toon.part(hn, Toon.box(Vector3(0.7, 0.9, 0.06)), lit, Vector3(w * sx, h * 0.55, d * 0.5 + 0.02))
	blocks.append(Rect2(p.x - w * 0.5, p.z - d * 0.5, w, d))

func _fountain(root: Node3D, c: Vector3) -> void:
	var stone := Toon.mat(Color(0.6, 0.56, 0.62), 0.012)
	Toon.part(root, Toon.cyl(3.0, 3.2, 0.7, 24), stone, c + Vector3(0, 0.35, 0))
	var water := Toon.mat(Color(0.35, 0.6, 0.75), 0.0, 0.15)
	Toon.part(root, Toon.cyl(2.7, 2.7, 0.1, 24), water, c + Vector3(0, 0.62, 0))
	Toon.part(root, Toon.cyl(0.35, 0.5, 2.2, 10), stone, c + Vector3(0, 1.4, 0))
	Toon.part(root, Toon.cyl(1.1, 0.6, 0.35, 16), stone, c + Vector3(0, 2.4, 0))
	blocks.append(Rect2(c.x - 3.3, c.z - 3.3, 6.6, 6.6))

# 歌の舞台：円い石の壇と、光る水晶柱3本（ボス戦で「詠唱を止める」的になる予定）
func _song_stage(root: Node3D, c: Vector3) -> void:
	Toon.part(root, Toon.cyl(STAGE_R, STAGE_R + 0.3, STAGE_H, 32), Toon.mat(Color(0.55, 0.5, 0.62), 0.012), c + Vector3(0, STAGE_H * 0.5, 0))
	var crystal := Toon.mat(Color(0.55, 0.8, 1.0), 0.01, 0.9)
	for i in 3:
		var a := TAU * i / 3.0 + PI * 0.5
		var p := c + Vector3(cos(a), 0, sin(a)) * (STAGE_R - 1.0)
		Toon.part(root, Toon.cyl(0.0, 0.45, 3.2, 6), crystal, p + Vector3(0, STAGE_H + 1.6, 0), Vector3(0, i * 20.0, 0))
		pass  # 点光源は置かない（このGPU経路では四角いムラが出る）。水晶は自発光だけで光らせる

func _walkable(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	for r in blocks:
		if (r as Rect2).grow(0.35).has_point(p):
			return false
	return true

func _walk_y(x: float, z: float) -> float:
	return STAGE_H if Vector2(x - STAGE.x, z - STAGE.z).length() < STAGE_R else 0.0

func _auto_next() -> String:
	if not Game.camped: return "camp"
	return "g_boss"

func _after_battle() -> void:
	if Game.defeated.get("g_boss", false):
		_banner("第2層　試作ここまで")

func _auto_route(goal: Vector3, from: Vector3) -> Vector3:
	var inside_goal := goal.z < WALL_Z
	var inside_me := from.z < WALL_Z
	if inside_goal != inside_me:
		# 大門を通る：門の前（外側/内側）へ寄ってから抜ける
		var near := Vector3(0, 0, WALL_Z + (3.0 if not inside_me else -3.0))
		if abs(from.x) > 1.0 and abs(from.z - WALL_Z) < 6.0 or from.distance_to(near) > 1.0 and abs(from.x) > 1.0:
			return near
		return Vector3(0, 0, WALL_Z + (-4.0 if not inside_me else 4.0))
	return goal
