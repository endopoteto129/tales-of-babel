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
		"f2_wisps": {"pos": Vector3(8, 0, 20), "waves": [{"label": "ENCOUNTER", "enemies": ["golem", "wisp", "wisp"]}], "aggro": 7.0, "tutorial": 3},
		"f2_ikei": {"pos": Vector3(-16, 0, 16), "waves": [{"label": "ENCOUNTER", "enemies": ["wisp", "wisp", "wisp"]}], "aggro": 7.0},
		"f2_mix": {"pos": Vector3(22, 0, 14), "waves": [{"label": "ENCOUNTER", "enemies": ["wisp", "bat", "golem"]}], "aggro": 7.0},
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

var angie_npc: Humanoid
var sona_npc: Humanoid

func _floor_flags() -> void:
	if "--sona" in OS.get_cmdline_user_args():
		# 確認用：アンジー加入済みで、広場の手前から始める
		Game.flags["join_angie"] = true
		Game.has_field_pos = true
		Game.field_pos = PLAZA + Vector3(6, 0, 9)
	if "--joined" in OS.get_cmdline_user_args():
		# 確認用：加入済みの状態から始める
		Game.flags["join_angie"] = true
		Game.flags["join_sona"] = true

func _ready() -> void:
	super._ready()
	# 加入前の2人：アンジーは門前の岩かげに隠れて尾行中、ソナは広場の噴水のそばで観測中
	if not Game.flags.get("join_sona", false):
		sona_npc = Humanoid.new().setup("sona")
		add_child(sona_npc)
		sona_npc.position = PLAZA + Vector3(0.5, 0, 4.6)
		sona_npc.rotation.y = PI * 0.5
		sona_npc.play("idle")
		_layer2(sona_npc)
		_instrument(sona_npc.position + Vector3(-1.1, 0, 0.5))
	if not Game.flags.get("join_angie", false) and not Game.has_field_pos:
		_angie_scene.call_deferred()

# 入口：尾行していたアンジーが見破られ、マリアとの取引で仲間に（2D版 f2_intro を短く）
func _angie_scene() -> void:
	print("SCENE angie start")
	state = "cut"
	for nm in ["help", "area", "goal"]:
		ui.get_child(0).get_node(nm).visible = false
	var ren: Humanoid = party[0]
	angie_npc = Humanoid.new().setup("angie")
	add_child(angie_npc)
	# 尾行の隠れ場所：一行の後ろの茂み
	var hide := START + Vector3(-6.0, 0, 5.0)
	Arena._place(self, "Bush_Common_Flowers", hide, 0.6, 1.6)
	angie_npc.position = hide + Vector3(0.2, 0, 1.0)
	# 立ち位置を決めておく：ナインとポッツはレンの東側（アンジーの反対）
	ren.position = START
	nine.position = START + Vector3(1.4, 0, -0.3)
	if pots: pots.position = START + Vector3(1.2, 0, 1.2)
	angie_npc.play("idle")
	angie_npc.visible = false
	_shot(Vector3(0, 6.0, 46.0), Vector3(0, 4.0, WALL_Z))
	await _shot(Vector3(0, 3.0, START.z + 9.0), Vector3(0, 3.5, WALL_Z), 3.0)
	await _say("", "第二層。高い壁に囲まれた、静かな街。")
	# 一行を正面から
	_shot(START + Vector3(2.2, 1.6, -4.6), START + Vector3(0, 0.9, 1.2))
	await _say("nine", "わあ、街だ！　壁の向こうに、おうちがいっぱい！")
	await _say("pots", "魔物の反応は壁の外だけです。中はセーフエリアのようです")
	await _say("ren", "……さっきから、誰かにつけられてる")
	# レンが振り向く
	var back := hide - ren.position
	ren.rotation.y = atan2(-back.x, -back.z)
	nine.rotation.y = ren.rotation.y
	# レンの肩ごしに茂みを見る（茂みから飛び出す瞬間を正面に）
	var dir := (hide - ren.position).normalized()
	_shot(ren.position - dir * 2.2 + dir.cross(Vector3.UP) * 0.8 + Vector3(0, 1.9, 0), hide + Vector3(0, 0.8, 0))
	await _say("ren", "……そこだ")
	angie_npc.visible = true
	# 茂みの陰から飛び出す
	var out := hide - dir * 1.5
	var face := ren.position - out
	angie_npc.rotation.y = atan2(-face.x, -face.z)
	angie_npc.play("hurt", 0.4)
	var tw := create_tween()
	tw.tween_property(angie_npc, "position", out, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	HitFeel.add_trauma(0.5)
	await _say("angie", "ひゃあっ！？")
	# 顔が字幕にかからないよう、少し下から見上げる
	var side := face.normalized().cross(Vector3.UP)
	if side.dot(nine.position - out) > 0.0:
		side = -side
	_shot(out + face.normalized() * 2.3 + side * 0.7 + Vector3(0, 1.35, 0), out + Vector3(0, 0.85, 0))
	angie_npc.play("talk")
	await _say("angie", "ちょ、ちょっと！　いきなり見破るなんて、レディに対して失礼じゃない！？")
	await _say("ren", "人を尾行するのは失礼じゃないのか")
	await _say("angie", "ぐっ……正論で殴らないで！")
	await _say("angie", "私はアンジー・ヴァルヴァンディ！　古の叡智『魔術』を継ぐ者よ！")
	await _say("pots", "補足。魔術は魔学の発展で廃れた旧技術。一般的評価、『道具を使わずに火を起こすようなもの』")
	await _say("angie", "誰よそんな評価をしたのは！　……え、そのロボット、マリア・アルタリアの！？")
	await _say("maria", "やあ、アンジー君。彼らに協力してくれたら、私の書庫の古代魔術の資料を全部あげよう")
	await _say("angie", "………………ぜ、全部？")
	await _say("maria", "全部。写本じゃない、原本だよ")
	angie_npc.play("cheer", 1.2)
	await _say("angie", "よろしくお願いしますレンさんナインちゃん！！　アンジー、誠心誠意お供します！！")
	await _say("ren", "……手のひらが、回転したな")
	await _say("nine", "くるくるーってなった！")
	_join(angie_npc, "angie")
	angie_npc.play("idle")
	_toast("アンジーが仲間になった")
	print("JOIN angie t=%.1f" % t)
	for nm in ["help", "area", "goal"]:
		ui.get_child(0).get_node(nm).visible = true
	cam_yaw = 0.0
	state = "walk"

# 広場：観測機器を広げていたソナと出会う（2D版 f2_mid を短く）
func _check_spots() -> void:
	if sona_npc == null or Game.flags.get("join_sona", false):
		return
	var ren: Node3D = party[0]
	if ren.global_position.distance_to(sona_npc.global_position) < 6.0:
		# 同じフレームのあとで歩きカメラが上書きしないよう、次の処理で始める
		state = "cut"
		_sona_scene.call_deferred()

# ソナの観測機器：三脚に載った真鍮の望遠筒と、足元の道具箱
var instrument: Node3D

func _instrument(p: Vector3) -> void:
	instrument = Node3D.new()
	add_child(instrument)
	instrument.position = p
	var brass := Toon.mat(Color(0.78, 0.6, 0.3), 0.01)
	var dark := Toon.mat(Color(0.25, 0.22, 0.24), 0.01)
	var top := Vector3(0, 1.15, 0)
	for k in 3:
		var a := TAU * k / 3.0 + 0.3
		var foot := Vector3(cos(a) * 0.38, 0, sin(a) * 0.38)
		var leg := Toon.part(instrument, Toon.cyl(0.022, 0.022, foot.distance_to(top)), dark, (foot + top) * 0.5)
		leg.quaternion = Quaternion(Vector3.UP, (top - foot).normalized())
	var tube := Toon.part(instrument, Toon.cyl(0.075, 0.05, 0.75), brass, top + Vector3(0, 0.12, 0))
	tube.quaternion = Quaternion(Vector3.UP, Vector3(0.85, 0.5, 0).normalized())
	Toon.part(instrument, Toon.box(Vector3(0.36, 0.22, 0.26)), dark, Vector3(0.5, 0.11, 0.3))

func _clear_around(c: Vector3, r: float) -> bool:
	for k in 8:
		var a := TAU * k / 8.0
		if not _walkable(c.x + cos(a) * r, c.z + sin(a) * r):
			return false
	return _walkable(c.x, c.z)

# カメラを置ける向き：pref に近い順に試し、間に家や壁がない方を選ぶ
func _free_dir(center: Vector3, pref: Vector3, dist: float) -> Vector3:
	var base := atan2(pref.z, pref.x)
	for k in 16:
		var a := base + (TAU / 16.0) * ((k + 1) / 2) * (1 if k % 2 == 0 else -1)
		var d := Vector3(cos(a), 0, sin(a))
		var ok := true
		for j in range(1, 11):
			var q := center + d * dist * j / 10.0
			if not _walkable(q.x, q.z):
				ok = false
				break
		if ok and _clear_around(center + d * dist, 0.8):
			return d
	return pref

func _goal_pos(g: String) -> Vector3:
	if g == "plaza" and sona_npc != null:
		return sona_npc.global_position
	return super._goal_pos(g)

func _sona_scene() -> void:
	state = "cut"
	prompt.visible = false
	for nm in ["help", "area", "goal"]:
		ui.get_child(0).get_node(nm).visible = false
	var ren: Humanoid = party[0]
	for h in party + [nine]:
		(h as Humanoid).run = 0.0
		(h as Humanoid).play("idle")
	# 広場の開けた側で向き合う：レンはソナの東、仲間はその後ろ
	var sp := sona_npc.position
	var spot := sp + Vector3(2.8, 0, 0.4)
	for k in 8:
		var a := TAU * k / 8.0
		var c := sp + Vector3(cos(a), 0, sin(a)) * 2.8
		if _clear_around(c, 1.6):
			spot = c
			break
	ren.position = spot
	var to := ren.position - sp
	# 向き：rotation.y = atan2(-v.x, -v.z) で v の方を向く
	sona_npc.rotation.y = atan2(-to.x, -to.z)
	ren.rotation.y = atan2(to.x, to.z)
	var back := to.normalized()
	var sidev := back.cross(Vector3.UP)
	var mid := (ren.position + sp) * 0.5
	var side := _free_dir(mid, sidev, 4.5)
	# 仲間はレンの後ろに縦に並ぶ（横からのカメラでは左右に分かれて見え、重ならない）
	var order: Array = [nine]
	for i in range(1, party.size()):
		order.append(party[i])
	for i in order.size():
		var p: Vector3 = ren.position + back * (1.3 + 1.1 * i) - side * 0.5
		(order[i] as Node3D).position = Vector3(p.x, 0, p.z)
		(order[i] as Node3D).rotation.y = ren.rotation.y
	if pots: pots.position = ren.position + back * (1.3 + 1.1 * order.size()) - side * 0.9
	# 観測機器はカメラから見てソナの奥
	if instrument: instrument.position = sp - side * 0.9 - back * 1.3
	_shot(mid + side * 4.5 + Vector3(0, 1.7, 0), mid + Vector3(0, 1.0, 0))
	if "--dbg" in OS.get_cmdline_user_args():
		print("SONA cam=%s fwd=%s mid=%s ren=%s" % [cam.global_position, -cam.global_basis.z, mid, ren.position])
		var c0 := cam.global_position
		var c1 := mid + Vector3(0, 1.0, 0)
		for n in find_children("*", "VisualInstance3D", true, false):
			var vi := n as VisualInstance3D
			if not vi.is_visible_in_tree(): continue
			var bb := vi.global_transform * vi.get_aabb()
			if bb.intersects_segment(c0, c1) or bb.has_point(c0):
				print("  blocks view: ", vi.get_path(), " ", bb)
	await _say("", "街の広場。古びた観測機器を広げている女性がいた。")
	sona_npc.play("talk")
	await _say("sona", "……あら。こんなところに外の人間が来るなんて、珍しいわね")
	await _say("ren", "あんたこそ。……塔の人間じゃないな")
	await _say("sona", "ソナ・リソア。塔の調査をしている研究員よ。一人でね")
	await _say("angie", "一人で？　塔の中を？　うそでしょ？")
	await _say("sona", "あなたたち、上を目指してるの。……ご一緒させてもらえないかしら。銃の腕には自信があるわ")
	await _say("nine", "いいよ！　仲間がいっぱいのほうが楽しいもん！")
	await _say("ren", "……ナインがそう言うなら")
	# ソナの顔：レンの肩ごし
	_shot(ren.position + back * 0.9 + side * 0.7 + Vector3(0, 1.55, 0), sp + Vector3(0, 1.1, 0))
	await _say("sona", "ありがとう。よろしくね、ナインちゃん。……レン、さん")
	await _say("", "ソナの視線が、一瞬だけレンの顔に留まった。")
	await _say("ren", "……どこかで会ったか？")
	await _say("sona", "いいえ。初対面よ")
	sona_npc.play("idle")
	_join(sona_npc, "sona")
	sona_npc = null
	_toast("ソナが仲間になった")
	print("JOIN sona t=%.1f" % t)
	auto_goal = _auto_next()
	for nm in ["help", "area", "goal"]:
		ui.get_child(0).get_node(nm).visible = true
	state = "walk"

func _terrain_setup() -> void:
	Arena.mood = _dusk
	Arena.height = Callable()
	Arena.steep = Callable()
	Arena.solid_ok = Callable()
	Arena.trail = Callable()
	Arena.trail_tex = null
	Arena.grass_h = Callable()
	Arena.bare_rects = [TOWN.grow(1.5)]
	# 入口の後ろ（カメラの位置）に背の高い草木を置かない：画面の手前をふさぐため
	Arena.prop_clear = [[Vector2(START.x, START.z + 7.0), 7.0], [Vector2(START.x, START.z + 14.0), 7.0]]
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
	if not Game.flags.get("join_sona", false): return "plaza"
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
