# 第1層「塔の草原」のフィールド試作：レンを歩かせ、仲間が後ろをついてくる。
# 敵の群れ（シンボル）に触れると戦闘へ切り替わり、勝つと元の場所へ戻る。焚き火でスキット。
extends Node3D

const D := preload("res://data/battle_data.gd")

const LIMIT := 44.0
# 層ごとに変わる値は var（第2層以降は field2.gd などが _init で上書きする）
var START := Vector3(-3.5, 0, 41.5)   # 本道の上から歩き出す
var CAMP := Vector3(4, 0, 15.5)
var FLOOR_NAME := "第1層　塔の草原"
var FLOOR := 1
var GOAL_TEXT := "目的：草原の北にいる巨獣を倒す"
# 群れ：位置・編成（戦闘側の wave と同じ形）・見張りの半径
# tutorial: 最初の2戦は操作ガイドつき（1=攻撃・術技・ロック、2=回避・ブースト・交代・連携）
var GROUPS := {
	# 本道（南の入口 → 北の寝床）。配置は Level1 の道と広場に合わせる
	"g_tut1": {"pos": Vector3(-5, 0, 27), "waves": [{"label": "ENCOUNTER", "enemies": ["wolf", "wolf"]}], "aggro": 6.0, "tutorial": 1},
	"g_wolves": {"pos": Vector3(-8, 0, 0), "waves": [{"label": "ENCOUNTER", "enemies": ["wolf", "bat", "wolf"]}], "aggro": 8.0, "tutorial": 2},
	"g_path": {"pos": Vector3(-7.5, 0, -11), "waves": [{"label": "ENCOUNTER", "enemies": ["wolf", "bat"]}], "aggro": 7.0},
	# 脇道の宝箱を守る見張り（宝箱の手前に陣取る）
	"g_golem": {"pos": Vector3(27, 0, 26.5), "waves": [{"label": "ENCOUNTER", "enemies": ["golem", "wolf"]}], "aggro": 8.0},
	"g_ramp": {"pos": Vector3(11.5, 0, 3.8), "waves": [{"label": "ENCOUNTER", "enemies": ["bat", "bat"]}], "aggro": 6.5},
	"g_west": {"pos": Vector3(-30, 0, -3), "waves": [{"label": "ENCOUNTER", "enemies": ["wolf", "wolf", "bat"]}], "aggro": 8.0},
	"g_boss": {"pos": Vector3(-10, 0, -42.5), "waves": [{"label": "BOSS", "enemies": ["beast"]}], "aggro": 11.0},
}
# 焚き火の座席：丸太(2人がけ/1人がけ)と、ナインの切り株。a=火から見た角度、top=座面の高さ
# 寄り道：高台の宝箱と見晴らし（Terrain の高台の上）
const CHEST := Vector3(31.5, 0, 2.0)
# 宝箱：位置・向き（錠前の向き）・中身
const CHESTS := {
	# face：錠前を向ける先（道から近づいてくる側）
	"chest_hill": {"pos": Vector3(31.5, 0, 2.0), "face": Vector2(26, 4.5), "item": "ライフボトル ×2"},
	"chest_east": {"pos": Vector3(34.5, 0, 29.5), "face": Vector2(28, 26), "item": "オレンジグミ ×3"},
	"chest_west": {"pos": Vector3(-37.5, 0, 6.0), "face": Vector2(-33, 0), "item": "スタイルの書「疾風」"},
}
const VIEW := Vector3(29.0, 0, -0.6)
# テスト用の歩く道順（--fieldgo=hill / bridge）
const AUTO_PATHS := {
	"hill": [Vector3(9, 0, 8), Vector3(12, 0, 5), Vector3(24, 0, 5), Vector3(31.5, 0, 3.3), Vector3(29.0, 0, 0.4)],
	"bridge": [Vector3(-6, 0, -12), Vector3(-4, 0, -17), Vector3(-4, 0, -26)],
}
const SEAT_R := 2.4
const SEATS := [
	{"who": ["ren", "angie"], "a": PI * 0.62, "top": 0.5},
	{"who": ["john"], "a": PI * 0.98, "top": 0.56},
	{"who": ["sona"], "a": PI * 0.26, "top": 0.44},
	{"who": ["nine"], "a": PI * 1.32, "top": 0.33, "stump": true},
]
# 座りモーション(UAL Sitting_Idle)で、足元から腰までの高さ(m)
const HIPS := {"ren": 0.6, "angie": 0.59, "john": 0.66, "sona": 0.54, "nine": 0.43}
var SKIT := {
	"title": "塔の中の空",
	"lines": [
		["nine", "ねえレン、ここって塔の中なんだよね？　なんで空があるの？"],
		["pots", "当機の観測では、天井までおよそ四百メートル。あの青は光の層です"],
		["nine", "作り物の空なんだ……。でも、きれい！"],
		["ren", "……空が本物かどうかは、どうでもいい。上に行けば分かる"],
		["nine", "レンって、いつもそういう言い方するよね"],
		["ren", "……そうか"],
		["pots", "補足。上層へ続く光の柱は、北にいる巨獣の縄張りの先です"],
		["ren", "なら、そいつを片付けるまでだ"],
	],
}

var cam: Camera3D
var post: ShaderMaterial
var cam_yaw := 0.0
var cam_pitch := -0.3
var cam_dist := 6.2
var cam_hidden := []   # カメラに近すぎて一時的に消している仲間
var cam_now := 6.2   # 地形や茂みをよけて縮めた、いまの距離
var cam_focus := Vector3.ZERO
var cam_free_t := 0.0
var party: Array = []          # Humanoid（先頭がレン）
var roster: Array = []         # party と同じ順のキャラid
var pots: Creature
var nine: Humanoid
const HELD := Vector3(0, -1.0, 0.34)   # 背中から掴まれ、頭と体が爪の前に見える位置
var beast: Creature            # ナイン救出の場面だけに出る、弱った巨獣
var nine_held := false
var trail: Array = []          # レンの足跡（ついてくる仲間用）
var symbols := {}              # id -> {node, home, members:[Creature]}
var state := "walk"            # walk / skit / leaving
var ui: CanvasLayer
var prompt: Label
var skit_box: Panel
var skit_accent: ColorRect
var skit_name: Label
var skit_text: Label
var skit_face: TextureRect
var skit_i := -1
var skit_wait := 0.0
var fire_light: OmniLight3D
var t := 0.0
var auto := false
var auto_goal := ""            # テスト：camp → g_wolves の順に歩く
var auto_step := 0
var auto_stuck := 0.0
var auto_last := Vector3.ZERO
var auto_side_t := 0.0
var auto_side_k := 1.0
var chest_lids := {}           # 宝箱id -> ふたのノード
var viewed := false
var font_b: Font = preload("res://assets/fonts/NotoSansJP-Bold.ttf")

func _ready() -> void:
	Fx.root = self
	auto = Game.test_mode != "" and Game.test_mode != "play"
	var test_rescue := "--rescue" in OS.get_cmdline_user_args() and FLOOR == 1
	for k in AUTO_PATHS:
		if ("--fieldgo=" + k) in OS.get_cmdline_user_args():
			# 道順のテストでは群れを片付けた状態にする
			for id in GROUPS:
				if id == "g_boss":
					continue
				Game.defeated[id] = true
	if test_rescue:
		Game.defeated["g_boss"] = true
	if "--fromhill" in OS.get_cmdline_user_args() and FLOOR == 1 and not Game.defeated.has("chest_hill"):
		# テスト：高台の見晴らしの後から（巨獣までの道のりだけ確かめる）
		for id in ["g_tut1", "g_wolves", "g_ramp", "chest_hill"]:
			Game.defeated[id] = true
		Game.camped = true
		Game.field_pos = VIEW + Vector3(0, 4.5, 0.5)
		Game.has_field_pos = true
	Arena.clear_zones = [[Vector2(START.x, START.z), 6.0], [Vector2(CAMP.x, CAMP.z), 6.5]]
	for id in GROUPS:
		var gp: Vector3 = GROUPS[id].pos
		Arena.clear_zones.append([Vector2(gp.x, gp.z), 9.0 if id == "g_boss" else 6.0])
	Game.floor_no = FLOOR
	_terrain_setup()
	Arena.battle_ring = false
	Arena.theme = "meadow"
	Arena.build(self)
	Arena.grass_clear = []
	Arena.prop_clear = []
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
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):   # テスト用：歩き出す場所 --at=x,z
			var xz := a.substr(5).split(",")
			start = Vector3(float(xz[0]), 0, float(xz[1]))
	if Game.has_field_pos:
		start = Game.field_pos
		cam_yaw = Game.field_yaw
	_floor_flags()
	roster = Game.party()
	for i in roster.size():
		var h := Humanoid.new().setup(roster[i])
		add_child(h)
		h.position = start + Vector3(0, 0, 1.4 * i).rotated(Vector3.UP, cam_yaw)
		h.rotation.y = cam_yaw
		party.append(h)
	nine = Humanoid.new().setup("nine")
	add_child(nine)
	nine.position = start + Vector3(-0.8, 0, 3.2).rotated(Vector3.UP, cam_yaw)
	pots = Creature.new().setup("pots")
	add_child(pots)
	pots.position = start + Vector3(1.0, 0, 2.0).rotated(Vector3.UP, cam_yaw)
	for i in 30:
		trail.append(start + Vector3(0, 0, 0.25 * i).rotated(Vector3.UP, cam_yaw))
	for n in party + [nine, pots]:
		(n as Node3D).position.y = _walk_y(n.position.x, n.position.z)
	# キャラは別レイヤーへ：地面に落とす土や影のデカールがキャラに映り込まないように（戦闘の actor.gd と同じ）
	for n in party + [nine, pots]:
		_layer2(n)
	_camp()
	_stage()
	_symbols()
	_ui()
	cam_focus = party[0].global_position + Vector3(0, 1.4, 0)
	Game.bgm("field1", -10)
	if Game.has_field_pos:
		Fx.flash_in(0.5)
		_toast("戦闘に勝利した")
		if FLOOR == 1 and Game.defeated.get("g_boss", false) and not Game.flags.get("f1_clear", false):
			_rescue.call_deferred()
		else:
			_after_battle()
	elif not test_rescue:
		_banner(FLOOR_NAME)
	if test_rescue:
		_rescue.call_deferred()
	if auto:
		var g := ""
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--fieldgo="):
				g = a.substr(10)
		auto_goal = g if g != "" else _auto_next()

# ---------------- 層ごとの差し替え口（第1層の中身）
func _terrain_setup() -> void:
	Arena.mood = Callable()
	Arena.bare_rects = []
	# 草を生やさない所：焚き火のまわりと、巨獣の踏み荒らした寝床（救出の芝居の舞台）
	var bp0: Vector3 = GROUPS.g_boss.pos
	Arena.grass_clear = [[Vector2(CAMP.x, CAMP.z), 4.2], [Vector2(bp0.x, bp0.z + 4.0), 7.5]]
	# 起伏：川と高台。坂・橋のたもと・高台の上には木や岩を置かない
	Arena.height = Terrain.ground
	Arena.steep = Terrain.slope
	# 崖の面に草を生やさないのは高台のまわりだけ（谷の斜面には草も木も生える）
	Arena.steep = func(x: float, z: float) -> float:
		return Terrain.slope(x, z) if Vector2(x, z).distance_to(Terrain.HILL) < Terrain.HILL_R + 3.0 else 0.0
	var bc := Terrain.river_c(Terrain.BRIDGE_X)
	for c in [Vector2(11, 5), Vector2(14, 5), Vector2(18, 5), Vector2(22, 5), Terrain.HILL, Vector2(Terrain.BRIDGE_X, bc + 7.0), Vector2(Terrain.BRIDGE_X, bc - 7.0)]:
		Arena.clear_zones.append([c, 4.0 if c != Terrain.HILL else 7.5])
	for id in CHESTS:
		var cp: Vector3 = CHESTS[id].pos
		Arena.clear_zones.append([Vector2(cp.x, cp.z), 2.5])
	# 見晴らしの場面の視界：高台の縁から橋と寝床、そして見上げる光の柱の方向へ、木を置かない帯
	var vp := Vector2(VIEW.x, VIEW.z)
	Arena.clear_zones.append([vp + Vector2(0, 2.0), 12.5])   # カメラの左右に木の枝がかぶらないよう、高台の縁のまわりも空ける
	for tgt in [Vector2(-4, -20), Vector2(-10, -42), Vector2(28.0, -142.0)]:
		var dir: Vector2 = (tgt - vp).normalized()
		for k in 8:
			Arena.clear_zones.append([vp + dir * (4.0 + k * 4.0), 5.5])
	Arena.prop_clear = [[Terrain.HILL, Terrain.HILL_R + 2.0]]
	# 木・岩・茂みは道の上に置かない（道の外の斜面だけ）
	Arena.solid_ok = func(x: float, z: float) -> bool:
		return Level1.off(x, z) > 2.0   # 当たり判定の半径ぶん、道の縁から離す
	Arena.trail = Level1.trail
	Arena.grass_h = func(x: float, z: float) -> float:
		return lerp(0.55, 1.0, smoothstep(-0.5, 2.5, Level1.off(x, z)))
	Arena.trail_tex = Level1.trail_texture()

func _stage() -> void:
	_river()
	_bridge()
	_hill()
	_forest()
	_floaters()
	for id in ["chest_east", "chest_west"]:
		_chest(self, id)
	var lair := Node3D.new()
	lair.position = GROUPS.g_boss.pos + Vector3(0, 0, 4.0)
	add_child(lair)
	_dirt(lair, 17.0)
	# 巣の奥（北側）に獲物のあばら骨：遠くからでも「ここに何かいる」と分かる目印
	preload("res://scripts/lair.gd").ribs(self, GROUPS.g_boss.pos, 8.5, 6, 5.5, PI * 1.12, PI * 1.88)

func _after_battle() -> void:
	pass

# 物語の途中で仲間が加わる：フィールドの一行に足す（戦闘は次から一緒）
func _join(h: Humanoid, cid: String) -> void:
	Game.flags["join_" + cid] = true
	if not roster.has(cid):
		roster.append(cid)
		party.append(h)
	_layer2(h)

# 層に入った時点の加入状況など（第2層は入口でアンジー、広場でソナ）
func _floor_flags() -> void:
	pass

# 自動テストの道選び（層ごとに、壁や門を回り込む）
func _auto_route(goal: Vector3, from: Vector3) -> Vector3:
	if FLOOR != 1:
		return goal
	# 道の点の網をたどる：今いる区間の先の点へ
	var path := Level1.route(Vector2(from.x, from.z), Vector2(goal.x, goal.z))
	var p := Vector2(from.x, from.z)
	# 道の点のうち、まっすぐ歩いて行ける（途中がすべて歩ける）いちばん先の点を目指す
	var pick := -1
	for k in mini(path.size(), 5):
		if _clear_line(p, path[k]):
			pick = k
	if pick < 0:
		# どの点へもまっすぐ行けない（道の縁に引っかかった）：いったん道の中心へ戻る
		var c := Level1.nearest_center(p)
		if p.distance_to(c) > 0.8:
			return Vector3(c.x, 0, c.y)
		pick = 0
	# 経由点に着いたのに先が見通せない（岩などが線上にある）ときは、次の点へ進めて迂回は押し出しに任せる
	if pick == 0 and path.size() > 1 and p.distance_to(path[0]) < 1.0:
		pick = 1
	path = path.slice(pick)
	var w: Vector2 = path[0]
	return Vector3(w.x, 0, w.y)

func _walkable(x: float, z: float) -> bool:
	return Terrain.walkable(x, z)

func _walk_y(x: float, z: float) -> float:
	return Terrain.walk_y(x, z)

func _clear_line(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 0.5) + 1
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		if not _walkable(q.x, q.y):
			return false
		for o in Arena.obstacles:
			# 目的の点そのものが障害物（宝箱など）の中にあるときは、その障害物は数えない
			if b.distance_to(o[0]) < float(o[1]) + 0.6:
				continue
			if q.distance_to(o[0]) < float(o[1]) + 0.4:
				return false
	return true

# ---------------- 舞台
func _camp() -> void:
	var root := Node3D.new()
	root.position = CAMP
	add_child(root)
	var wood := _bark()
	# 焚き火を囲む石
	for k in 9:
		var a := TAU * k / 9.0 + 0.2
		var pb := (load(Arena.NAT + ["Pebble_Round_1", "Pebble_Round_2", "Pebble_Square_1"][k % 3] + ".gltf") as PackedScene).instantiate() as Node3D
		pb.position = Vector3(cos(a) * 0.62, -0.02, sin(a) * 0.62)
		pb.rotation.y = a * 2.3
		pb.scale = Vector3.ONE * (1.6 + 0.3 * sin(k * 1.7))
		root.add_child(pb)
	for k in 4:
		var log := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.09; cm.bottom_radius = 0.1; cm.height = 0.9
		log.mesh = cm
		log.material_override = wood
		log.rotation = Vector3(PI * 0.5 - 0.35, k * PI * 0.5, 0)
		log.position = Vector3(0, 0.18, 0)
		root.add_child(log)
	# 座る丸太と切り株。高さは座りモーションの腰の高さに合わせて座る人ごとに変える（tools/sit_probe で測定）
	for st in SEATS:
		var seat := MeshInstance3D.new()
		var top: float = st.top
		var a: float = st.a
		var sm := CylinderMesh.new()
		if st.get("stump", false):
			sm.top_radius = 0.26; sm.bottom_radius = 0.3; sm.height = top
			seat.mesh = sm
			seat.position = Vector3(cos(a), 0, sin(a)) * SEAT_R + Vector3(0, top * 0.5, 0)
		else:
			var r := top * 0.5
			sm.top_radius = r * 0.95; sm.bottom_radius = r; sm.height = 1.0 + 0.7 * (st.who.size() - 1)
			seat.mesh = sm
			seat.position = Vector3(cos(a), 0, sin(a)) * SEAT_R + Vector3(0, r, 0)
			# 丸太は火を囲む円の接線方向に寝かせる（円柱の軸Yを接線へ）
			var tang := Vector3(-sin(a), 0, cos(a))
			seat.basis = Basis.looking_at(tang) * Basis(Vector3.RIGHT, PI * 0.5)
		seat.material_override = wood
		seat.position.y -= 0.05   # 少し地面に沈めて置いた重みを出す
		root.add_child(seat)
		# 丸太・切り株の下の接地影
		var sp := Vector3(cos(a), 0, sin(a)) * SEAT_R
		if st.get("stump", false):
			_blob(root, 0.45, sp)
		else:
			var dc_parent := Node3D.new()
			dc_parent.position = sp
			dc_parent.rotation.y = -a - PI * 0.5   # 長い影を丸太の向き（接線）にそろえる
			root.add_child(dc_parent)
			_blob(dc_parent, 0.42, Vector3.ZERO, 1.0 + 0.7 * st.who.size())
	_dirt(root, 6.0, 0.6)
	_blob(root, 0.85)
	# 炎：揺らめく炎のシェーダーを大小重ね、少しずつずらして立体に見せる（外側→内側の順に）
	var flames := [[Vector2(0.8, 0.95), Vector3(0, 0.12, 0), 0.75], [Vector2(0.6, 0.78), Vector3(0.12, 0.14, 0.08), 0.9],
		[Vector2(0.56, 0.72), Vector3(-0.13, 0.13, -0.05), 0.85], [Vector2(0.38, 0.52), Vector3(0, 0.15, 0.02), 1.0]]
	for k in flames.size():
		var f := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = flames[k][0]
		q.center_offset = Vector3(0, q.size.y * 0.5, 0)
		f.mesh = q
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/flame.gdshader")
		m.set_shader_parameter("seed", k * 1.7)
		m.set_shader_parameter("strength", flames[k][2])
		if k == flames.size() - 1:
			m.set_shader_parameter("outer", Color(1.0, 0.55, 0.15))
		f.material_override = m
		f.position = flames[k][1]
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.extra_cull_margin = 1.0
		f.layers = 2   # 土のデカールが板に映り込むと四角く光るので外す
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
	var egt := GradientTexture2D.new()   # 火の粉は丸く
	egt.fill = GradientTexture2D.FILL_RADIAL
	egt.fill_from = Vector2(0.5, 0.5); egt.fill_to = Vector2(1.0, 0.5)
	var egg := Gradient.new()
	egg.set_color(0, Color(1, 1, 1, 1)); egg.set_color(1, Color(1, 1, 1, 0))
	egt.gradient = egg
	egt.width = 32; egt.height = 32
	emm.albedo_texture = egt
	emm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	eq.material = emm
	em.mesh = eq
	em.position = Vector3(0, 0.5, 0)
	em.layers = 2
	root.add_child(em)
	fire_light = OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.6, 0.3)
	fire_light.light_energy = 1.6   # 昼の草原なので控えめ（地面が橙に焼けないように）
	fire_light.omni_range = 9.0
	fire_light.light_volumetric_fog_energy = 0.0  # 体積フォグに入れると粗い四角が地面に出る
	fire_light.position = Vector3(0, 0.8, 0)
	root.add_child(fire_light)

func _weapons(h: Humanoid, on: bool) -> void:
	for w in [h.weapon, h.weapon_l]:
		if w and is_instance_valid(w):
			(w as Node3D).visible = on

func _layer2(n: Node) -> void:
	for gi in n.find_children("*", "GeometryInstance3D", true, false):
		(gi as GeometryInstance3D).layers = 2

# 丸太の樹皮：縦に流れる筋のノイズ（単色の円柱に見えないように）
func _bark() -> StandardMaterial3D:
	var fn := FastNoiseLite.new()
	fn.seed = 9
	fn.frequency = 0.02
	fn.fractal_octaves = 3
	var nt := NoiseTexture2D.new()
	nt.width = 256; nt.height = 256
	nt.seamless = true
	nt.noise = fn
	var g := Gradient.new()
	g.set_color(0, Color(0.2, 0.13, 0.08))
	g.add_point(0.5, Color(0.38, 0.26, 0.16))
	g.set_color(g.get_point_count() - 1, Color(0.52, 0.38, 0.24))
	nt.color_ramp = g
	var m := StandardMaterial3D.new()
	m.albedo_texture = nt
	m.uv1_scale = Vector3(3.0, 0.35, 1.0)   # 縦長に引き伸ばして木目の筋にする
	m.roughness = 0.95
	return m

# 草を生やさない輪に、土の色をやわらかく落とす（キャラはレイヤー2なので映り込まない）
func _dirt(parent: Node3D, size: float, alpha := 1.0) -> void:
	if Arena.trail.is_valid():
		return   # 道のある層では、地面のシェーダーが土の広場を描く（spot_a / spot_b）
	var dirt := Decal.new()
	dirt.size = Vector3(size, 0.6, size)   # 高くすると、箱に入った草や人の顔まで土色にかすむ
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5)
	var gg := Gradient.new()
	gg.set_color(0, Color(0.62, 0.52, 0.39, 1.0 * alpha))
	gg.add_point(0.6, Color(0.62, 0.52, 0.39, 0.9 * alpha))
	gg.set_color(gg.get_point_count() - 1, Color(0.62, 0.52, 0.39, 0.0))
	gt.gradient = gg
	gt.width = 128; gt.height = 128
	dirt.texture_albedo = gt
	dirt.cull_mask = 1
	parent.add_child(dirt)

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
			# 群れの間隔：ゴーレムのいる群れは広く（体が重ならないように）
			c.position = Vector3(cos(a), 0, sin(a)) * (0.0 if kinds.size() == 1 else 1.6)
			if id == "g_golem":
				# ゴーレムは道の脇に寄せ、狼は反対の脇へ：宝箱の光の柱を正面からふさがない
				c.position = Vector3(0, 0, -2.2) if kinds[j] == "golem" else Vector3(0.5, 0, 2.6)
			if kinds[j] == "bat":
				c.position.y = 0.0
			c.rotation.y = randf() * TAU
			_layer2(c)
			_blob(c, 1.6 if kinds[j] == "golem" else 1.1)
			members.append(c)
		symbols[id] = {"node": node, "home": g.pos, "members": members, "wander": randf() * TAU, "aggro": g.aggro}


# 足元の接地影（地面だけに落ちる柔らかい円）。草の上の敵が浮いて見えないように
static var _blob_tex: Texture2D
func _blob(c: Node3D, r: float, at := Vector3.ZERO, stretch := 1.0) -> void:
	if not Look.is_pc():
		return
	if _blob_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0.5))
		g.set_color(1, Color(0, 0, 0, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64; gt.height = 64
		_blob_tex = gt
	var dc := Decal.new()
	dc.texture_albedo = _blob_tex
	dc.size = Vector3(r * 2.0 * stretch, 4.0, r * 2.0)
	dc.position = at + Vector3(0, 0.3, 0)
	dc.upper_fade = 0.2
	dc.lower_fade = 0.3
	dc.cull_mask = 1
	c.add_child(dc)

# ---------------- 川・橋・高台
func _river() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := Terrain.RIVER_HALF + 1.4
	var xs: Array = []
	var x := -56.0
	while x <= 56.0:
		xs.append(x)
		x += 1.0
	for i in xs.size():
		var c := Terrain.river_c(xs[i])
		st.set_uv(Vector2(xs[i], -w)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(xs[i], Terrain.WATER_Y, c - w))
		st.set_uv(Vector2(xs[i], w)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(xs[i], Terrain.WATER_Y, c + w))
	for i in xs.size() - 1:
		var a := i * 2
		st.add_index(a); st.add_index(a + 2); st.add_index(a + 1)
		st.add_index(a + 1); st.add_index(a + 2); st.add_index(a + 3)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/water.gdshader")
	# 水際：地面の高さが水面と同じになる距離
	var sh := Terrain.RIVER_HALF
	while Terrain.ground(0.0, Terrain.river_c(0.0) + sh) < Terrain.WATER_Y and sh < 6.0:
		sh += 0.05
	m.set_shader_parameter("shore", sh)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 2
	add_child(mi)
	# 岸辺：葦と小石
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in 70:
		var rx := rng.randf_range(-46.0, 46.0)
		if abs(rx - Terrain.BRIDGE_X) < 3.0:
			continue
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var rz := Terrain.river_c(rx) + side * (sh + rng.randf_range(0.3, 1.6))
		var kind := "Grass_Wispy_Tall" if i % 3 != 0 else ("Pebble_Round_1" if i % 2 == 0 else "Pebble_Square_1")
		Arena._place(self, kind, Vector3(rx, 0, rz), rng.randf() * TAU, rng.randf_range(0.8, 1.3))

func _bridge() -> void:
	var root := Node3D.new()
	add_child(root)
	var bx := Terrain.BRIDGE_X
	var c := Terrain.river_c(bx)
	var plank := Toon.mat(Color(0.5, 0.36, 0.24), 0.008)
	var dark := Toon.mat(Color(0.34, 0.23, 0.15), 0.01)
	var rope := Toon.mat(Color(0.62, 0.52, 0.36), 0.0)
	var L := Terrain.BRIDGE_HALF
	var z := -L + 0.16
	var k := 0
	while z < L:
		var zz := c + z
		var y := Terrain.deck(zz)
		var dy := (Terrain.deck(zz + 0.1) - Terrain.deck(zz - 0.1)) / 0.2
		var w := Terrain.BRIDGE_W * 2.0 + 0.25 + (0.06 if k % 2 == 0 else -0.04)
		Toon.part(root, Toon.box(Vector3(w, 0.08, 0.27)), plank if k % 5 != 3 else dark, Vector3(bx + (0.03 if k % 3 == 0 else -0.02), y - 0.04, zz), Vector3(-rad_to_deg(atan(dy)), 0, 0))
		z += 0.31
		k += 1
	# 橋桁と、両側の杭・手すり
	for sx in [-1.0, 1.0]:
		var ex: float = bx + sx * (Terrain.BRIDGE_W + 0.05)
		var prev := Vector3.ZERO
		var n := 9
		for i in n:
			var zz := c - L + 0.2 + (2.0 * L - 0.4) * i / float(n - 1)
			var y := Terrain.deck(zz)
			var base: float = min(Terrain.ground(ex, zz), Terrain.WATER_Y - 0.3)
			var top := y + 0.9
			Toon.part(root, Toon.cyl(0.07, 0.08, top - base, 8), dark, Vector3(ex, (top + base) * 0.5, zz))
			var p := Vector3(ex, y + 0.78, zz)
			if i > 0:
				var mid := (p + prev) * 0.5
				var len := p.distance_to(prev)
				var rail := Toon.part(root, Toon.box(Vector3(0.07, 0.07, len)), rope, mid)
				rail.look_at_from_position(mid, p, Vector3.UP)
			prev = p
		# 桁：板の下の2本
		for i in 12:
			var z0 := c - L + 2.0 * L * i / 12.0
			var z1 := c - L + 2.0 * L * (i + 1) / 12.0
			var a := Vector3(bx + sx * 0.8, Terrain.deck(z0) - 0.14, z0)
			var b := Vector3(bx + sx * 0.8, Terrain.deck(z1) - 0.14, z1)
			var beam := Toon.part(root, Toon.box(Vector3(0.14, 0.14, a.distance_to(b) + 0.05)), dark, (a + b) * 0.5)
			beam.look_at_from_position((a + b) * 0.5, b, Vector3.UP)
	# 両岸の石の土台：橋のたもとを岩で受けて、板が岸に浮いて見えないように
	var rk := 0
	for ez in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			for j in 2:
				var px: float = bx + sx * (Terrain.BRIDGE_W + 0.45 + 0.5 * j)
				var pz: float = c + ez * (L - 0.9 - 0.9 * j)
				var r := (load(Arena.NAT + ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"][rk % 3] + ".gltf") as PackedScene).instantiate() as Node3D
				r.position = Vector3(px, min(Terrain.ground(px, pz), Terrain.deck(pz)) - 0.25, pz)
				r.rotation.y = rk * 1.9
				r.scale = Vector3.ONE * (0.5 - 0.1 * j)
				_rock_mat(r)
				root.add_child(r)
				rk += 1

# 崖や土台の岩は明るい灰色のトゥーン材質にそろえる（影の中で紺色の塊に見えないように）
static var _rock_m: Material
func _rock_mat(n: Node) -> void:
	if _rock_m == null:
		_rock_m = Toon.rock_mat()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = _rock_m

func _hill() -> void:
	var root := Node3D.new()
	add_child(root)
	# 崖の縁に大きな岩を並べて、高台の輪郭を作る（坂の口＝西だけ空ける）
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var rocks := ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]
	for i in 16:
		var a := TAU * i / 16.0 + rng.randf_range(-0.1, 0.1)
		if abs(wrapf(a - PI, -PI, PI)) < 0.45:
			continue
		var r := Terrain.HILL_R + 1.0
		var pos := Vector3(Terrain.HILL.x + cos(a) * r, 0, Terrain.HILL.y + sin(a) * r)
		var path: String = Arena.NAT + rocks[i % 3] + ".gltf"
		var n := (load(path) as PackedScene).instantiate() as Node3D
		n.position = pos + Vector3(0, min(Terrain.ground(pos.x, pos.z), Terrain.ground(pos.x + cos(a) * 1.5, pos.z + sin(a) * 1.5)) - 0.5, 0)   # 外側の低い地面に合わせて沈める
		n.rotation.y = rng.randf() * TAU
		n.scale = Vector3(1.7, rng.randf_range(1.1, 1.5), 1.7)
		root.add_child(n)
		Arena._warm_rock(n)
	# 高台の上の草花と木
	for f in [["Clover_1", Vector2(-3, 3)], ["Clover_1", Vector2(2, 4.5)], ["Mushroom_Common", Vector2(4.5, 1.0)], ["Bush_Common_Flowers", Vector2(5.0, -3.0)]]:
		var p: Vector2 = Terrain.HILL + f[1]
		Arena._place(root, f[0], Vector3(p.x, 0, p.y), rng.randf() * TAU, 1.1)
	_chest(root, "chest_hill")

# 谷の斜面の森：道の縁は茂み・シダ・岩、その奥に木。見晴らしの先は低い茂みだけにして見通す
# 古代の遺跡（塔の中の草原に残る石造り）：折れた柱・アーチ・崩れた壁。手描きの石テクスチャ
static var _stone_m: ShaderMaterial
func _stone_mat() -> ShaderMaterial:
	if _stone_m == null:
		_stone_m = Toon.mat(Color(0.78, 0.75, 0.68), 0.012)
		_stone_m.set_shader_parameter("paint_tex", load("res://assets/painted/stone.png"))
		_stone_m.set_shader_parameter("paint", 1.0)
		_stone_m.set_shader_parameter("paint_scale", 0.45)
		_stone_m.set_shader_parameter("shade", Color(0.6, 0.6, 0.8))
	return _stone_m

func _stone_box(p: Node3D, size: Vector3, at: Vector3, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm
	mi.material_override = _stone_mat()
	mi.position = at
	mi.rotation = rot
	p.add_child(mi)

func _pillar(p: Node3D, at: Vector3, h: float, rng: RandomNumberGenerator) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.42; cm.bottom_radius = 0.48; cm.height = h; cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = _stone_mat()
	mi.position = at + Vector3(0, h * 0.5, 0)
	p.add_child(mi)
	_stone_box(p, Vector3(1.2, 0.35, 1.2), at + Vector3(0, 0.1, 0), Vector3(0, rng.randf() * PI, 0))   # 台座

func _ruin(root: Node3D, at: Vector3, rng: RandomNumberGenerator, big := 1.0) -> void:
	# 3つに2つは戦闘場と同じ、くさび石のアーチか崩れた石壁（道の側＝原点寄りへ正面を向ける）
	if rng.randf() < 0.67:
		Arena.ruin(root, Vector3(at.x, -0.3, at.z), atan2(-at.x, -at.z), rng, rng.randf() < 0.6, 0.8 * big)
		return
	var r := Node3D.new()
	r.scale = Vector3.ONE * big   # 道から遠い遺跡は大きく（中景の目印）
	r.position = at - Vector3(0, 0.25, 0)
	r.rotation.y = rng.randf() * TAU
	root.add_child(r)
	match rng.randi() % 3:
		0:
			# 折れた柱が2〜3本
			for k in rng.randi_range(2, 3):
				_pillar(r, Vector3(k * 2.4 - 2.4, 0, rng.randf_range(-0.4, 0.4)), rng.randf_range(1.2, 4.2), rng)
		1:
			# アーチ（2本柱に梁。片側が少し崩れている）
			var h := rng.randf_range(3.6, 4.6)
			_pillar(r, Vector3(-1.6, 0, 0), h, rng)
			_pillar(r, Vector3(1.6, 0, 0), h * rng.randf_range(0.7, 1.0), rng)
			_stone_box(r, Vector3(4.4, 0.7, 1.0), Vector3(0, h + 0.3, 0), Vector3(0, 0, rng.randf_range(-0.08, 0.08)))
		_:
			# 崩れた石壁：段ごとに短くなる石積み
			var w := rng.randf_range(3.0, 5.0)
			for k in 4:
				var lw := w * (1.0 - k * rng.randf_range(0.12, 0.25))
				_stone_box(r, Vector3(lw, 0.8, 0.9), Vector3(rng.randf_range(-0.3, 0.3), 0.4 + k * 0.8, 0))
	for k in rng.randi_range(1, 3):
		_stone_box(r, Vector3(0.8, 0.5, 0.6) * rng.randf_range(0.6, 1.2), Vector3(rng.randf_range(-3, 3), 0.15, rng.randf_range(-1.5, 1.5)), Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * PI, rng.randf_range(-0.3, 0.3)))   # 落ちた石材

# 塔の中に浮かぶ石柱（キーアートの中景）：遠くの空にゆっくり上下する岩の柱
func _floaters() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for k in 9:
		var a := TAU * k / 9.0 + rng.randf_range(-0.2, 0.2)
		var d := rng.randf_range(75.0, 120.0)
		var f := Node3D.new()
		f.position = Vector3(cos(a) * d, rng.randf_range(14.0, 34.0), sin(a) * d)
		f.rotation = Vector3(rng.randf_range(-0.12, 0.12), rng.randf() * TAU, rng.randf_range(-0.12, 0.12))
		add_child(f)
		var h := rng.randf_range(7.0, 14.0)
		var r := rng.randf_range(1.6, 3.2)
		var y := 0.0
		# 下ほど細くなる岩の塊を積む（下端はとがって割れた形）
		for seg in 4:
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			var t := float(seg) / 4.0
			cm.bottom_radius = r * lerp(0.25, 1.0, t)
			cm.top_radius = r * lerp(0.55, 1.05, t + 0.25)
			cm.height = h / 4.0
			cm.radial_segments = 7
			mi.mesh = cm
			mi.material_override = Toon.rock_mat()
			mi.position = Vector3(rng.randf_range(-0.2, 0.2), y + h / 8.0, rng.randf_range(-0.2, 0.2))
			mi.rotation.y = rng.randf() * TAU
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			f.add_child(mi)
			y += h / 4.0
		# 上面の草の帽子
		var cap := MeshInstance3D.new()
		var cc := CylinderMesh.new(); cc.top_radius = r * 0.95; cc.bottom_radius = r * 1.08; cc.height = 0.5; cc.radial_segments = 7
		cap.mesh = cc
		cap.material_override = Toon.mat(Color(0.45, 0.6, 0.25), 0.01)
		cap.position = Vector3(0, y + 0.2, 0)
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.add_child(cap)
		var tw := f.create_tween().set_loops()
		var by := f.position.y
		tw.tween_property(f, "position:y", by + rng.randf_range(0.8, 1.6), rng.randf_range(4.0, 7.0)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(f, "position:y", by, rng.randf_range(4.0, 7.0)).set_trans(Tween.TRANS_SINE)

func _forest() -> void:
	var root := Node3D.new()
	add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var trees := ["CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4", "CommonTree_5", "CommonTree_1", "CommonTree_3", "Pine_2", "CommonTree_4", "CommonTree_2"]   # キーアートに針葉樹はほぼない
	var edge := ["Bush_Common", "Bush_Common_Flowers", "Fern_1", "Plant_1_Big", "Bush_Common", "Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]
	var stp := 3.6
	var x := -50.0
	while x <= 50.0:
		var z := -50.0
		while z <= 50.0:
			var px := x + rng.randf_range(-1.4, 1.4)
			var pz := z + rng.randf_range(-1.4, 1.4)
			z += stp
			var o := Level1.off(px, pz)
			if o < 1.4 or o > 16.0:
				continue
			if abs(pz - Terrain.river_c(px)) < Terrain.RIVER_HALF + 1.5:
				continue
			var open := Level1.view_open(px, pz)
			# 見晴らしの場面の視界（高台の縁から橋と寝床へ）には木を一本も置かない
			var vp := Vector2(VIEW.x, VIEW.z)
			if min(Level1._seg_d(Vector2(px, pz), vp, Vector2(-4, -20)), Level1._seg_d(Vector2(px, pz), vp, Vector2(-10, -42))) < 6.5 and Vector2(px, pz).distance_to(vp) < 30.0:
				continue
			if o < 4.5:
				# 道の縁：低いものだけ（カメラをふさがない）。ところどころ空ける
				if rng.randf() < 0.45:
					var nm: String = edge[rng.randi() % edge.size()]
					Arena._place(root, nm, Vector3(px, -0.1, pz), rng.randf() * TAU, rng.randf_range(0.9, 1.5) if not nm.begins_with("Rock") else rng.randf_range(0.8, 1.4))
			elif not open or rng.randf() < 0.2:
				# キーアートの開けた草原：木は減らして間を空け、ところどころに古代の遺跡を置く
				var rr := rng.randf()
				if rr < 0.5:
					Arena._place(root, trees[rng.randi() % trees.size()], Vector3(px, -0.3, pz), rng.randf() * TAU, rng.randf_range(1.2, 2.0))
				elif rr < 0.62 and o > 5.0:
					_ruin(root, Vector3(px, Terrain.ground(px, pz), pz), rng, 1.0 if o < 9.0 else 1.7)
		x += stp
	# 崖（急斜面）には大小の岩を埋め込む：のっぺりした土の壁に見せない
	var rocks := ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]
	var cx := -50.0
	while cx <= 50.0:
		var cz := -50.0
		while cz <= 50.0:
			var px := cx + rng.randf_range(-0.7, 0.7)
			var pz := cz + rng.randf_range(-0.7, 0.7)
			cz += 1.6
			var o := Level1.off(px, pz)
			if o < 1.2 or o > 9.0 or Terrain.slope(px, pz) < 0.85 or Terrain.ground(px, pz) < -0.3:
				continue
			if rng.randf() > 0.16:
				continue
			var sc := rng.randf_range(0.45, 1.05)
			var r := (load(Arena.NAT + rocks[rng.randi() % 3] + ".gltf") as PackedScene).instantiate() as Node3D
			r.position = Vector3(px, Terrain.ground(px, pz) - 0.3 * sc, pz)
			r.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
			r.scale = Vector3(sc, sc * rng.randf_range(0.7, 1.1), sc)
			_rock_mat(r)
			root.add_child(r)
		cx += 1.6
	# 寝床手前の岩山：木立で巨獣を隠す（橋を渡った正面から見えないように）
	var oc: Vector2 = Level1.OUTCROP[0]
	var keep_ok := Arena.solid_ok
	Arena.solid_ok = Callable()   # 岩山は道に接して低いので、斜面の判定を外して茂みで埋める
	var obs_n := Arena.obstacles.size()
	for k in 7:
		var a := TAU * k / 7.0 + 0.4
		var r := 1.0 + 1.6 * float(k % 2)
		var q := oc + Vector2(cos(a), sin(a)) * r
		var t := Arena._place(root, trees[k % trees.size()], Vector3(q.x, -0.3, q.y), a * 3.0, 1.5 + 0.3 * float(k % 3))
		if t == null:
			Arena._place(root, "Pine_" + str(1 + k % 3), Vector3(q.x, -0.3, q.y), a, 1.6)
	for k in 5:
		var a := TAU * k / 5.0 + 1.1
		Arena._place(root, ["Rock_Medium_1", "Bush_Common", "Rock_Medium_3", "Fern_1", "Bush_Common"][k], Vector3(oc.x + cos(a) * 3.2, -0.1, oc.y + sin(a) * 3.2), a, 1.2)
	# 寝床の側（北と西）は背の高い茂みを二重に並べて、橋から巨獣が見えない壁にする
	for k in 9:
		var a := -PI * 0.15 + PI * 0.95 * k / 8.0 + PI * 0.5
		for rr in [2.2, 3.4]:
			Arena._place(root, "Bush_Common" if (k + int(rr)) % 2 == 0 else "Bush_Common_Flowers", Vector3(oc.x + cos(a) * rr, -0.1, oc.y + sin(a) * rr), a * 5.0, 2.1 if rr < 3.0 else 1.7)
	Arena.solid_ok = keep_ok
	# 岩山そのものが通れないので、茂みの当たりは足さない（道側へはみ出した当たりで道がふさがるため）
	Arena.obstacles.resize(obs_n)

# 小物のモデルを読み、横幅を w メートルに合わせて足元を y=0 にそろえる
func _prop(path: String, w: float) -> Node3D:
	var holder := Node3D.new()
	var n := (load(path) as PackedScene).instantiate() as Node3D
	holder.add_child(n)
	var box := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var xf := Transform3D()
		var nd: Node = m
		while nd != n and nd is Node3D:
			xf = (nd as Node3D).transform * xf
			nd = nd.get_parent()
		var bb: AABB = xf * m.get_aabb()
		box = bb if first else box.merge(bb)
		first = false
	var k: float = w / max(box.size.x, 0.01)
	n.scale = Vector3.ONE * k
	n.position = Vector3(-box.get_center().x * k, -box.position.y * k, -box.get_center().z * k)
	return holder

# 宝箱（木の箱＋金の帯、ふたは後ろの蝶番で開く）
func _chest(parent: Node3D, id: String) -> void:
	var opened: bool = Game.defeated.get(id, false)
	var cp: Vector3 = CHESTS[id].pos
	var c := Node3D.new()
	c.position = cp + Vector3(0, Terrain.ground(cp.x, cp.z), 0)
	var fd: Vector2 = (CHESTS[id].face as Vector2) - Vector2(cp.x, cp.z)
	c.rotation.y = atan2(fd.x, fd.y)   # モデルの錠前は +Z 側。道から来る側へ向ける
	parent.add_child(c)
	# 宝箱は CC0 のモデル（Medieval Items / mabaci）。閉じた形と開いた形を差し替える
	var closed := _prop("res://assets/props/chest.glb", 0.95)
	closed.name = "closed"
	c.add_child(closed)
	var open_m := _prop("res://assets/props/chest_open.glb", 0.95)
	open_m.name = "open"
	c.add_child(open_m)
	closed.visible = not opened
	open_m.visible = opened
	chest_lids[id] = c
	if not opened:
		# 遠くからでも宝箱と分かるよう、金色のきらめきを立ちのぼらせる（開けたら消す）
		var sp := CPUParticles3D.new()
		sp.name = "glint"
		sp.amount = 14
		sp.lifetime = 1.6
		sp.position = Vector3(0, 0.6, 0)
		sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		sp.emission_sphere_radius = 0.45
		sp.direction = Vector3.UP
		sp.spread = 12.0
		sp.gravity = Vector3(0, 0.4, 0)
		sp.initial_velocity_min = 0.2
		sp.initial_velocity_max = 0.5
		sp.scale_amount_min = 0.5
		sp.scale_amount_max = 1.0
		var qm := QuadMesh.new()
		qm.size = Vector2(0.045, 0.045)
		var mm := StandardMaterial3D.new()
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mm.albedo_color = Color(1.0, 0.85, 0.4)
		mm.emission_enabled = true
		mm.emission = Color(1.0, 0.8, 0.35)
		mm.emission_energy_multiplier = 3.0
		qm.material = mm
		sp.mesh = qm
		var grad := Gradient.new()
		grad.set_color(0, Color(1, 1, 1, 0))
		grad.add_point(0.2, Color(1, 1, 1, 1))
		grad.set_color(grad.get_point_count() - 1, Color(1, 1, 1, 0))
		sp.color_ramp = grad
		c.add_child(sp)
		# 細い光の柱（上へ行くほど消える）：20m先の茂みの向こうからでも宝箱の場所が分かる
		var beam := MeshInstance3D.new()
		beam.name = "beam"
		var cy := CylinderMesh.new()
		cy.top_radius = 0.10; cy.bottom_radius = 0.5; cy.height = 9.0
		cy.cap_top = false; cy.cap_bottom = false
		beam.mesh = cy
		beam.position = Vector3(0, 4.6, 0)
		beam.layers = 2   # 地面のデカールを受けない
		var bsh := Shader.new()
		bsh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
void fragment() {
	float v = UV.y;   // 0 = 上, 1 = 下
	float fade = smoothstep(0.0, 0.85, v) * (1.0 - smoothstep(0.93, 1.0, v));
	float core = pow(abs(dot(normalize(NORMAL.xz), normalize(VIEW.xz))), 2.5);   // 芯だけ明るく、縁は消す（筒に見せない）
	float flick = 0.85 + 0.15 * sin(TIME * 2.4 + v * 9.0);
	float far = smoothstep(7.0, 20.0, length(VERTEX));   // 遠くの目印。近くでは消す
	ALBEDO = vec3(1.0, 0.7, 0.3) * 1.2 * far * fade * core * flick;
}"""
		var bm := ShaderMaterial.new()
		bm.shader = bsh
		beam.material_override = bm
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.add_child(beam)
		var gl := OmniLight3D.new()
		gl.light_volumetric_fog_energy = 0.0
		gl.name = "glow"
		gl.light_color = Color(1.0, 0.8, 0.45)
		gl.light_energy = 0.45
		gl.omni_range = 2.6
		gl.position = Vector3(0, 0.8, 0)
		c.add_child(gl)
	_layer2(c)
	Arena.obstacles.append([Vector2(cp.x, cp.z), 0.75])

func _check_spots() -> void:
	var ren: Node3D = party[0]
	var near_id := ""
	for id in chest_lids:
		var cp: Vector3 = CHESTS[id].pos
		if not Game.defeated.get(id, false) and Vector2(ren.global_position.x - cp.x, ren.global_position.z - cp.z).length() < 1.6:
			near_id = id
	var near_chest := near_id != ""
	var near_view := not viewed and Vector2(ren.global_position.x - VIEW.x, ren.global_position.z - VIEW.z).length() < 1.8
	if not (near_chest or near_view):
		return
	prompt.visible = true
	prompt.text = "○：宝箱を開ける" if near_chest else "○：景色を眺める"
	var go := Input.is_action_just_pressed("confirm") or (auto and (auto_goal == "hill" or auto_goal == near_id))
	if not go:
		return
	if near_chest:
		Game.defeated[near_id] = true
		var cp: Vector3 = CHESTS[near_id].pos
		var cnode: Node3D = chest_lids[near_id]
		cnode.get_node("closed").visible = false
		var om: Node3D = cnode.get_node("open")
		om.visible = true
		var base := om.scale
		om.scale = base * Vector3(1.15, 0.8, 1.15)
		var tw := create_tween()
		tw.tween_property(om, "scale", base, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for nm in ["glint", "glow", "beam"]:
			if cnode.has_node(nm):
				cnode.get_node(nm).queue_free()
		Fx.burst(cp + Vector3(0, Terrain.ground(cp.x, cp.z) + 0.7, 0), Color(1.0, 0.9, 0.5), 1.0, 0.25)
		Game.sfx("select", -4, 1.2)
		_toast("%s を手に入れた" % CHESTS[near_id].item)
		print("CHEST %s opened t=%.1f" % [near_id, t])
		if auto and auto_goal == near_id:
			auto_goal = _auto_next()
			auto_step = 0
	else:
		_view_cut()

# 見晴らし：高台の北の縁から、川・巨獣の寝床・光の柱を見渡す
func _view_cut() -> void:
	viewed = true
	print("VIEW cut t=%.1f" % t)
	state = "cut"
	prompt.visible = false
	for nm in ["help", "area", "goal"]:
		ui.get_child(0).get_node(nm).visible = false
	var ren: Humanoid = party[0]
	ren.run = 0.0
	for f in party + [nine]:
		(f as Humanoid).run = 0.0
	# 一行を崖の縁に横一列で並べ、真後ろの少し上から背中ごしに見下ろす
	var row := [[nine, -1.1], [pots, 1.2]]
	var offs := [0.0, -2.2, 1.1, 2.2]
	for i in party.size():
		row.append([party[i], offs[i]])
	for r in row:
		var n: Node3D = r[0]
		var px: float = VIEW.x + float(r[1])
		var pz: float = VIEW.z + abs(float(r[1])) * 0.15
		n.position = Vector3(px, Terrain.walk_y(px, pz), pz)
		n.rotation.y = 0.0   # 北(-Z)を向く
		if n is Humanoid:
			(n as Humanoid).play("idle")
	var top := Terrain.ground(VIEW.x, VIEW.z)
	# 一行が画面の中ほど（下の会話枠より上）に収まるよう、少し高く引いて見下ろす
	var eye := Vector3(VIEW.x - 0.8, top + 3.8, VIEW.z + 7.2)
	_shot(eye, Vector3(VIEW.x - 1.0, top - 2.2, VIEW.z - 12.0))
	# 川の橋と、その先の巨獣の寝床（北西）へ視線を流す
	await _shot(eye + Vector3(3.0, 1.1, -1.0), Vector3(-6.0, top - 14.0, -34.0), 2.6)   # 一行の背中が会話枠より上に残るよう、低めを狙う
	await _say("nine", "わあ……ここからだと、草原がぜんぶ見える！")
	await _say("pots", "北の川の向こうに、巨獣の反応。渡れるのは、あの橋だけです")
	# 一行の背中ごしに光の柱を見上げる（肩から上が会話枠より上に来る高さ）
	await _shot(eye + Vector3(0.0, -0.9, 0.6), Vector3(66.0, 80.0, -330.0), 2.2)
	await _say("nine", "光の柱……近くで見るほど、遠く感じるね")
	await _say("ren", "……行くぞ")
	for nm in ["help", "area", "goal"]:
		ui.get_child(0).get_node(nm).visible = true
	state = "walk"
	if auto and auto_goal == "hill":
		auto_goal = _auto_next()
		auto_step = 0

# 自動テストの通し：チュートリアル1 → 焚き火 → チュートリアル2 → 高台 → 橋を渡って巨獣
func _auto_next() -> String:
	if not Game.defeated.has("g_tut1"): return "g_tut1"
	if not Game.camped: return "camp"
	if not Game.defeated.has("g_wolves"): return "g_wolves"
	if not Game.defeated.has("chest_hill"): return "hill"
	if "--allchests" in OS.get_cmdline_user_args():
		for id in ["chest_east", "chest_west"]:
			if not Game.defeated.has(id): return id
	return "g_boss"

# ---------------- UI
func _lbl(text: String, size: int, col := Color.WHITE, outline := 8) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_b)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		UiKit.ink(l, outline)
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
	# 階層名は入場時の大きな題字だけで見せ、常に出すのは目的の1行だけ（画面の情報を減らす）
	var area := _lbl("", 1, Color.WHITE)
	area.name = "area"
	root.add_child(area)
	var goal := _lbl(GOAL_TEXT.trim_prefix("目的："), 18, Color(1.0, 0.96, 0.86), 5)
	goal.position = Vector2(44, 30)
	goal.name = "goal"
	root.add_child(goal)
	var mark := ColorRect.new()
	mark.color = Color(0.86, 0.2, 0.24)
	mark.position = Vector2(-13, 4)
	mark.size = Vector2(4, 20)
	goal.add_child(mark)
	# 操作の案内は最初の8秒だけ
	var help := _lbl("左スティック 移動　　右スティック カメラ　　○ 調べる・休む", 15, Color(1, 0.97, 0.9, 0.85), 5)
	help.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	help.position = Vector2(-300, -38)
	help.custom_minimum_size = Vector2(600, 0)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.name = "help"
	root.add_child(help)
	var htw := help.create_tween()
	htw.tween_interval(8.0)
	htw.tween_property(help, "modulate:a", 0.0, 1.0)
	prompt = _lbl("", 26, Color(1.0, 0.88, 0.45))
	prompt.anchor_left = 0.5; prompt.anchor_right = 0.5; prompt.anchor_top = 1.0; prompt.anchor_bottom = 1.0
	prompt.position = Vector2(-220, -140)
	prompt.custom_minimum_size = Vector2(440, 0)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.visible = false
	root.add_child(prompt)
	# スキットの会話枠（画面下）
	skit_box = Panel.new()
	skit_box.anchor_left = 0.5; skit_box.anchor_right = 0.5; skit_box.anchor_top = 1.0; skit_box.anchor_bottom = 1.0
	skit_box.position = Vector2(-640, -210)
	skit_box.size = Vector2(1280, 210)
	skit_box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	skit_box.visible = false
	root.add_child(skit_box)
	# 枠は描かず、画面の下を紺へ沈めるだけ
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	g.colors = PackedColorArray([Color(0.05, 0.06, 0.15, 0.0), Color(0.05, 0.06, 0.15, 0.66), Color(0.05, 0.06, 0.15, 0.92)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1)
	gt.width = 8; gt.height = 128
	var band := TextureRect.new()
	band.texture = gt
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.position = Vector2(-1280, 0); band.size = Vector2(3840, 210)   # 横長の画面でも端まで届く幅
	skit_box.add_child(band)
	skit_accent = ColorRect.new()
	skit_accent.position = Vector2(292, 74); skit_accent.size = Vector2(4, 24)
	skit_box.add_child(skit_accent)
	skit_face = UiKit.face_tile(null, Vector2(214, 156), Color.WHITE)
	skit_face.position = Vector2(66, 32)
	(skit_face.material as ShaderMaterial).set_shader_parameter("zoom", 1.0)
	(skit_face.material as ShaderMaterial).set_shader_parameter("face_y", 0.42)
	skit_box.add_child(skit_face)
	skit_name = UiKit.use(_lbl("", 23, Color.WHITE, 0), UiKit.title_font())
	skit_name.position = Vector2(308, 70)
	skit_box.add_child(skit_name)
	skit_text = _lbl("", 26, Color(1.0, 0.97, 0.9), 0)
	skit_text.position = Vector2(292, 106)
	skit_text.size = Vector2(840, 80)
	skit_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skit_box.add_child(skit_text)

# 場所の名前など：明朝の大きな題字の下を、紅の線が走る
func _banner(text: String) -> void:
	var box := Control.new()
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.modulate.a = 0.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(box)
	var parts := text.split("　", false)   # 「第1層　塔の草原」は、小さな階の名と大きな場所の名に分ける
	var big := parts[1] if parts.size() == 2 else text
	if parts.size() == 2:
		var s := UiKit.use(_lbl(parts[0], 28, UiKit.CREAM, 5), UiKit.title_font())
		s.position = Vector2(-300, 112); s.custom_minimum_size = Vector2(600, 0)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(s)
	var l := UiKit.use(_lbl(big, 68 if parts.size() == 2 else 38, UiKit.CREAM, 8), UiKit.title_font())
	l.position = Vector2(-500, 146); l.custom_minimum_size = Vector2(1000, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	var r := UiKit.rule(460.0, 4.0)
	r.position = Vector2(-230, 252 if parts.size() == 2 else 206); r.scale.x = 0.0
	box.add_child(r)
	var tw := box.create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.4)
	tw.parallel().tween_property(r, "scale:x", 1.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(2.0)
	tw.tween_property(box, "modulate:a", 0.0, 0.8)
	tw.tween_callback(box.queue_free)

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
	var t0 := t
	t += delta
	if "--dbg" in OS.get_cmdline_user_args() and int(t0 / 3.0) != int(t / 3.0):
		print("DBG t=%.0f state=%s goal=%s ren=%s wp=%s walk=%s obs=%s" % [t, state, auto_goal, party[0].global_position, _auto_route(_goal_pos(auto_goal), party[0].global_position), _walkable(party[0].global_position.x, party[0].global_position.z + 0.3), Arena.obstacles.filter(func(o): return (o[0] as Vector2).distance_to(Vector2(party[0].global_position.x, party[0].global_position.z)) < 3.0)])
	_fire(delta)
	_symbols_step(delta)
	if state != "walk" and not cam_hidden.is_empty():
		_unhide(true)
	match state:
		"walk":
			_walk(delta)
			_followers(delta)
			_check_camp()
			_check_spots()
			_check_encounter()
			_camera(delta)
		"skit":
			_skit_step(delta)
		"cut":
			if nine_held and beast:
				# 胸のあたりを掴まれ、足は宙に浮く
				nine.global_position = beast.claw_point() + HELD   # 前脚の先にぶら下がる（背に乗って見えないよう前へ）

func _fire(_delta: float) -> void:
	if fire_light:
		fire_light.light_energy = 1.5 + sin(t * 13.0) * 0.2 + sin(t * 7.3) * 0.25

func _goal_pos(g: String) -> Vector3:
	if g == "camp": return CAMP
	if CHESTS.has(g): return CHESTS[g].pos + (CHESTS[g].pos.direction_to(Vector3.ZERO) * 1.0)
	if symbols.has(g): return symbols[g].node.global_position
	return party[0].global_position

func _input_vec() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")

func _walk(delta: float) -> void:
	var ren: Humanoid = party[0]
	var mv := Vector3.ZERO
	if auto and AUTO_PATHS.has(auto_goal):
		var path: Array = AUTO_PATHS[auto_goal]
		if auto_step < path.size():
			var to: Vector3 = path[auto_step] - ren.global_position
			to.y = 0
			if to.length() < 0.5:
				auto_step += 1
			else:
				mv = to.normalized()
		elif auto_step == path.size():
			auto_step += 1
			print("PATH %s end at %s" % [auto_goal, ren.global_position])
	elif auto and auto_goal != "":
		var goal: Vector3 = _goal_pos(auto_goal)
		# 高台の上からは坂を下り、川の向こうへは橋を通る
		var bc := Terrain.river_c(Terrain.BRIDGE_X) if FLOOR == 1 else -999.0
		if FLOOR == 1 and ren.global_position.y > 0.8 and Vector2(goal.x, goal.z).distance_to(Terrain.HILL) > Terrain.HILL_R:
			goal = Vector3(23, 0, 5) if ren.global_position.x > 23.5 else Vector3(8, 0, 5)
		elif goal.z < bc and ren.global_position.z > bc:
			if ren.global_position.z > bc + Terrain.BRIDGE_HALF - 0.3 and abs(ren.global_position.x - Terrain.BRIDGE_X) > 0.4:
				goal = Vector3(Terrain.BRIDGE_X, 0, bc + Terrain.BRIDGE_HALF + 1.0)
			else:
				goal = Vector3(Terrain.BRIDGE_X, 0, bc - Terrain.BRIDGE_HALF - 1.5)
		goal = _auto_route(goal, ren.global_position)
		var to := goal - ren.global_position
		to.y = 0
		if to.length() > 0.3:
			mv = to.normalized()
		# 自動テスト：木や岩に引っかかったら、しばらく横へずれて回り込む
		auto_stuck = auto_stuck + delta if ren.global_position.distance_to(auto_last) < 0.05 * 60.0 * delta else 0.0
		auto_last = ren.global_position
		if auto_stuck > 0.6:
			auto_side_t = 0.8
			auto_stuck = 0.0
			auto_side_k = -auto_side_k   # 前回と逆へずれる（壁へ押し続けて固まらないように）
		if auto_side_t > 0.0:
			auto_side_t -= delta
			mv = (mv + mv.cross(Vector3.UP) * 1.4 * auto_side_k).normalized()
	else:
		var v := _input_vec()
		var fwd := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
		var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
		mv = right * v.x - fwd * v.y
		if mv.length() > 1.0: mv = mv.normalized()
	var rs := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if rs.length() > 0.15:
		# 右スティック：自由にカメラ（左右と上下）。触っている間とその後しばらくは自動で回り込まない
		cam_yaw -= rs.x * 2.8 * delta
		cam_pitch = clamp(cam_pitch - rs.y * 1.5 * delta, -1.1, 0.1)   # 前に倒すと見上げる
		cam_free_t = 2.5
	cam_free_t -= delta
	if Input.is_action_pressed("cam_left"): cam_yaw += delta * 2.0
	if Input.is_action_pressed("cam_right"): cam_yaw -= delta * 2.0
	var speed := 6.5
	var prev := ren.position
	ren.position += mv * speed * delta
	_push_out(ren, prev)
	ren.run = move_toward(ren.run, mv.length() * 0.6 if mv.length() > 0.05 else 0.0, delta * 4.0)
	if mv.length() > 0.05:
		ren.rotation.y = lerp_angle(ren.rotation.y, atan2(-mv.x, -mv.z), 1.0 - exp(-delta * 12.0))
		# カメラは勝手に回らない（右スティックだけで動かす）。自動テストだけ歩く向きへ回す
		if auto:
			cam_yaw = lerp_angle(cam_yaw, atan2(-mv.x, -mv.z), 1.0 - exp(-delta * 0.8 * mv.length()))
		if trail.is_empty() or trail[0].distance_to(ren.position) > 0.25:
			trail.push_front(ren.position)
			if trail.size() > 60:
				trail.pop_back()

func _push_out(n: Node3D, prev: Vector3) -> void:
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
	# 川・崖は越えられない。軸ごとに試して、壁沿いには滑らせる
	if not _walkable(p.x, p.y):
		if _walkable(p.x, prev.z):
			p.y = prev.z
		elif _walkable(prev.x, p.y):
			p.x = prev.x
		else:
			p = Vector2(prev.x, prev.z)
	n.position.x = p.x; n.position.z = p.y
	n.position.y = _walk_y(p.x, p.y)

func _followers(delta: float) -> void:
	var list: Array = party.slice(1)
	list.append(nine)
	list.append(pots)
	for i in list.size():
		var f: Node3D = list[i]
		var idx: int = min((i + 1) * 4, trail.size() - 1)
		var goal: Vector3 = trail[idx]
		# カメラから見て左右に振り分け、画面の手前に重ならないよう主人公の近くを歩かせる
		var side := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
		if f == pots:
			goal = trail[mini(2, trail.size() - 1)] + side * 1.1
		elif f == nine:
			goal -= side * 0.7
		var to := goal - f.position
		to.y = 0
		var d := to.length()
		var sp: float = clamp(d * 6.0, 0.0, 9.0)
		var prev := f.position
		if d > 6.0:
			# 崖に引っかかって置いていかれたら、道なりの位置へ追いつく
			f.position = Vector3(goal.x, f.position.y, goal.z)
		if d > 0.15:
			f.position += to.normalized() * min(sp * delta, d)
			f.rotation.y = lerp_angle(f.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-delta * 10.0))
		_push_out(f, prev)
		if f is Humanoid:
			(f as Humanoid).run = move_toward((f as Humanoid).run, clamp(sp / 11.0, 0.0, 0.65) if d > 0.3 else 0.0, delta * 4.0)
		elif f is Creature:
			(f as Creature).moving = clamp(sp / 6.0, 0.0, 1.0) if d > 0.3 else 0.0

func _symbols_step(delta: float) -> void:
	var ren: Node3D = party[0]
	for id in symbols:
		var s: Dictionary = symbols[id]
		var node: Node3D = s.node
		if id == "g_boss" and FLOOR == 1:
			# 巨獣は橋を渡って岩山を回り込むまで見せない（見晴らしの演出などの芝居の間は見せる）
			node.visible = state != "walk" or ren.global_position.z < Terrain.river_c(Terrain.BRIDGE_X) - Terrain.BRIDGE_HALF - 2.0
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
		var np := node.position + mv * delta
		if _walkable(np.x, np.z):
			node.position = np
		node.position.y = _walk_y(node.position.x, node.position.z)
		for c in s.members:
			var cr: Creature = c
			cr.moving = clamp(mv.length() / 2.0, 0.0, 1.0)
			if mv.length() > 0.05:
				cr.rotation.y = lerp_angle(cr.rotation.y, atan2(-mv.x, -mv.z), 1.0 - exp(-delta * 6.0))
			elif id == "g_boss":
				cr.rotation.y = lerp_angle(cr.rotation.y, atan2(-to_ren.x, -to_ren.z), 1.0 - exp(-delta * 1.5))

func _camera(delta: float) -> void:
	var ren: Node3D = party[0]
	var look := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--look="):
			look = a.substr(7)
	if look != "":
		# 確認用の固定カメラ：--look=x,y,z,lx,ly,lz。4つなら x,z,lx,lz で、高さは地面から目の高さに合わせる
		var v := look.split_floats(",")
		if v.size() == 4:
			v = PackedFloat64Array([v[0], Terrain.ground(v[0], v[1]) + 2.6, v[1], v[2], Terrain.ground(v[2], v[3]) + 1.2, v[3]])
		cam.global_position = Vector3(v[0], v[1], v[2])
		cam.look_at(Vector3(v[3], v[4], v[5]), Vector3.UP)
		return
	RenderingServer.global_shader_parameter_set("hero_pos", ren.global_position + Vector3(0, 1.0, 0) if state == "walk" else Vector3(0, -999, 0))
	cam_focus = cam_focus.lerp(ren.global_position + Vector3(0, 1.4, 0), 1.0 - exp(-delta * 6.0))
	var back := Vector3(sin(cam_yaw), 0, cos(cam_yaw))
	var ray := back * cos(cam_pitch) + Vector3(0, -sin(cam_pitch), 0)
	var free := _cam_free(ray)
	cam_now = lerpf(cam_now, free, 1.0 - exp(-delta * (14.0 if free < cam_now else 2.5)))
	cam.global_position = cam_focus + ray * cam_now
	# カメラの目の前に来た仲間は消して視界をふさがない
	for n in party.slice(1) + [nine, pots]:
		if not is_instance_valid(n) or n in cam_hidden or not n.visible:
			continue
		if n.global_position.distance_to(cam.global_position - Vector3(0, 0.8, 0)) < 2.2:
			n.visible = false
			cam_hidden.append(n)
	_unhide(false)
	cam.look_at(cam_focus, Vector3.UP)
	if post:
		(cam.attributes as CameraAttributesPractical).dof_blur_far_distance = cam_dist + 26.0

func _unhide(all: bool) -> void:
	for n in cam_hidden.duplicate():
		if not is_instance_valid(n):
			cam_hidden.erase(n)
		elif all or n.global_position.distance_to(cam.global_position - Vector3(0, 0.8, 0)) > 2.6:
			n.visible = true
			cam_hidden.erase(n)

# 主人公からカメラへ向かう線が、丘・岩・茂みに入る手前までの距離
func _cam_free(ray: Vector3) -> float:
	var near := []
	for o in Arena.obstacles:
		if (o[0] as Vector2).distance_to(Vector2(cam_focus.x, cam_focus.z)) < cam_dist + float(o[1]) + 0.5:
			near.append(o)
	var d := 1.6
	while d < cam_dist:
		var p := cam_focus + ray * d
		var g: float = Arena.h(p.x, p.z)
		if p.y < g + 0.45:
			return maxf(d - 0.3, 1.8)
		if p.y < g + 2.0:
			for o in near:
				if (o[0] as Vector2).distance_to(Vector2(p.x, p.z)) < float(o[1]) + 0.5:
					return maxf(d - 0.3, 1.8)
		d += 0.3
	return cam_dist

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
	Game.floor_no = FLOOR
	Game.encounter = {"id": id, "waves": GROUPS[id].waves, "tutorial": GROUPS[id].get("tutorial", 0)}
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
		prompt.text = "○：焚き火で休む"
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
	for nm in ["help", "area", "goal"]:
		ui.get_child(0).get_node(nm).visible = false
	# 腰が丸太の真上に来るよう、足元(原点)は丸太から火の側へ0.37m。高さは腰の高さの差だけ上下させる
	for st in SEATS:
		var a: float = st.a
		var center := CAMP + Vector3(cos(a), 0, sin(a)) * SEAT_R
		var inward := (CAMP - center).normalized()
		var tang := Vector3(-sin(a), 0, cos(a))
		var n: int = st.who.size()
		for j in n:
			var cid: String = st.who[j]
			if cid != "nine" and not roster.has(cid):
				continue   # まだ仲間になっていない人の席は空ける
			var h: Humanoid = nine if cid == "nine" else party[roster.find(cid)]
			var off := (j - (n - 1) * 0.5) * 0.8
			h.position = center + inward * 0.37 + tang * off
			h.position.y = float(st.top) - (float(HIPS[cid]) - 0.1)
			h.rotation.y = atan2(-inward.x, -inward.z)
			h.run = 0.0
			h.play("sit")
			_weapons(h, false)   # 座る間は武器をしまう（杖が火に刺さる等を防ぐ）
	pots.position = CAMP + Vector3(cos(PI * 1.95), 0, sin(PI * 1.95)) * 1.6
	pots.moving = 0.0
	# 固定のカメラ：焚き火を手前に、仲間の輪を見下ろす
	# 少し高めから見下ろし、炎が奥の人に重ならないようにする
	var a2 := PI * 1.66
	var cd := 5.6
	var ch := 2.9
	if roster.size() == 1:
		# 第1層はレンとナインの2人：2人の間の正面から撮り、炎が2人の顔にかからないようにする
		a2 = -PI * 0.03
		cd = 4.6
		ch = 2.3
		pots.position = CAMP + Vector3(cos(PI * 0.97), 0, sin(PI * 0.97)) * 1.7   # 火の奥、2人の間に
	cam.global_position = CAMP + Vector3(cos(a2) * cd, ch, sin(a2) * cd)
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
	var c: Dictionary = D.CHARS.get(cid, {"name": {"pots": "ポッツ", "nine": "ナイン"}.get(cid, cid), "color": Color(1.0, 0.62, 0.3) if cid == "nine" else Color(0.45, 0.75, 0.9)})
	skit_box.visible = true
	skit_name.text = c.name
	skit_name.add_theme_color_override("font_color", c.color.lerp(Color.WHITE, 0.3))
	skit_text.text = lines[skit_i][1]
	skit_face.texture = Game.portrait(cid, "normal")
	skit_accent.color = c.color
	skit_face.visible = true
	UiKit.set_face(skit_face, cid, skit_face.texture, c.color, 1.05)
	var idx := roster.find(cid)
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
			_weapons(h, true)
		var ren: Humanoid = party[0]
		ren.position = CAMP + Vector3(0, 0, 3.0)
		ren.rotation.y = 0.0
		trail.clear()
		for i in 30:
			trail.append(ren.position + Vector3(0, 0, 0.25 * i))
		for i in range(1, party.size()):
			party[i].position = ren.position + Vector3(0, 0, 1.4 * i)
		pots.position = ren.position + Vector3(1.0, 0, 2.0)
		nine.position = ren.position + Vector3(-0.8, 0, 3.2)
		nine.play("idle")
		cam_yaw = 0.0
		cam_focus = ren.position + Vector3(0, 1.4, 0)
		Game.bgm("field1", -10)
		for nm in ["help", "area", "goal"]:
			ui.get_child(0).get_node(nm).visible = true
		state = "walk"
		if auto:
			auto_goal = _auto_next())
	tw.tween_property(fade, "color:a", 0.0, 0.45)
	tw.tween_callback(fade.queue_free)
	tw.tween_callback(func(): _toast("体力が回復した"))

# ---------------- 第1層の締め：ナイン救出（2D版 f1_boss_post の台詞をそのまま3Dの芝居に）
func _say(cid: String, text: String) -> void:
	skit_box.visible = true
	if cid == "":
		skit_name.text = ""
		skit_face.visible = false
		skit_accent.color = Color(1, 1, 1, 0.0)
	else:
		var c: Dictionary = D.CHARS.get(cid, {"name": {"pots": "ポッツ", "nine": "ナイン", "maria": "マリア（通信）", "towner": "街の住人"}.get(cid, cid), "color": Color(1.0, 0.62, 0.3) if cid == "nine" else (Color(0.75, 0.6, 1.0) if cid == "maria" else Color(0.45, 0.75, 0.9))})
		skit_name.text = c.name
		skit_name.add_theme_color_override("font_color", c.color.lerp(Color.WHITE, 0.3))
		skit_face.texture = Game.portrait(cid, "normal")
		skit_accent.color = c.color
		skit_face.visible = true
		UiKit.set_face(skit_face, cid, skit_face.texture, c.color, 1.05)
		Game.sfx("chat", -14)
	skit_text.text = text
	var tt := 0.0
	while true:
		await get_tree().process_frame
		tt += get_process_delta_time()
		if tt > 0.25 and (Input.is_action_just_pressed("confirm") or (auto and tt > 1.6)):
			break
	skit_box.visible = false

func _shot(pos: Vector3, look: Vector3, dur := 0.0) -> void:
	RenderingServer.global_shader_parameter_set("hero_pos", Vector3(0, -999, 0))   # 場面の演出中は茂みを透かさない
	if dur <= 0.0:
		cam.global_position = pos
		cam.look_at(look, Vector3.UP)
		return
	var from := cam.global_transform
	var to := Transform3D(Basis.looking_at(look - pos, Vector3.UP), pos)
	var tw := create_tween()
	tw.tween_method(func(u: float): cam.global_transform = from.interpolate_with(to, u), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _rescue() -> void:
	state = "cut"
	prompt.visible = false
	for nm in ["help", "area", "goal"]:
		ui.get_child(0).get_node(nm).visible = false
	var bp: Vector3 = GROUPS.g_boss.pos
	var ren: Humanoid = party[0]
	# 岩山の木の影が2人の立ち位置をすっぽり覆って暗いので、この場面だけ大きな木と岩の影を切る（人物の影は残る）
	for g in find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		var far := gi is MeshInstance3D and gi.global_position.distance_to(bp) > 40.0
		if not far and gi.is_visible_in_tree() and (gi is MultiMeshInstance3D or gi.global_transform.basis.get_scale().y * gi.get_aabb().size.y > 2.6):
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 立ち位置：南から巨獣を囲む。ナインは少し前に出てしまっている
	var face := func(n: Node3D, at: Vector3):
		var d := at - n.global_position
		n.rotation.y = atan2(-d.x, -d.z)
	beast = Creature.new().setup("beast")
	add_child(beast)
	beast.position = bp
	_layer2(beast)
	beast.rotation.y = PI   # 巨獣のモデルは -Z が正面。南にいる一行の方を向かせる
	ren.position = bp + Vector3(-2.5, 0, 8.0)   # 岩山の茂みから離れた西寄りに立たせる
	for i in range(1, party.size()):
		party[i].position = bp + Vector3(-3.0 + i * 1.6, 0, 10.0)
	nine.position = bp + Vector3(-0.8, 0, 4.6)
	pots.position = bp + Vector3(-4.6, 0, 9.2)
	for n in party + [nine, pots]:
		face.call(n, bp)
		if n is Humanoid:
			(n as Humanoid).run = 0.0
			(n as Humanoid).play("idle")
	beast.anim = "idle"
	Game.bgm("boss", -14)
	# 巨獣とレンを結ぶ線の真横（西）から：巨獣・ナイン・レンが横一列に読める
	_shot(bp + Vector3(-9.5, 2.2, 5.5), bp + Vector3(-1.2, 1.6, 4.8))
	await _say("", "弱りきった巨獣が、最後の力で腕を振るった。")
	beast.anim = "swipe_windup"
	Game.sfx("roar", -6)
	HitFeel.add_trauma(0.4)
	await _wait(0.5)
	beast.anim = "grab"
	var claw := beast.claw_point() + HELD
	var tw := create_tween()
	tw.tween_property(nine, "global_position", claw, 0.25).set_ease(Tween.EASE_OUT)
	nine.play("hurt", 0.5)
	await tw.finished
	nine_held = true
	beast.anim = "hold"
	HitFeel.add_trauma(0.7)
	Game.sfx("impact_big", -8)
	await _say("nine", "きゃああっ！？")
	# 掴み腕は巨獣の右前（南を向いているので世界の -X 側）。そちらの斜め前から、宙づりのナインを見上げる
	# 低い位置から煽り、手前にレンの肩を入れる
	_shot(ren.global_position + Vector3(-1.0, 1.0, 1.6), beast.claw_point() + Vector3(0, -1.0, 0.8), 0.0)
	await _say("pots", "警告。ナインが捕獲されました。")
	# レンの寄り
	_shot(ren.global_position + Vector3(0.75, 1.35, -1.7), ren.global_position + Vector3(-0.25, 1.42, 0), 0.0)
	await _say("ren", "――ナインを、離せ！！")
	# 一閃：踏み込み → 赤い閃光 → 腕が落ちる
	ren.play("atk4", 0.6, 0.22)
	var hit_at := beast.claw_point() + Vector3(0, 0, 0.6)
	hit_at.y = 0.0
	var tw2 := create_tween()
	tw2.tween_property(ren, "global_position", hit_at, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_shot(bp + Vector3(-6.5, 2.0, 6.5), bp + Vector3(0, 2.0, 2.0), 0.0)
	await tw2.finished
	Fx.flash_in(0.5, Color(1.0, 0.3, 0.25))
	Fx.slash(Transform3D(Basis.looking_at(Vector3(0, 0, -1)), beast.claw_point()), Color(1.0, 0.5, 0.4), 2.4, 2.6, 0.9)
	Fx.sparks(beast.claw_point(), Color(1.0, 0.7, 0.5), 14, 8.0)
	Game.sfx("hit_slash_heavy", -2)
	Game.sfx("impact_big", -4)
	HitFeel.add_trauma(1.0)
	Engine.time_scale = 0.25
	await _wait(0.12)
	Engine.time_scale = 1.0
	nine_held = false
	beast.anim = "die"
	Game.sfx("roar", -10, 0.7)
	# ナインを抱きとめる
	var catch_at := ren.global_position + Vector3(0.9, 0, 0.3)
	var tw3 := create_tween()
	tw3.tween_property(nine, "global_position", catch_at, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw3.finished
	Fx.dust(beast.global_position, 2.5)
	nine.play("idle")
	_weapons(ren, false)   # 救い出したあとは剣をしまって向き合う
	face.call(ren, nine.global_position)
	face.call(nine, ren.global_position)
	await _wait(0.6)
	beast.visible = false
	Game.bgm("field1", -12)
	var mid := (ren.global_position + nine.global_position) * 0.5
	var side := (nine.global_position - ren.global_position).cross(Vector3.UP).normalized()
	# 2人の寄り（腰から上）：表情が読める距離
	_shot(mid + side * 2.1 + Vector3(0, 1.5, 0), mid + Vector3(0, 1.25, 0), 0.0)
	await _say("ren", "……怪我は。")
	# 切り返し：話している側の顔を、相手の肩の横から正面寄りに見せる
	var dir := (nine.global_position - ren.global_position).normalized()
	_shot(nine.global_position - dir * 0.72 + side * 0.62 + Vector3(0, 1.24, 0), nine.global_position + Vector3(0, 1.12, 0), 0.0)
	await _say("nine", "……レン。")
	nine.play("cheer")
	await _say("nine", "レン、レッドマンみたい……！　ほんとに、ほんとに来てくれた！")
	_shot(ren.global_position + dir * 0.78 + side * 0.68 + Vector3(0, 1.5, 0), ren.global_position + Vector3(0, 1.46, 0), 0.0)
	await _say("ren", "……大げさだ。")
	_shot(mid + side * 2.1 + Vector3(0, 1.5, 0), mid + Vector3(0, 1.25, 0), 0.0)
	await _say("nine", "レッドマンだよ！　ナインのレッドマン！")
	_banner("称号「ナインのレッドマン」を手に入れた")
	await _wait(1.2)
	# 光の柱が降りてきて、上層へのエレベーターになる
	var lift := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 2.6; cm.bottom_radius = 2.6; cm.height = 60.0; cm.cap_top = false; cm.cap_bottom = false
	lift.mesh = cm
	lift.material_override = Toon.add_mat(Color(1.0, 1.4, 2.0), 6, 0.8)
	lift.position = bp + Vector3(0, 90, 0)
	add_child(lift)
	_shot(bp + Vector3(-6.0, 3.0, 9.5), bp + Vector3(0, 6.0, 0), 1.5)
	var tw4 := create_tween()
	tw4.tween_property(lift, "position:y", 30.0, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Game.sfx("charge", -6, 0.7)
	await tw4.finished
	Fx.ring(bp, Color(0.8, 0.9, 1.0), 6.0, 0.8)
	await _say("", "一行を乗せて、エレベーターが光の中を昇っていく。")
	# 皆が光へ歩き、白く溶ける
	for n in party + [nine, pots]:
		var spot: Vector3 = bp + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2))
		face.call(n, spot)
		if n is Humanoid:
			(n as Humanoid).run = 0.25
		create_tween().tween_property(n, "global_position", spot, 2.2)
	var fade := ColorRect.new()
	fade.color = Color(0.965, 0.915, 0.8, 0)   # 画風の基準のクリーム色
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(fade)
	var tw5 := create_tween()
	tw5.tween_interval(1.4)
	tw5.tween_property(fade, "color:a", 1.0, 1.4)
	await tw5.finished
	Game.flags["f1_clear"] = true
	# 締めの札：クリーム地に紺の大きな題字、深紅の線1本
	var navy := Color(0.09, 0.11, 0.25)
	for row in [["第1層", 30, -120.0], ["塔の草原", 84, -84.0], ["クリア", 34, 48.0]]:
		var card := _lbl(row[0], row[1], navy, 0)
		card.set_anchors_preset(Control.PRESET_CENTER)
		card.position = Vector2(-400, row[2])
		card.custom_minimum_size = Vector2(800, 0)
		card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ui.add_child(card)
	var rule := ColorRect.new()
	rule.color = Color(0.72, 0.1, 0.16)
	ui.add_child(rule)
	rule.set_anchors_preset(Control.PRESET_CENTER)
	rule.offset_top = 34; rule.offset_bottom = 39
	var twr := create_tween().set_parallel().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	twr.tween_property(rule, "offset_left", -190.0, 0.7)
	twr.tween_property(rule, "offset_right", 190.0, 0.7)
	Game.bgm("victory", -8)
	print("F1 CLEAR t=%.1f" % t)
	await _wait(5.0)
	Game.defeated.clear()
	Game.has_field_pos = false
	Game.flags.erase("f1_clear")
	Game.camped = false
	# 物語はそのまま第2層へ
	get_tree().change_scene_to_file("res://scenes/field2.tscn")
